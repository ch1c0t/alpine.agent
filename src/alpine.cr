require "qemu"
require "tmux_repl"
require "json"
require "yaml"
require "digest/sha256"
require "base64"
require "socket"
require "random"

module Alpine

  class APKInstaller
    module Install
      def install(
        name : String,
        binary : Binary,
        version : String,
        refresh_source : Bool = false,
        &on_output : Symbol, String -> 
      ) : Nil
        path = log_path(name)
        begin
          Dir.mkdir_p(File.dirname(path))
          File.write(path, "")
          File.chmod(path, 0o600)
          build_agent_apk(binary, version, path, refresh_source, &on_output)
        rescue error
          message = "Agent APK installation failed for #{name}: #{error}"
          record(path, :stderr, "#{message}\n", &on_output)
          raise "#{message}. Shared log: #{path}"
        end
      end
    end
  
    module LogPath
      def log_path(name : String) : String
        File.join(@shared_path, "alpine", "packages", name,
          @run.id, "install.log")
      end
    end
  
    module Output
      private def record(
        path : String,
        stream : Symbol,
        chunk : String,
        &on_output : Symbol, String ->
      ) : Nil
        File.open(path, "a") do |file|
          file << "[#{stream}] " << chunk
          file.flush
        end
        on_output.call(stream, chunk)
      end
    end
  
    module SourceBuild
      private def build_agent_apk(
        binary : Binary,
        version : String,
        path : String,
        refresh_source : Bool,
        &on_output : Symbol, String -> 
      ) : Nil
        message = "Building Agent-signed APK for "
        record(path, :stdout,
          message + "#{binary.name} from #{binary.branch}\n", &on_output)
        source = refresh_source ? nil :
          BinarySourceUpdater.available_source(binary, @shared_path)
        @binary_updater.update(binary, source, version) do |stream, chunk|
          record(path, stream, chunk, &on_output)
        end
      end
    end
  
    @guest_agent : Alpine::Agent::Bootstrap::GuestAgent
    @run : Alpine::Run
    @shared_path : String
    @package_cache : Alpine::PackageCache?
    @binary_updater : BinaryUpdater
    
    include Output
    include Install
    include LogPath
    include SourceBuild
    
    def initialize(
      @guest_agent : Alpine::Agent::Bootstrap::GuestAgent,
      @run : Alpine::Run,
      @shared_path : String,
      @package_cache : Alpine::PackageCache? = nil,
      binary_updater : BinaryUpdater? = nil
    )
      @binary_updater = binary_updater ||
        BinaryUpdater.new(@guest_agent, @package_cache, @shared_path)
    end
  end

  class Agent
    module BinaryUpdate
      def binary_definitions : Array(Binary)
        BinaryCatalog.all
      end
      
      def update_binary(
        name : String,
        source_path : String? = nil,
        &on_output : Symbol, String ->
      ) : String
        binary = BinaryCatalog.fetch(name)
        @binary_updater.update(binary, source_path, &on_output)
      end
    end
  
    module Boot
      def boot : Nil
        Log.info { "Waiting for Alpine login prompt" }
        @interaction.wait_for_text("login:", 180.seconds, :third_quadrant)
        Log.info { "Alpine login prompt detected; logging in as root" }
        @interaction.type("root")
        @vm.send_key("ret")
        @interaction.wait_for_text(
          "You can setup the system", 30.seconds, :third_quadrant
        )
        Log.info do
          "Alpine guest login completed; host REPL can start " +
            "before provisioning"
        end
      end
    end
  
    class Bootstrap
      module Call
        module Claim
          private def start? : Bool
            @mutex.synchronize do
              if @state == State::Running || @state == State::Succeeded
                false
              else
                @state = State::Running
                true
              end
            end
          end
        end
      
        module Failure
          private def handle_failure(error : Exception)
            @mutex.synchronize { @state = State::Failed }
            message = failure_message(error)
            @run.bootstrap_failed(message)
            raise Exception.new(message)
          end
          
          private def failure_message(error : Exception) : String
            "Guest bootstrap failed: #{error.message}#{guest_console_details}"
          end
          
          private def guest_console_details : String
            screen_text = @console_setup.latest_ocr_text.strip
            screen_text.empty? ? "" : "\nGuest console: #{screen_text}"
          rescue
            ""
          end
        end
      
        module Success
          private def succeed : Bool
            @run.bootstrap_succeeded
            @mutex.synchronize { @state = State::Succeeded }
            Log.info { "Guest provisioning completed (24px font)" }
            true
          end
        end
      
        include Claim
        include Success
        include Failure
        
        def call : Bool
          return false unless start?
        
          begin
            @run.bootstrap_started
            perform
            succeed
          rescue error
            handle_failure(error)
          end
        end
      end
    
      module Construction
        def initialize(
          vm : QEMU::VM,
          interaction : QEMU::Interaction,
          @run : Alpine::Run,
          package_cache : Alpine::PackageCache?
        )
          guest_agent = QMPGuestAgent.new(vm, interaction)
          console = Console.new(vm, interaction, @run)
          @console_setup = ConsoleSetupRunner.new(
            console, @run, package_cache
          )
          @guest_agent = guest_agent
          @provisioner = GuestProvisioner.new(
            guest_agent, @run, package_cache
          )
          @mutex = Mutex.new
          @state = State::Pending
        end
        
        def initialize(
          @run : Alpine::Run,
          @console_setup : ConsoleSetup,
          @guest_agent : GuestAgent,
          @provisioner : Provisioner
        )
          @mutex = Mutex.new
          @state = State::Pending
        end
      end
    
      module Contracts
        abstract class ConsoleSetup
          abstract def run : Nil
          abstract def latest_ocr_text : String
        end
        
        abstract class GuestAgent
          abstract def connected? : Bool
          abstract def wait_until_connected(timeout : Time::Span) : Nil
          abstract def execute(
            command : String,
            timeout : Time::Span = 30.seconds
          ) : Nil
        
          abstract def execute_streaming(
            command : String,
            timeout : Time::Span = 30.seconds,
            &on_output : Symbol, String ->
          ) : Nil
        end
        
        abstract class Provisioner
          abstract def run : Nil
        end
      end
    
      module Execution
        private def perform : Nil
          unless @guest_agent.connected?
            @console_setup.run
            @run.bootstrap_step("wait for QEMU Guest Agent") do
              @guest_agent.wait_until_connected(30.seconds)
            end
            @run.bootstrap_step(
              "verify QEMU Guest Agent command execution"
            ) do
              @guest_agent.execute("true", 5.seconds)
            end
          else
            Log.info do
              "QEMU Guest Agent is already connected; " +
                "skipping console bootstrap"
            end
          end
          @provisioner.run
        end
      end
    
      module StateAccess
        def state : State
          @mutex.synchronize { @state }
        end
        
        def provisioned? : Bool
          state == State::Succeeded
        end
        
        def guest_agent_ready? : Bool
          @guest_agent.connected?
        rescue
          false
        end
      end
    
      enum State
        Pending
        Running
        Succeeded
        Failed
      end
      
      alias ConsoleSetup = Contracts::ConsoleSetup
      alias GuestAgent = Contracts::GuestAgent
      alias Provisioner = Contracts::Provisioner
      
      @run : Alpine::Run
      @console_setup : ConsoleSetup
      @guest_agent : GuestAgent
      @provisioner : Provisioner
      @mutex : Mutex
      @state : State
      
      include Call
      include Construction
      include Execution
      include StateAccess
    
      class Console
        module Execute
          def execute(command : String, timeout : Time::Span) : String
            text = wait_for_prompt(command, timeout)
            @run.record_guest_console_ocr(command, text)
            output = Alpine::GuestConsole.command_output(text)
            if Alpine::GuestConsole.command_error?(output)
              message = "Guest console command failed: #{command.inspect}. "
              message += "Command output: #{output}. "
              raise message + "Last guest-console OCR: #{text}"
            end
            text
          end
        end
      
        module KeySender
          private def send_keycodes(
            keycodes : Array(String),
            command : String
          ) : Nil
            keys = keycodes.map do |keycode|
              {"type" => "qcode", "data" => keycode}
            end
            payload = {"keys" => keys, "hold-time" => 50}.to_json
            response = @vm.execute_qmp("send-key", JSON.parse(payload).as_h)
            if error = response.as_h["error"]?
              message = "QEMU rejected input for #{command.inspect}"
              raise "#{message} (#{keycodes.inspect}): #{error}"
            end
            sleep 75.milliseconds
          end
        end
      
        module OCR
          def latest_ocr_text : String
            @interaction.latest_ocr.text.strip
          end
        end
      
        module PromptWait
          private def wait_for_prompt(
            command : String,
            timeout : Time::Span
          ) : String
            deadline = Time.instant + timeout
            region = XephyrContext::ScreenRegion.from_symbol(:third_quadrant)
            remaining = deadline - Time.instant
            remaining += Alpine::GuestConsole.input_timeout(command)
            if remaining <= 0.seconds
              message = "Timed out waiting for the guest shell prompt after "
              raise message + command.inspect
            end
          
            matched_text : String? = nil
            matcher = ->(recognized_text : String) {
              if Alpine::GuestConsole.prompt?(recognized_text)
                matched_text = recognized_text
                true
              else
                false
              end
            }
            @interaction.text_recognition.wait_until(
              "guest root shell prompt after #{command.inspect}",
              remaining, region, matcher
            ) do
              type_command(command)
              @vm.send_key("ret")
            end
            text = matched_text
            unless text
              message = "Guest-console wait returned without retaining the "
              raise message + "matched prompt"
            end
            text
          end
        end
      
        module Typing
          private def type_command(command : String) : Nil
            command.each_char do |character|
              keycodes = Alpine::GuestConsole.keycodes(character)
              send_keycodes(keycodes, command)
            end
          end
        end
      
        @vm : QEMU::VM
        @interaction : QEMU::Interaction
        @run : Alpine::Run
        
        include PromptWait
        include Execute
        include Typing
        include KeySender
        include OCR
        
        def initialize(
          @vm : QEMU::VM,
          @interaction : QEMU::Interaction,
          @run : Alpine::Run
        )
        end
      end
    
      class ConsoleSetupRunner < ConsoleSetup
        module CacheVerification
          private def verify_cache(directory : String) : Nil
            command = "ls -ld #{directory}"
            Log.info { "Verifying guest APK cache access: #{directory}" }
            execute_console_step(command, 30.seconds)
          end
        end
      
        module RunSteps
          private def execute_console_step(
            command : String,
            timeout : Time::Span
          ) : Nil
            @run.bootstrap_step(command) { @console.execute(command, timeout) }
          end
        end
      
        @console : Alpine::Agent::Bootstrap::Console
        @run : Alpine::Run
        @package_cache : Alpine::PackageCache?
        
        include RunSteps
        include CacheVerification
        
        def initialize(
          @console : Alpine::Agent::Bootstrap::Console,
          @run : Alpine::Run,
          @package_cache : Alpine::PackageCache?
        )
        end
        
        def run : Nil
          Log.info do
            "Bootstrap stage 1/2: configure networking and start " +
              "QEMU Guest Agent through the console"
          end
          directory = @package_cache.try(&.guest_directory)
          Plan.console_steps(directory).each do |step|
            Log.info { "Running guest-console bootstrap step: #{step.command}" }
            execute_console_step(step.command, step.timeout)
            verify_cache(directory) if step.verify_shared_cache && directory
          end
        end
        
        def latest_ocr_text : String
          @console.latest_ocr_text
        end
      end
    
      class GuestProvisioner < Provisioner
        module ConsoleFont
          def ensure_console_font : Nil
            @run.bootstrap_step("ensure 24px Terminus console font") do
              @guest_agent.execute(consolefont_command, 180.seconds)
            end
          end
          
          private def consolefont_command : String
            command = "if [ -L /etc/runlevels/boot/consolefont ] && "
            command += "grep -Fqx 'consolefont=\"ter-124n.psf.gz\"' "
            command += "/etc/conf.d/consolefont; then "
            command += "echo '24px Terminus font configured at boot'; else "
            command += package_setup_command
            command += " && setfont #{Alpine::GuestConsole.font_path(24)}; fi"
          end
          
          private def package_setup_command : String
            installed = "apk info -e font-terminus >/dev/null && "
            installed += "apk info -e kbd >/dev/null"
            packages = if cache = @package_cache
              cache.apk_add_command(["font-terminus", "kbd"])
            else
              "apk add font-terminus kbd"
            end
            "if #{installed}; then :; else apk update && #{packages}; fi"
          end
        end
      
        module EnsureSharedMount
          def ensure_shared_mount : Nil
            mount_command = [
              "modprobe 9pnet_virtio",
              "mkdir -p /mnt/shared",
              "if ! grep -q ' /mnt/shared ' /proc/mounts; then " +
                "mount -t 9p -o trans=virtio shared0 /mnt/shared; fi",
            ].join(" && ")
            @run.bootstrap_step("ensure shared 9p mount") do
              @guest_agent.execute(mount_command)
            end
          end
        end
      
        @guest_agent : Alpine::Agent::Bootstrap::GuestAgent
        @run : Alpine::Run
        @package_cache : Alpine::PackageCache?
        
        include EnsureSharedMount
        include ConsoleFont
        
        def initialize(
          @guest_agent : Alpine::Agent::Bootstrap::GuestAgent,
          @run : Alpine::Run,
          @package_cache : Alpine::PackageCache?
        )
        end
        
        def run : Nil
          Log.info { "Bootstrap stage 2/2: prepare guest console" }
          ensure_shared_mount
          ensure_console_font
        end
      end
    
      class Plan
        module CacheSteps
          def append_cache_steps(steps, directory : String?) : Nil
            append_shared_mount(steps, !directory.nil?)
            return append_default_packages(steps) unless directory
            command = Alpine::PackageCache.apk_add_command(
              directory, ["qemu-guest-agent", "qemu-guest-agent-openrc"]
            )
            steps << Step.new(command, 180.seconds, false)
          end
          
          private def append_default_packages(steps) : Nil
            command = "apk add qemu-guest-agent qemu-guest-agent-openrc"
            steps << Step.new(command, 180.seconds, false)
          end
        end
      
        module ServiceSteps
          def append_service_steps(steps) : Nil
            steps << Step.new(
              "rc-update add qemu-guest-agent default", 30.seconds, false
            )
            steps << Step.new(
              "rc-service qemu-guest-agent start", 30.seconds, false
            )
          end
        end
      
        module SharedMount
          def append_shared_mount(steps, verify_cache : Bool) : Nil
            steps << Step.new("modprobe 9pnet_virtio", 30.seconds, false)
            steps << Step.new("ls -d /sys/module/9pnet_virtio", 10.seconds, false)
            steps << Step.new("mkdir -p /mnt/shared", 30.seconds, false)
            mount = "mount -t 9p -o trans=virtio shared0 /mnt/shared"
            steps << Step.new(mount, 30.seconds, verify_cache)
          end
        end
      
        record Step,
          command : String,
          timeout : Time::Span,
          verify_shared_cache : Bool
        
        extend CacheSteps
        extend SharedMount
        extend ServiceSteps
        
        def self.console_steps(cache_directory : String? = nil) : Array(Step)
          steps = [
            Step.new("setup-interfaces -ar", 120.seconds, false),
            Step.new("setup-apkrepos -1c", 120.seconds, false),
          ]
          append_cache_steps(steps, cache_directory)
          append_service_steps(steps)
          steps
        end
      end
    
      class QMPGuestAgent < GuestAgent
        module CommandExecution
          def execute(
            command : String,
            timeout : Time::Span = 30.seconds
          ) : Nil
            result = @interaction.execute(command, timeout)
            raise_command_failure(result)
          end
          
          def execute_streaming(
            command : String,
            timeout : Time::Span = 30.seconds,
            &on_output : Symbol, String ->
          ) : Nil
            result = @interaction.execute_streaming(command, timeout, &on_output)
            raise_command_failure(result)
          end
          
          private def raise_command_failure(result : QEMU::CommandResult) : Nil
            return if result.success?
            output = [result.stdout.strip, result.stderr.strip]
              .reject(&.empty?).join("\n")
            details = output.empty? ? "" : ": #{output}"
            message = "Guest command failed with exit code #{result.exit_code}"
            raise "#{message}#{details}"
          end
        end
      
        module Connection
          def connected? : Bool
            response = @vm.execute_qmp("query-chardev")
            values = response.as_h["return"]?.try(&.as_a)
            chardevs = values || [] of JSON::Any
            chardevs.any? do |chardev|
              info = chardev.as_h
              label = info["label"]?.try(&.as_s)
              opened = info["frontend-open"]?.try(&.as_bool)
              label == "qga0" && opened == true
            end
          end
          
          def wait_until_connected(timeout : Time::Span) : Nil
            deadline = Time.instant + timeout
            last_error = nil.as(String?)
            loop do
              begin
                return if connected?
              rescue error
                last_error = error.message
              end
              if Time.instant >= deadline
                detail = last_error ? ": #{last_error}" : ""
                raise "Timed out waiting for the QEMU Guest Agent#{detail}"
              end
              sleep 250.milliseconds
            end
          end
        end
      
        @vm : QEMU::VM
        @interaction : QEMU::Interaction
        
        include Connection
        include CommandExecution
        
        def initialize(@vm : QEMU::VM, @interaction : QEMU::Interaction)
        end
        
        def write_file(path : String, content : String) : Nil
          GuestFileWriter.new(@vm.guest_agent_path).write(path, content)
        end
      end
    end
  
    module CMDDIntegration
      def bootstrap_cmdd : Bool
        return false unless guest_provisioned? || bootstrap
        install_cmdd
        true
      end
      
      def install_cmdd : Nil
        raise "Bootstrap required before cmdd" unless guest_provisioned?
        @cmdd_provisioner.install
      end
      
      def run_cmdd(commands_file : String) : Nil
        @cmdd_provisioner.run(commands_file)
      end
    end
  
    class CMDDProvisioner
      module CMDDCommand
        def cmdd_command : String
          "cmdd"
        end
      end
    
      module CMDDPreparation
        def prepare_cmdd : Nil
          Alpine::CMDDBuildWindow.new(@run.cmdd_build_log_path).start
          @run.bootstrap_step("install cmdd") do
            @apk_installer.install(
              "cmdd", CMDD::BINARY, "0.1.0"
            ) do |stream, chunk|
              @run.record_cmdd_build_output(stream, chunk)
            end
          rescue error
            raise "#{error.message}. Build log: #{@run.cmdd_build_log_path}"
          ensure
            @run.finish_cmdd_build_output
          end
        end
      end
    
      module Execute
        def execute_commands(commands_file : String) : Nil
          source = File.expand_path(commands_file)
          unless File.file?(source)
            raise "Command YAML file does not exist: #{source}"
          end
        
          relative = File.join("alpine", "cmdd", @run.id)
          directory = File.join(@shared_path, relative)
          Dir.mkdir_p(directory)
          File.copy(source, File.join(directory, "commands.yml"))
          guest_path = File.join("/mnt/shared", relative, "commands.yml")
        
          command = "cmdd #{guest_path}"
          @run.bootstrap_step("run cmdd command list") do
            @guest_agent.execute_streaming(
              command, 1800.seconds
            ) do |stream, chunk|
              io = stream == :stderr ? STDERR : STDOUT
              io.print(chunk)
              io.flush
            end
          end
        end
      end
    
      @guest_agent : Alpine::Agent::Bootstrap::GuestAgent
      @run : Alpine::Run
      @package_cache : Alpine::PackageCache?
      @shared_path : String
      @apk_installer : APKInstaller
      @installed = false
      
      include CMDDPreparation
      include CMDDCommand
      include Execute
      
      def initialize(
        @guest_agent : Alpine::Agent::Bootstrap::GuestAgent,
        @run : Alpine::Run,
        @package_cache : Alpine::PackageCache?,
        @shared_path : String,
        apk_installer : APKInstaller? = nil
      )
        @apk_installer = apk_installer ||
          APKInstaller.new(@guest_agent, @run, @shared_path, @package_cache)
      end
      
      def install : Nil
        return if @installed
        prepare_cmdd
        @installed = true
      end
      
      def run(commands_file : String) : Nil
        raise "cmdd is not installed" unless @installed
        execute_commands(commands_file)
      end
    end
  
    module ISO
      def default_iso_path(home : String = ENV.fetch("HOME")) : String
        File.expand_path(
          File.join(home, "Downloads", "ISOs", DEFAULT_ISO_FILENAME)
        )
      end
      
      def iso_path(
        override : String? = ENV[ISO_ENV]?,
        home : String = ENV.fetch("HOME")
      ) : String?
        if configured_path = override
          configured_path = configured_path.strip
          if configured_path.empty?
            raise ArgumentError.new("#{ISO_ENV} is set but empty")
          end
      
          path = File.expand_path(configured_path)
          valid = File.file?(path) && File.size(path) > 0
          unless valid
            raise ArgumentError.new(
              "#{ISO_ENV} must point to an existing, non-empty ISO: #{path}"
            )
          end
          path
        else
          path = default_iso_path(home)
          File.file?(path) && File.size(path) > 0 ? path : nil
        end
      end
    end
  
    module ISOBuild
      def start_iso_build(config_path : String) : Nil
        @iso_build_mutex.synchronize do
          raise "An ISO build is already running" if @iso_build_running
          @iso_build_running = true
        end
        log_path = File.join(@run.directory, "iso-build.log")
        File.write(log_path, "")
        Alpine::ISOBuildWindow.new(log_path).start
        spawn { perform_iso_build(config_path, log_path) }
      rescue error
        set_iso_build_running(false)
        raise error
      end
      
      def iso_build_running? : Bool
        @iso_build_mutex.synchronize { @iso_build_running }
      end
      
      private def set_iso_build_running(value : Bool) : Nil
        @iso_build_mutex.synchronize { @iso_build_running = value }
      end
    end
  
    module ISOBuildExecution
      private def perform_iso_build(
        config_path : String,
        log_path : String
      ) : Nil
        File.open(log_path, "a") do |log|
          @iso_provisioner.build(config_path) do |stream, chunk|
            log << "[#{stream}] " << chunk
            log.flush
          end
          log << "\n[agent] ISO build completed.\n"
        end
      rescue error
        File.open(log_path, "a") do |log|
          log << "\n[agent] ISO build failed: #{error.message}\n"
        end
      ensure
        set_iso_build_running(false)
      end
    end
  
    module ISOUpdate
      def update_iso_source(
        source_path : String? = nil,
        &on_output : Symbol, String ->
      ) : String
        update_binary("alpine.iso", source_path, &on_output)
      end
    end
  
    module ISOValidation
      def validate_iso(
        config_path : String,
        &on_output : Symbol, String ->
      ) : Nil
        raise "An ISO build is already running" if iso_build_running?
        @iso_provisioner.validate(config_path, &on_output)
      end
    end
  
    module Initialize
      module BootSource
        private def resolve_boot_source : Tuple(String?, Array(String))
          iso_path = Alpine::Agent.iso_path
          disks = existing_disks
          if iso_path
            Log.info { "Booting Alpine ISO from #{iso_path}" }
          elsif disks.empty?
            message = "Alpine ISO not found at "
            message += Alpine::Agent.default_iso_path
            message += "; no non-empty virtual disks in ./disks. Set "
            message += "#{Alpine::Agent::ISO_ENV} to select another ISO."
            raise message
          else
            Log.info { "Booting Alpine from disk #{disks.first}" }
          end
          {iso_path, iso_path ? [] of String : disks}
        end
        
        private def existing_disks : Array(String)
          return [] of String unless Dir.exists?("./disks")
          Dir.glob("./disks/*").select do |path|
            File.file?(path) && File.size(path) > 0
          end.sort
        end
      end
    
      module CacheLogging
        private def log_package_cache : Nil
          if cache = @package_cache
            Log.info { "Persistent APK cache: #{cache.host_directory}" }
          else
            Log.info { "Persistent APK cache is disabled" }
          end
        end
      end
    
      module GuestResources
        private def initialize_guest_resources(
          iso_path : String?
        ) : Tuple(QEMU::VM, Alpine::PackageCache?, QEMU::Interaction)
          vm = QEMU::VM.new(iso_path: iso_path, name: "Alpine")
          cache = if iso_path
            Alpine::PackageCache.for_iso(vm.shared_path, iso_path)
          end
          interaction = QEMU::Interaction.new(vm)
          {vm, cache, interaction}
        rescue error
          @run.finish("failed", error.message)
          raise error
        end
      end
    
      module Provisioners
        private def build_provisioners(
          guest_agent : Alpine::Agent::Bootstrap::GuestAgent
        ) : Tuple(CMDDProvisioner, ISOProvisioner,
          RuntimeProbeInstaller, APKInstaller)
          key = AgentSigningKey.new(Alpine::Run.state_directory)
          binary = BinaryUpdater.new(
            guest_agent, @package_cache, @vm.shared_path, key
          )
          apk = APKInstaller.new(
            guest_agent, @run, @vm.shared_path, @package_cache, binary
          )
          cmdd = CMDDProvisioner.new(
            guest_agent, @run, @package_cache, @vm.shared_path, apk
          )
          iso = ISOProvisioner.new(
            guest_agent, @run, @package_cache, @vm.shared_path, apk
          )
          probe = RuntimeProbeInstaller.new(
            guest_agent, @run, @vm.shared_path, apk
          )
          {cmdd, iso, probe, apk}
        end
      end
    
      include BootSource
      include GuestResources
      include CacheLogging
      include Provisioners
      
      def initialize
        @run = Alpine::Run.new
        begin
          Logger.attach_file(@run.agent_log_path)
          iso_path, disks = resolve_boot_source
          @run.set_boot_source(iso_path, disks)
        rescue error
          @run.finish("failed", error.message)
          raise error
        end
      
        vm, cache, interaction = initialize_guest_resources(iso_path)
        @vm = vm
        @package_cache = cache
        @interaction = interaction
        log_package_cache
        @bootstrapper = Bootstrap.new(
          @vm, @interaction, @run, @package_cache
        )
        guest_agent = Bootstrap::QMPGuestAgent.new(@vm, @interaction)
        @cmdd_provisioner, @iso_provisioner,
          @runtime_probe_installer, @apk_installer =
            build_provisioners(guest_agent)
        @iso_build_mutex = Mutex.new; @terminated = false
      end
    end
  
    module MKISO
      def mkiso(
        config_path : String,
        destination : String,
        &on_status : String ->
      ) : Nil
        @iso_build_mutex.synchronize do
          raise "An ISO build is already running" if @iso_build_running
          @iso_build_running = true
        end
        begin
          Alpine::MKISOBuilder.new(@run, @iso_provisioner)
            .run(config_path, destination, &on_status)
        ensure
          @iso_build_mutex.synchronize { @iso_build_running = false }
        end
      end
    end
  
    module PackageManagement
      def add_package(
        name : String,
        &on_output : Symbol, String -> 
      ) : Nil
        install_package(name, false, &on_output)
      end
      
      def update_package(
        name : String,
        &on_output : Symbol, String -> 
      ) : Nil
        install_package(name, true, &on_output)
      end
      
      private def install_package(
        name : String,
        refresh_source : Bool,
        &on_output : Symbol, String -> 
      ) : Nil
        binary = BinaryCatalog.fetch(name)
        @apk_installer.install(
          binary.package_name, binary, "0.1.0", refresh_source, &on_output
        )
      end
    end
  
    module RuntimeProbe
      def install_runtime_probe(
        &on_output : Symbol, String ->
      ) : Nil
        @runtime_probe_installer.install(&on_output)
      end
      
      def runtime_probe_log_path : String
        @runtime_probe_installer.log_path
      end
      
      def runtime_probe_binary_path : String
        @runtime_probe_installer.binary_path
      end
    end
  
    module Terminate
      def terminate : Bool
        return true if @terminated
        Log.info { "Terminating Alpine agent" }
      
        begin
          @terminated = @interaction.terminate
          if @terminated
            Log.info { "Alpine agent terminated" }
            @run.finish("completed")
          else
            Log.error { "Alpine agent reported a shutdown failure" }
            @run.finish("failed", "QEMU reported a shutdown failure")
          end
          @terminated
        rescue error
          @run.finish("failed", error.message)
          raise error
        end
      end
    end
  
    ISO_ENV = "ALPINE_AGENT_ISO"
    DEFAULT_ISO_FILENAME = "alpine-virt-3.25.1-x86_64.iso"
    @vm : QEMU::VM
    @interaction : QEMU::Interaction
    @package_cache : Alpine::PackageCache?
    @bootstrapper : Bootstrap
    @cmdd_provisioner : CMDDProvisioner
    @iso_provisioner : ISOProvisioner
    @runtime_probe_installer : RuntimeProbeInstaller
    @apk_installer : APKInstaller
    @iso_build_mutex : Mutex
    @iso_build_running = false
    getter vm : QEMU::VM
    getter interaction : QEMU::Interaction
    getter run : Alpine::Run
    def bootstrap : Bool; @bootstrapper.call; end
    def guest_provisioned? : Bool
      @bootstrapper.provisioned?
    end
    def guest_agent_ready? : Bool
      @bootstrapper.guest_agent_ready?
    end
    extend ISO
    include Initialize
    include Boot
    include CMDDIntegration
    include BinaryUpdate
    include RuntimeProbe
    include PackageManagement
    include ISOBuildExecution
    include ISOBuild
    include MKISO
    include ISOValidation
    include Terminate
  end

  class AgentSigningKey
    module Generate
      private def ensure_private_key : Nil
        temporary = "#{private_path}.tmp.#{Process.pid}"
        create_private_key(temporary)
      end
      
      private def create_private_key(temporary : String) : Nil
        unless File.file?(private_path)
          run_openssl(["genrsa", "-out", temporary, "2048"])
          File.chmod(temporary, 0o600)
          File.rename(temporary, private_path)
        end
        File.chmod(private_path, 0o600)
      ensure
        File.delete(temporary) if File.file?(temporary)
      end
      
      private def run_openssl(arguments : Array(String)) : Nil
        status = Process.run("openssl", arguments,
          output: Process::Redirect::Close,
          error: Process::Redirect::Close)
        raise "OpenSSL failed to manage Agent signing key" unless
          status.success?
      end
    end
  
    module PublicKey
      private def refresh_public_key : String
        temporary = "#{public_path}.tmp.#{Process.pid}"
        create_public_key(temporary)
      end
      
      private def create_public_key(temporary : String) : String
        run_openssl([
          "rsa", "-in", private_path, "-pubout", "-out", temporary
        ])
        File.chmod(temporary, 0o644)
        File.rename(temporary, public_path)
        File.read(public_path)
      ensure
        File.delete(temporary) if File.file?(temporary)
      end
      
      private def public_path : String
        File.join(@directory, "agent.rsa.pub")
      end
    end
  
    @directory : String
    getter private_key : String
    getter public_key : String
    getter fingerprint : String
    include Generate
    include PublicKey
    
    def initialize(state_directory : String)
      @directory = File.join(File.expand_path(state_directory), "keys")
      Dir.mkdir_p(@directory)
      File.chmod(@directory, 0o700)
      ensure_private_key
      @private_key = File.read(private_path)
      @public_key = refresh_public_key
      @fingerprint = Digest::SHA256.hexdigest(@public_key)
    end
    
    private def private_path : String
      File.join(@directory, "agent.rsa")
    end
  end

  class Binary
    module Compiler
      def rust? : Bool
        target.ends_with?(".rs")
      end
      
      def compiler_name : String
        rust? ? "rustc" : "crystal"
      end
    end
  
    module Fingerprint
      def fingerprint : String
        flags = rust? ? "rustc --edition=2021 -C opt-level=1" :
          "crystal --release --static --no-debug"
        definition = [
          "format=3", name, package_name, repository, revision, branch, target,
          install_path, compiler_name, "flags=#{flags}",
          "shards=#{shards}", "packages=#{packages.join(",")}",
          source_path ? "source_path=#{source_path}" : "source_path=remote",
        ].join("\n")
        Digest::SHA256.hexdigest(definition)
      end
    end
  
    module Initialize
      def initialize(
        @name : String,
        @repository : String,
        @revision : String,
        @target : String,
        @install_path : String,
        @branch : String = "main",
        @shards : Bool = false,
        packages : Array(String) = [] of String,
        @source_path : String? = nil,
        package_name : String? = nil
      )
        @packages = packages.uniq.sort
        @package_name = package_name || name.gsub(".", "-")
        validate!
      end
    end
  
    module Validate
      private def validate! : Nil
        raise ArgumentError.new("invalid binary name") unless
          name.matches?(/\A[a-z0-9][a-z0-9.-]*\z/)
        unless package_name.matches?(/\A[a-z0-9][a-z0-9-]*\z/)
          raise ArgumentError.new("invalid APK package name")
        end
        valid_repo = /\Ahttps:\/\/[A-Za-z0-9._\/:+-]+\z/
        raise ArgumentError.new("invalid source repository") unless
          repository.matches?(valid_repo)
        valid_sha = /\A[0-9a-f]{40}\z/
        raise ArgumentError.new("invalid source revision") unless
          revision.matches?(valid_sha)
        valid_branch = /\A[A-Za-z0-9][A-Za-z0-9._\/-]*\z/.matches?(branch)
        valid_branch &&= !branch.includes?("..")
        raise ArgumentError.new("invalid source branch") unless valid_branch
        if path = source_path
          expected = "/mnt/shared/alpine/bin/sources/#{name}/#{revision}"
          raise ArgumentError.new("invalid staged source path") unless
            path == expected
        end
        valid_target = /\Asrc\/[A-Za-z0-9._\/-]+\.(cr|rs)\z/
        unless valid_target.matches?(target) && !target.includes?("..")
          raise ArgumentError.new("invalid source target")
        end
        valid_install = ["/usr/bin/", "/usr/local/bin/"].any? do |prefix|
          install_path.starts_with?(prefix)
        end
        raise ArgumentError.new("invalid installation path") unless
          valid_install && File.basename(install_path) == name
        packages.each do |package|
          valid = package.matches?(/\A[a-z0-9][a-z0-9-]*\z/)
          raise ArgumentError.new("invalid APK package") unless valid
        end
      end
    end
  
    @name : String
    @package_name : String
    @repository : String
    @revision : String
    @branch : String
    @target : String
    @install_path : String
    @shards : Bool
    @packages : Array(String)
    @source_path : String?
    getter name : String
    getter package_name : String
    getter repository : String
    getter revision : String
    getter branch : String
    getter target : String
    getter install_path : String
    getter shards : Bool
    getter packages : Array(String)
    getter source_path : String?
    include Fingerprint
    include Validate
    include Compiler
    include Initialize
  end

  class BinaryBuilder
    module Build
      private def build : String
        commands = [
          "echo 'Building Agent-signed APK for #{@binary.name}'",
          "echo 'Installing build dependencies'",
          apk_add_command(compiler_packages),
          "install -d -m 777 '/mnt/shared/alpine/shards-cache'",
          "if ! id agent-build >/dev/null 2>&1; then " +
            "adduser -D -H -s /bin/sh agent-build; fi",
          "work='#{@work}'",
          "rm -rf '#{@package_root}'",
          "install -d -m 700 '#{@package_root}'",
          "mkdir -p \"$work/home\" \"$work/bin\"",
          "trap 'rm -rf \"$work\"' EXIT",
          source_checkout,
          "chown -R agent-build:agent-build '#{@work}'",
          build_script,
          verify_static,
          stage_package,
        ]
        commands.join("\n")
      end
    end
  
    module BuildScript
      private def build_script : String
        lines = [
          "set -eu",
          "export HOME='#{@work}/home'",
          "export SHARDS_CACHE_PATH='/mnt/shared/alpine/shards-cache'",
        ]
        lines << "cd '#{@work}'"
        if @binary.shards
          lines << "if shards install --local; then :; else shards install; fi"
        end
        lines << compile_command
        header = "cat > '#{@work}/build.sh' <<'AGENT_BUILD_SCRIPT'\n"
        runner = "\nAGENT_BUILD_SCRIPT\n"
        runner += "chmod 644 '#{@work}/build.sh'\n"
        runner += "su -s /bin/sh -c 'sh #{@work}/build.sh' agent-build"
        header + lines.join("\n") + runner
      end
    end
  
    module CacheCheck
      private def cache_check : String
        [
          "if [ -s \"$package\" ] && [ -s \"$manifest\" ] && \\",
          "  [ -s \"$checksum\" ] && \\",
          "  grep -Fxq 'format: #{Alpine::BinaryBuilder::BUILD_FORMAT}' " +
            "\"$manifest\" && \\",
          "  grep -Fxq 'package: #{@binary.package_name}' " +
            "\"$manifest\" && \\",
          "  grep -Fxq 'version: #{apk_version}' \"$manifest\" && \\",
          "  grep -Fxq 'source: #{@binary.revision}' \"$manifest\" && \\",
          "  grep -Fxq 'definition: #{@binary.fingerprint}' " +
            "\"$manifest\" && \\",
          "  grep -Fxq 'key: #{@key_fingerprint}' \"$manifest\" && \\",
          "  grep -Fxq \"architecture: $architecture\" " +
            "\"$manifest\" && \\",
          "  sha256sum -c \"$checksum\" >/dev/null 2>&1 && \\",
          "  apk --keys-dir '#{Alpine::BinaryBuilder::KEYRING}' " +
            "verify \"$package\" >/dev/null 2>&1 && \\",
          "  apk adbdump --format json \"$package\" > \"$metadata\" && \\",
          "  tr -d '[:space:]' < \"$metadata\" > \"$metadata.compact\" && \\",
          "  grep -Fq '\"name\":\"#{@binary.package_name}\"' " +
            "\"$metadata.compact\" && \\",
          "  grep -Fq '\"version\":\"#{apk_version}\"' " +
            "\"$metadata.compact\" && \\",
          "  grep -Fq \"\\\"arch\\\":\\\"$architecture\\\"\" " +
            "\"$metadata.compact\"; then",
        ].join("\n")
      end
    end
  
    module CacheVariables
      private def cache_variables : String
        root = File.join(
          Alpine::BinaryBuilder::CACHE_ROOT, @binary.package_name,
          @binary.revision, @binary.fingerprint, @key_fingerprint, @version
        )
        [
          "architecture=\"$(apk --print-arch)\"",
          "cache_dir='#{root}/'\"$architecture\"",
          "package=\"$cache_dir/#{@binary.package_name}-#{apk_version}.apk\"",
          "manifest=\"$package.manifest\"",
          "checksum=\"$package.sha256\"",
          "metadata='#{Alpine::BinaryBuilder::KEY_ROOT}/package.json'",
        ].join("\n")
      end
    end
  
    module Commands
      def command : String
        [
          "set -eu", cache_variables, cache_check,
          "  echo 'Using cached Agent-signed APK'",
          install_package, "  echo AGENT_APK_CACHE_HIT",
          "  exit 0", "fi", build, "echo AGENT_APK_READY",
        ].join("\n")
      end
    end
  
    module Compile
      private def compile_command : String
        if @binary.rust?
          rust_command
        else
          "crystal build '#{@binary.target}' --release --static " +
            "--no-debug -o 'bin/#{@binary.name}'"
        end
      end
      
      private def rust_command : String
        [
          "version=\"$(rustc --version)\"",
          "host=\"$(rustc -vV | sed -n 's/^host: //p')\"",
          "RUSTC_VERSION=\"$version\" RUSTC_HOST=\"$host\" \\",
          "  rustc --edition=2021 -C opt-level=1 \\",
          "  -C target-feature=+crt-static \\",
          "  '#{@binary.target}' -o 'bin/#{@binary.name}'",
        ].join("\n")
      end
      
      private def verify_static : String
        [
          "test -s '#{@work}/bin/#{@binary.name}'",
          "readelf -l '#{@work}/bin/#{@binary.name}' > " +
            "'#{@work}/program.headers'",
          "readelf -d '#{@work}/bin/#{@binary.name}' > " +
            "'#{@work}/program.dynamic'",
          "! grep -q INTERP '#{@work}/program.headers'",
          "! grep -q NEEDED '#{@work}/program.dynamic'",
        ].join("\n")
      end
    end
  
    module Dependencies
      def apk_add_command(packages : Array(String)) : String
        list = packages.join(" ")
        [
          "release=\"$(cut -d. -f1,2 /etc/alpine-release)\"",
          "mirror='https://dl-cdn.alpinelinux.org/alpine/v'\"$release\"",
          "apk_repositories=\"-X $mirror/main -X $mirror/community\"",
          "apk_cache='/mnt/shared/alpine/apk-cache/v'" +
            "\"$release\"/$(apk --print-arch)",
          "mkdir -p \"$apk_cache\"; " +
            "cache_link=\"$(readlink /etc/apk/cache 2>/dev/null || true)\"",
          "if [ \"$cache_link\" != \"$apk_cache\" ]; then",
          "  if [ -d /etc/apk/cache ]; then " +
            "cp -a /etc/apk/cache/. \"$apk_cache/\"; fi",
          "  rm -rf /etc/apk/cache && " +
            "ln -s \"$apk_cache\" /etc/apk/cache",
          "fi",
          "if apk $apk_repositories --no-network --cache-dir " +
            "\"$apk_cache\" --cache-predownload add #{list}; then :",
          "else",
          "  echo 'Refreshing Alpine indexes for build dependencies'",
          "  apk $apk_repositories --cache-dir \"$apk_cache\" update",
          "  apk $apk_repositories --cache-dir \"$apk_cache\" " +
            "--cache-predownload add #{list}",
          "fi",
        ].join("\n")
      end
      private def compiler_packages : Array(String)
        packages = %w(apk-tools binutils git) + @binary.packages
        if @binary.rust?
          packages << "rust"
        else
          packages.concat(%w(crystal gc-static))
          packages << "shards" if @binary.shards
        end
        packages.uniq.sort
      end
    end
  
    module Initialize
      def initialize(
        @binary : Alpine::Binary,
        @package_cache : Alpine::PackageCache?,
        @key_fingerprint : String,
        @version : String = "0.1.0"
      )
        suffix = "#{Process.pid}-#{Random.rand(1..99999999)}"
        @work = "/tmp/alpine-agent-build-#{suffix}"
        @package_root = "#{Alpine::BinaryBuilder::KEY_ROOT}/package-root"
      end
    end
  
    module Install
      private def install_package : String
        [
          "apk del '#{@binary.package_name}' >/dev/null 2>&1 || true",
          "install -d -m 755 '#{Alpine::BinaryBuilder::INSTALL_KEYRING}'",
          "cp -a /etc/apk/keys/. " +
            "'#{Alpine::BinaryBuilder::INSTALL_KEYRING}/'",
          "install -m 644 '#{Alpine::BinaryBuilder::KEYRING}/agent.rsa.pub' " +
            "'#{Alpine::BinaryBuilder::INSTALL_KEYRING}/agent.rsa.pub'",
          "apk --no-network --force-non-repository --keys-dir " +
            "'#{Alpine::BinaryBuilder::INSTALL_KEYRING}' add \"$package\"",
        ].join("\n")
      end
    end
  
    module PackageVersion
      private def apk_version : String
        hash = @binary.revision + @binary.fingerprint
        "#{@version}_git0~#{hash}-r0"
      end
      
      private def package_command : String
        [
          "apk --sign-key '#{Alpine::BinaryBuilder::PRIVATE_KEY}' mkpkg",
          "--info 'name:#{@binary.package_name}'",
          "--info 'version:#{apk_version}'",
          "--info \"arch:$(apk --print-arch)\"",
          "--info 'description:Agent-built #{@binary.name}'",
          "--files '#{@package_root}'",
          "--output '#{Alpine::BinaryBuilder::SIGNED_APK}'",
        ].join(" \\\n  ")
      end
    end
  
    module SignatureCommand
      def sign_command : String
        [
          "set -eu", cache_variables,
          package_command,
          "apk --keys-dir '#{Alpine::BinaryBuilder::KEYRING}' " +
            "verify '#{Alpine::BinaryBuilder::SIGNED_APK}'",
          store_package, install_package,
          "echo AGENT_APK_INSTALLED",
        ].join("\n")
      end
    end
  
    module SourceCheckout
      private def source_checkout : String
        if path = @binary.source_path
          "cp -R '#{path}/.' '#{@work}'"
        else
          [
            "git init '#{@work}' >/dev/null 2>&1",
            "git -C '#{@work}' fetch --depth 1 " +
              "'#{@binary.repository}' '#{@binary.revision}'",
            "git -C '#{@work}' checkout --detach FETCH_HEAD",
          ].join(" && ")
        end
      end
    end
  
    module StagePackage
      private def stage_package : String
        destination = "#{@package_root}#{@binary.install_path}"
        [
          "install -Dm755 '#{@work}/bin/#{@binary.name}' " +
            "'#{destination}'",
          "chown -R root:root '#{@package_root}'",
          "chmod -R go-w '#{@package_root}'",
        ].join("\n")
      end
    end
  
    module Store
      private def store_package : String
        [
          "mkdir -p \"$cache_dir\"",
          "cache_tmp=\"$package.tmp.$$\"",
          "install -m 644 '#{Alpine::BinaryBuilder::SIGNED_APK}' " +
            "\"$cache_tmp\"",
          "mv -f \"$cache_tmp\" \"$package\"",
          "checksum_tmp=\"$checksum.tmp.$$\"",
          "sha256sum \"$package\" > \"$checksum_tmp\"",
          "mv -f \"$checksum_tmp\" \"$checksum\"",
          "compiler_version=\"$(#{@binary.compiler_name} --version | " +
            "sed -n '1p')\"",
          "shards_version=\"$(shards --version 2>/dev/null || true)\"",
          "manifest_tmp=\"$manifest.tmp.$$\"",
          manifest_fields,
          "mv -f \"$manifest_tmp\" \"$manifest\"",
        ].join("\n")
      end
      
      private def manifest_fields : String
        [
          "printf 'format: %s\\npackage: %s\\nversion: %s\\nsource: %s\\n' " +
            "'#{Alpine::BinaryBuilder::BUILD_FORMAT}' " +
            "'#{@binary.package_name}' '#{apk_version}' " +
            "'#{@binary.revision}' > \"$manifest_tmp\"",
          "printf 'definition: %s\\narchitecture: %s\\nkey: %s\\n' " +
            "'#{@binary.fingerprint}' \"$architecture\" " +
            "'#{@key_fingerprint}' >> \"$manifest_tmp\"",
          "printf 'compiler: %s\\nshards: %s\\n' " +
            "\"$compiler_version\" \"$shards_version\" " +
            ">> \"$manifest_tmp\"",
        ].join("\n")
      end
    end
  
    KEY_ROOT = "/run/alpine-agent"
    CACHE_ROOT = "/mnt/shared/alpine/apk-cache/agent"
    KEYRING = "#{KEY_ROOT}/keyring"
    INSTALL_KEYRING = "#{KEY_ROOT}/install-keyring"
    PRIVATE_KEY = "#{KEY_ROOT}/private/agent.rsa"
    SIGNED_APK = "#{KEY_ROOT}/signed.apk"
    BUILD_FORMAT = "3"
    @binary : Binary
    @package_cache : Alpine::PackageCache?
    @key_fingerprint : String
    @version : String
    @work : String
    @package_root : String
    getter binary : Binary
    include CacheVariables
    include CacheCheck
    include Dependencies
    include Build
    include BuildScript
    include SourceCheckout
    include Compile
    include PackageVersion
    include StagePackage
    include Store
    include Install
    include Initialize
    include Commands
    include SignatureCommand
  end

  class BinaryCatalog
    def self.all : Array(Binary)
      [
        ISOProvisioner::BINARY,
        RuntimeProbeInstaller::BINARY,
        CMDD::BINARY,
      ]
    end
    
    def self.fetch(name : String) : Binary
      name = "alpine-runtime-probe" if name == "runtime-probe"
      all.find { |binary| binary.name == name } ||
        raise ArgumentError.new("Unknown package: #{name}")
    end
  end

  class BinarySourceUpdater
    module Checkout
      private def checkout(&on_output : String ->) : Nil
        if Dir.exists?(@checkout_path)
          git = File.join(@checkout_path, ".git")
          raise "Managed #{@binary.name} checkout is invalid" unless
            File.exists?(git)
          fetch = [
            "-C", @checkout_path, "fetch", "--depth", "1",
            "origin", @binary.branch,
          ]
          run_command("git", fetch, @checkout_path, &on_output)
          reset = ["-C", @checkout_path, "reset", "--hard", "FETCH_HEAD"]
          run_command("git", reset, @checkout_path, &on_output)
        else
          clone = [
            "clone", "--depth", "1", "--single-branch",
            "--branch", @binary.branch, @binary.repository, @checkout_path,
          ]
          run_command("git", clone, nil, &on_output)
        end
      end
    end
  
    module Commands
      private def run_command(
        name : String,
        arguments : Array(String),
        chdir : String?,
        &on_output : String ->
      ) : Nil
        output = IO::Memory.new
        status = Process.run(
          name, arguments, chdir: chdir,
          output: output, error: output
        )
        result = output.to_s
        yield(result) unless result.empty?
        unless status.success?
          message = "#{name} failed with exit code #{status.exit_code}"
          raise "#{message}: #{result}" unless result.empty?
          raise message
        end
      end
    end
  
    module CopySource
      private def copy_source_files(destination : String) : Nil
        source_files.each do |source|
          relative = source.sub("#{@checkout_path}/", "")
          target = File.join(destination, relative)
          Dir.mkdir_p(File.dirname(target))
          File.copy(source, target)
        end
      end
      
      private def remove_entry(path : String) : Nil
        if File.symlink?(path) || File.file?(path)
          File.delete(path)
        elsif Dir.exists?(path)
          Dir.children(path).each do |entry|
            remove_entry(File.join(path, entry))
          end
          Dir.delete(path)
        end
      end
    end
  
    module FallbackSource
      private def fallback_source(
        error : Exception,
        &on_output : String -> 
      ) : Nil
        snapshot = self.class.latest_snapshot(@binary, @shared_path)
        if snapshot
          @checkout_path = snapshot
          @refresh_checkout = false
          yield("Using cached #{@binary.name} source snapshot.\n")
        elsif valid_checkout?
          yield("Using existing #{@binary.name} checkout.\n")
        else
          raise error
        end
      end
      
      private def valid_checkout? : Bool
        git = File.join(@checkout_path, ".git")
        target = File.join(@checkout_path, @binary.target)
        File.exists?(git) && File.file?(target)
      end
    end
  
    module PrepareSource
      private def prepare_source(
        &on_output : String -> 
      ) : Nil
        if @refresh_checkout
          Dir.mkdir_p(File.dirname(@checkout_path))
          yield("Refreshing #{@binary.name} #{@binary.branch}...\n")
          begin
            checkout(&on_output)
          rescue error
            fallback_source(error, &on_output)
          end
        else
          yield("Using local #{@binary.name} source...\n")
        end
        validate_source
      end
    end
  
    module Revision
      private def current_revision : String
        content = String.build do |buffer|
          source_files.each do |path|
            buffer << path.sub("#{@checkout_path}/", "") << '\0'
            buffer << File.read(path) << '\0'
          end
        end
        Digest::SHA256.hexdigest(content)[0, 40]
      end
    end
  
    module SnapshotLookup
      def latest_snapshot(
        binary : Alpine::Binary,
        shared_path : String
      ) : String?
        root = File.join(
          File.expand_path(shared_path), "alpine", "bin", "sources",
          binary.name
        )
        return nil unless Dir.exists?(root)
        paths = Dir.children(root).select do |name|
          path = File.join(root, name)
          name.matches?(/\A[0-9a-f]{40}\z/) &&
            File.file?(File.join(path, binary.target))
        end.map { |name| File.join(root, name) }
        paths.max_by { |path| File.info(path).modification_time }
      end
      
      def available_source(
        binary : Alpine::Binary,
        shared_path : String
      ) : String?
        latest_snapshot(binary, shared_path) || local_checkout(binary)
      end
      
      private def local_checkout(binary : Alpine::Binary) : String?
        path = File.join(
          Alpine::Run.state_directory, "sources", binary.name
        )
        return nil unless File.exists?(File.join(path, ".git"))
        File.file?(File.join(path, binary.target)) ? path : nil
      end
    end
  
    module SourceFiles
      private def source_files : Array(String)
        files = [] of String
        collect_source_files(@checkout_path, files)
        files.sort
      end
      
      private def collect_source_files(
        directory : String,
        files : Array(String)
      ) : Nil
        Dir.children(directory).sort.each do |entry|
          next if entry == ".git"
          path = File.join(directory, entry)
          if Dir.exists?(path)
            collect_source_files(path, files)
          elsif File.file?(path)
            files << path
          end
        end
      end
    end
  
    module Stage
      private def stage_source(
        revision : String,
        &on_output : String -> 
      ) : Nil
        Dir.mkdir_p(@staged_path)
        target = File.join(@staged_path, revision)
        unless Dir.exists?(target)
          temporary = "#{target}.tmp-#{Process.pid}"
          remove_entry(temporary)
          Dir.mkdir_p(temporary)
          copy_source_files(temporary)
          File.rename(temporary, target)
        end
        File.touch(target)
        yield("Staged #{@binary.name} source snapshot #{revision}.\n")
      end
    end
  
    module ValidateSource
      private def validate_source : Nil
        entrypoint = File.join(@checkout_path, @binary.target)
        raise "#{@binary.name} source target not found: #{entrypoint}" unless
          File.file?(entrypoint)
        git = File.join(@checkout_path, ".git")
        snapshot = @checkout_path.starts_with?("#{@staged_path}/")
        raise "#{@binary.name} source must be Git or staged" unless
          File.exists?(git) || snapshot
      end
    end
  
    @binary : Alpine::Binary
    @checkout_path : String
    @staged_path : String
    @shared_path : String
    @refresh_checkout : Bool
    
    include Commands
    include Checkout
    include PrepareSource
    include FallbackSource
    include Revision
    include SourceFiles
    include Stage
    include CopySource
    include ValidateSource
    extend SnapshotLookup
    def initialize(
      @binary : Alpine::Binary,
      shared_path : String,
      source_path : String? = nil
    )
      @shared_path = File.expand_path(shared_path)
      @refresh_checkout = source_path.nil?
      @checkout_path = source_path ? File.expand_path(source_path) :
        File.join(Alpine::Run.state_directory, "sources", @binary.name)
      @staged_path = File.join(
        @shared_path, "alpine", "bin", "sources", @binary.name
      )
    end
    
    def update(&on_output : String ->) : String
      prepare_source(&on_output)
      revision = current_revision
      stage_source(revision, &on_output)
      revision
    end
  end

  class BinaryUpdater
    module Finalize
      private def finalize_package(
        builder : BinaryBuilder,
        ready : Bool,
        cached : Bool,
        key : AgentSigningKey,
        &on_output : Symbol, String ->
      ) : Nil
        if ready
          @guest_agent.write_file(
            PRIVATE_KEY_PATH, key.private_key
          )
          @guest_agent.execute(
            "chmod 600 '#{PRIVATE_KEY_PATH}'"
          )
          @guest_agent.execute_streaming(
            builder.sign_command, 1800.seconds, &on_output
          )
        elsif !cached
          raise "Agent APK build returned no completion marker"
        end
      end
    end
  
    module SigningTransfer
      private def prepare_signing_area : Nil
        command = [
          "rm -rf '/run/alpine-agent'",
          "install -d -m 700 '/run/alpine-agent'",
          "install -d -m 700 '/run/alpine-agent/keyring'",
          "install -d -m 700 '/run/alpine-agent/private'",
        ].join(" && ")
        @guest_agent.execute(command)
      end
      
      private def cleanup_signing_area : Nil
        command = "rm -rf '/run/alpine-agent' && " +
          "test ! -e '/run/alpine-agent'"
        @guest_agent.execute(command)
      end
    end
  
    module StagedBinary
      private def staged_binary(
        binary : Alpine::Binary,
        revision : String
      ) : Alpine::Binary
        path = "/mnt/shared/alpine/bin/sources/#{binary.name}/#{revision}"
        Alpine::Binary.new(
          name: binary.name, package_name: binary.package_name,
          repository: binary.repository, revision: revision,
          target: binary.target, install_path: binary.install_path,
          branch: binary.branch, shards: binary.shards,
          packages: binary.packages, source_path: path
        )
      end
    end
  
    module Update
      def update(
        binary : Alpine::Binary,
        source_path : String? = nil,
        version : String = "0.1.0",
        &on_output : Symbol, String ->
      ) : String
        key = @signing_key
        source = BinarySourceUpdater.new(binary, @shared_path, source_path)
        revision = source.update { |chunk| on_output.call(:stdout, chunk) }
        build = staged_binary(binary, revision)
        builder = BinaryBuilder.new(build, @package_cache,
          key.fingerprint, version)
        begin
          prepare_signing_area
          @guest_agent.write_file(PUBLIC_KEY_PATH, key.public_key)
          @guest_agent.execute(
            "chmod 644 '#{PUBLIC_KEY_PATH}'"
          )
          ready = false
          cached = false
          @guest_agent.execute_streaming(
            builder.command, 1800.seconds
          ) do |stream, chunk|
            ready ||= chunk.includes?("AGENT_APK_READY")
            cached ||= chunk.includes?("AGENT_APK_CACHE_HIT")
            on_output.call(stream, chunk)
          end
          finalize_package(builder, ready, cached, key, &on_output)
        ensure
          cleanup_signing_area
        end
        revision
      end
    end
  
    KEY_ROOT = "/run/alpine-agent"
    PUBLIC_KEY_PATH = "#{KEY_ROOT}/keyring/agent.rsa.pub"
    PRIVATE_KEY_PATH = "#{KEY_ROOT}/private/agent.rsa"
    @guest_agent : Alpine::Agent::Bootstrap::GuestAgent
    @package_cache : Alpine::PackageCache?
    @shared_path : String
    @signing_key : AgentSigningKey
    include Update
    include StagedBinary
    include SigningTransfer
    include Finalize
    
    def initialize(
      @guest_agent : Alpine::Agent::Bootstrap::GuestAgent,
      @package_cache : Alpine::PackageCache?,
      @shared_path : String,
      signing_key : AgentSigningKey? = nil
    )
      @signing_key = signing_key || AgentSigningKey.new(
        Alpine::Run.state_directory
      )
    end
  end

  module CLI
    def self.run(arguments : Array(String) = ARGV.dup) : Nil
      args = arguments.dup
      command = args.shift?
    
      case command
      when "boot"
        Act::Boot.new(args).run
      when "cmdd"
        Act::CMDD.new(args).run
      when "mkiso"
        Act::MKISO.new(args).run
      else
        STDERR.puts "Usage: alpine.agent boot | cmdd | mkiso [PATH]"
        STDERR.puts "       alpine.agent --help | --version"
        exit 1
      end
    end
  
    class Act
      getter arguments : Array(String)
      
      def initialize(@arguments : Array(String) = [] of String)
        validate_arguments
      end
      
      def validate_arguments
      end
      
      def run : Nil
        agent = Alpine::Agent.new
        Signal::INT.trap { agent.terminate && exit }
        Signal::TERM.trap { agent.terminate && exit }
        begin
          agent.boot
          perform(agent)
        ensure
          agent.terminate
        end
      end
      
      protected def perform(agent : Alpine::Agent) : Nil
      end
    
      class Boot < Act
        def validate_arguments
          unless @arguments.empty?
            STDERR.puts "Usage: alpine.agent boot"
            exit 1
          end
        end
        
        protected def perform(agent : Alpine::Agent) : Nil
          Log.info { "Alpine agent is running. Starting REPL." }
          Alpine::REPL.new(agent).run
        end
      end
    
      class CMDD < Act
        def validate_arguments
          if @arguments.size > 1
            STDERR.puts "Usage: alpine.agent cmdd [PATH_TO_YAML_FILE]"
            exit 1
          end
          if path = @arguments.first?
            unless File.file?(path)
              STDERR.puts "YAML file not found: #{path}"
              exit 1
            end
          end
        end
        
        protected def perform(agent : Alpine::Agent) : Nil
          Log.info { "Alpine agent is running. Starting cmdd REPL." }
          Alpine::REPL.new(agent, true, @arguments.first?).run
        end
      end
    
      class MKISO < Act
        module ConfigPath
          private def config_path(
            agent, path
          ) : Tuple(String, Bool)
            if path && config_argument?(path)
              {expand_argument_path(path), true}
            else
              config = File.join(agent.run.directory, "mkiso-default.yml")
              File.write(config, Alpine::MKISOConfig::DEFAULT_CONFIG)
              {config, false}
            end
          end
          
          private def config_argument?(path : String) : Bool
            extension = File.extname(path).downcase
            return true if %w(.yml .yaml).includes?(extension)
            extension != ".iso" && File.file?(path)
          end
          
          private def expand_argument_path(path : String) : String
            home = ENV.fetch("HOME", Dir.current)
            return home if path == "~"
            return File.expand_path(File.join(home, path[2..])) if
              path.starts_with?("~/")
            File.expand_path(path)
          end
        end
      
        module Paths
          private def resolve_paths(agent) : Tuple(String, String)
            path = @arguments.first?
            config, shared = config_path(agent, path)
            resolved = File.join(agent.run.directory, "mkiso-resolved.yml")
            config = Alpine::MKISOConfig.resolve_filename(
              config, resolved, agent.run.id
            )
            settings = Alpine::MKISOConfig.read(config)
            destination = if shared
              settings.host_output_path(nil, agent.vm.shared_path)
            else
              settings.host_output_path(path)
            end
            {config, destination}
          end
        end
      
        include ConfigPath
        include Paths
        
        def validate_arguments
          if @arguments.size > 1
            STDERR.puts "Usage: alpine.agent mkiso [PATH]"
            exit 1
          end
          if path = @arguments.first?
            expanded = expand_argument_path(path)
            if config_argument?(expanded) && !File.file?(expanded)
              STDERR.puts "YAML config not found: #{expanded}"
              exit 1
            end
          end
        end
        
        protected def perform(agent : Alpine::Agent) : Nil
          config, destination = resolve_paths(agent)
          Log.info { "Alpine agent is running. Starting mkiso REPL." }
          request = Alpine::MKISORequest.new(config, destination)
          Alpine::REPL.new(agent, mkiso_request: request).run
        end
      end
    end
  end

  class CMDD
    SOURCE_REPOSITORY = "https://github.com/ch1c0t/cmdd.git"
    SOURCE_REVISION = "ad4b7233c0f52abfed0d37cfc1f3cf8bed5e1adf"
    
    BINARY = Alpine::Binary.new(
      name: "cmdd",
      repository: SOURCE_REPOSITORY,
      revision: SOURCE_REVISION,
      target: "src/bin/cmdd.cr",
      install_path: "/usr/bin/cmdd",
      shards: true,
      packages: %w(pcre2-static yaml-static)
    )
  end

  class CMDDBuildWindow
    SESSION = "=alpine"
    NAME = "cmdd-build"
    
    def initialize(@path : String, @tmux_command : String = "tmux"); end
    
    def start : Nil
      target = existing_target
      command = "exec tail -f -n +1 -- #{shell_quote(@path)}"
      args = target ? ["respawn-window", "-k", "-t", target, command] :
        ["new-window", "-d", "-t", SESSION, "-n", NAME, command]
      status = Process.run(@tmux_command, args,
        output: Process::Redirect::Close,
        error: Process::Redirect::Close)
      unless status.success?
        Log.warn { "Failed to start cmdd build log window" }
      end
    rescue error
      Log.warn { "Failed to start cmdd build log window: #{error}" }
    end
    
    private def existing_target : String?
      output = IO::Memory.new
      Process.run(@tmux_command, ["list-windows", "-t", SESSION,
        "-F", "\#{window_id}|\#{window_name}"],
        output: output, error: Process::Redirect::Close)
      line = output.to_s.lines.find do |entry|
        entry.chomp.split("|", 2).last? == NAME
      end
      line.try { |entry| "#{SESSION}:#{entry.chomp.split("|", 2).first}" }
    end
    
    private def shell_quote(value : String) : String
      "'" + value.gsub("'", "'\\''") + "'"
    end
  end

  class GuestConsole
    module CommandErrors
      def command_error?(text : String) : Bool
        messages = [
          "error:", "not found", "no such file or directory",
          "does not exist", "not a mountpoint", "not a mount point",
          "permission denied", "operation not permitted", "failed",
          "unable to", "can't ", "cannot ",
        ]
        normalized = text.downcase
        messages.any? { |message| normalized.includes?(message) }
      end
    end
  
    module Font
      def font_path(height : Int32) : String
        unless FONT_HEIGHTS.includes?(height)
          available = FONT_HEIGHTS.map(&.to_s).join(", ")
          message = "Unsupported font height #{height}px. "
          message += "Available heights: #{available}."
          raise ArgumentError.new(message)
        end
        "/usr/share/consolefonts/ter-1#{height}n.psf.gz"
      end
    end
  
    module Keyboard
      def keycodes(character : Char) : Array(String)
        case character
        when 'a'..'z', '0'..'9' then [character.to_s]
        when ' ' then ["spc"]
        when '-' then ["minus"]
        when '_' then ["shift", "minus"]
        when '/' then ["slash"]
        when '.' then ["dot"]
        when '=' then ["equal"]
        else
          raise ArgumentError.new(
            "Unsupported guest-console character: #{character.inspect}"
          )
        end
      end
      
      def input_timeout(command : String) : Time::Span
        command.size.seconds
      end
    end
  
    module Output
      def command_output(text : String) : String
        lines = text.lines
        prompt_index = lines.rindex do |candidate|
          normalized = normalized_line(candidate)
          normalized.includes?("localhost") && normalized.ends_with?("#")
        end
        return "" unless prompt_index
      
        command_index = lines[0...prompt_index].rindex do |candidate|
          normalized = normalized_line(candidate)
          is_command = normalized.includes?("localhost")
          is_command &&
            normalized.includes?("#") &&
            !normalized.ends_with?("#")
        end
        return "" unless command_index
      
        lines[(command_index + 1)...prompt_index].join("\n").strip
      end
    end
  
    module Prompt
      private def normalized_line(line : String) : String
        line.downcase.gsub(/\s+/, "").gsub(/[_█▏▎▌]+$/, "")
      end
      
      def prompt?(text : String) : Bool
        line = text.lines.reverse_each
          .map { |candidate| normalized_line(candidate) }
          .find { |candidate| !candidate.empty? }
        !!(line && line.includes?("localhost") && line.ends_with?("#"))
      end
      
      def command_complete?(text : String) : Bool
        prompt?(text)
      end
    end
  
    FONT_HEIGHTS = [12, 14, 16, 18, 20, 22, 24, 28, 32] of Int32
    
    extend Font
    extend Keyboard
    extend CommandErrors
    extend Prompt
    extend Output
  end

  class GuestFileWriter
    module Request
      private def synchronize(socket : UNIXSocket) : Nil
        id = Random.rand(1..Int32::MAX)
        result = request(socket, "guest-sync", {"id" => JSON::Any.new(id)})
        raise "QEMU Guest Agent synchronization failed" unless
          result.as_i == id
      end
      
      private def request(
        socket : UNIXSocket,
        command : String,
        arguments : Hash(String, JSON::Any)? = nil
      ) : JSON::Any
        payload = {"execute" => JSON::Any.new(command)}
        payload["arguments"] = JSON::Any.new(arguments) if arguments
        socket.puts(payload.to_json)
        line = socket.gets || raise "QEMU Guest Agent disconnected"
        data = JSON.parse(line).as_h
        raise "QEMU Guest Agent error: #{data["error"]}" if data["error"]?
        data["return"]? || raise "QEMU Guest Agent response has no return"
      end
    end
  
    module Write
      def write(path : String, content : String) : Nil
        UNIXSocket.open(@socket_path) do |socket|
          synchronize(socket)
          handle = request(socket, "guest-file-open", {
            "path" => JSON::Any.new(path),
            "mode" => JSON::Any.new("w"),
          }).as_i64
          begin
            write_content(socket, handle, content)
          ensure
            request(socket, "guest-file-close", {
              "handle" => JSON::Any.new(handle),
            })
          end
        end
      end
      
      private def write_content(
        socket : UNIXSocket, handle : Int64, content : String
      ) : Nil
        data = request(socket, "guest-file-write", {
          "handle" => JSON::Any.new(handle),
          "buf-b64" => JSON::Any.new(Base64.strict_encode(content.to_slice)),
        }).as_h
        count = data["count"]?.try(&.as_i) || 0_i64
        raise "Incomplete QEMU Guest Agent file transfer" unless
          count == content.bytesize.to_i64
      end
    end
  
    @socket_path : String
    include Request
    include Write
    
    def initialize(@socket_path : String)
    end
  end

  class ISOBuildWindow
    SESSION = "=alpine"
    NAME = "iso-build"
    
    def initialize(
      @path : String,
      @tmux_command : String = "tmux",
      @name : String = NAME
    ); end
    
    def start : Nil
      target = existing_target
      command = "exec tail -f -n +1 -- #{shell_quote(@path)}"
      args = target ? ["respawn-window", "-k", "-t", target, command] :
        ["new-window", "-d", "-t", SESSION, "-n", @name, command]
      status = Process.run(@tmux_command, args,
        output: Process::Redirect::Close,
        error: Process::Redirect::Close)
      Log.warn { "Failed to start #{@name} window" } unless status.success?
    rescue error
      Log.warn { "Failed to start #{@name} window: #{error}" }
    end
    
    private def existing_target : String?
      output = IO::Memory.new
      Process.run(@tmux_command, ["list-windows", "-t", SESSION,
        "-F", "\#{window_id}|\#{window_name}"],
        output: output, error: Process::Redirect::Close)
      line = output.to_s.lines.find do |entry|
        entry.chomp.split("|", 2).last? == @name
      end
      line.try { |entry| "#{SESSION}:#{entry.chomp.split("|", 2).first}" }
    end
    
    private def shell_quote(value : String) : String
      "'" + value.gsub("'", "'\\''") + "'"
    end
  end

  class ISOProvisioner
    module ConfigTransfer
      private def transfer_config(config_path : String) : String
        source = File.expand_path(config_path)
        unless File.file?(source)
          raise "YAML file not found: #{source}"
        end
      
        relative = File.join("alpine", "iso", @run.id)
        host_directory = File.join(@shared_path, relative)
        Dir.mkdir_p(host_directory)
        File.copy(source, File.join(host_directory, "config.yml"))
      
        File.join("/mnt/shared", relative, "config.yml")
      end
    end
  
    module Execution
      def validate(
        config_path : String,
        &on_output : Symbol, String ->
      ) : Nil
        guest_config = transfer_config(config_path)
        install_builder_command(&on_output)
        command = "alpine.iso validate #{shell_quote(guest_config)}"
        @guest_agent.execute_streaming(command, 1800.seconds, &on_output)
      end
      
      def build(
        config_path : String,
        &on_output : Symbol, String ->
      ) : Nil
        guest_config = transfer_config(config_path)
        install_builder_command(&on_output)
        @guest_agent.execute_streaming(
          "alpine.iso build #{shell_quote(guest_config)}",
          3600.seconds, &on_output
        )
      end
      
      private def shell_quote(value : String) : String
        "'" + value.gsub("'", "'\\''") + "'"
      end
    end
  
    module InstallBinary
      private def install_builder_command(
        &on_output : Symbol, String ->
      ) : Nil
        @apk_installer.install(
          "alpine-iso", BINARY, "0.1.0", &on_output
        )
      end
    end
  
    module StageOutput
      def build_to_shared(
        config_path : String,
        &on_output : Symbol, String ->
      ) : String
        guest_config = transfer_config(config_path)
        settings = Alpine::MKISOConfig.read(config_path)
        relative = File.join("alpine", "mkiso", @run.id)
        host_dir = File.join(@shared_path, relative)
        Dir.mkdir_p(host_dir)
        host_path = File.join(host_dir, "image.iso")
        guest_path = File.join("/mnt/shared", relative, "image.iso")
        guest_log = File.join("/mnt/shared", relative, "build.log")
        install_builder_command(&on_output)
        command = build_to_shared_command(
          guest_config, guest_path, guest_log, settings
        )
        @guest_agent.execute_streaming(command, 3600.seconds, &on_output)
        host_path
      end
    end
  
    module StagedBuild
      private def build_to_shared_command(
        guest_config : String,
        guest_iso : String,
        guest_log : String,
        settings : MKISOConfig
      ) : String
        [
          "set +e",
          "build_output=$(alpine.iso build #{shell_quote(guest_config)} 2>&1)",
          "build_status=$?",
          "printf '%s\\n' \"$build_output\"",
          "build_log=$(printf '%s\\n' \"$build_output\" | " +
            "sed -n 's/^Build log: //p' | tail -n 1)",
          "if [ -n \"$build_log\" ] && [ -f \"$build_log\" ]; then",
          "  cp \"$build_log\" #{shell_quote(guest_log)} || exit $?",
          "  if [ \"$build_status\" -ne 0 ]; then",
          "    echo '--- guest build log (last 80 lines) ---'",
          "    tail -n 80 \"$build_log\"",
          "  fi",
          "fi",
          "if [ \"$build_status\" -eq 0 ]; then",
          settings.guest_copy_command(guest_iso),
          "  build_status=$?",
          "fi",
          "if [ -f #{shell_quote(guest_log)} ]; then",
          "  echo \"Build log saved: #{guest_log}\"",
          "fi",
          "exit \"$build_status\"",
        ].join("\n")
      end
    end
  
    SOURCE_REPOSITORY = "https://github.com/ch1c0t/alpine.iso.git"
    SOURCE_REVISION = "14031ad7ec5e31da53b85fd42eb09e443ec53761"
    BINARY = Alpine::Binary.new(
      name: "alpine.iso",
      package_name: "alpine-iso",
      repository: SOURCE_REPOSITORY,
      revision: SOURCE_REVISION,
      target: "src/bin/alpine.iso.cr",
      install_path: "/usr/bin/alpine.iso",
      packages: %w(pcre2-static yaml-static)
    )
    @guest_agent : Alpine::Agent::Bootstrap::GuestAgent
    @run : Alpine::Run
    @package_cache : Alpine::PackageCache?
    @shared_path : String
    @apk_installer : APKInstaller
    include ConfigTransfer
    include Execution
    include StageOutput
    include StagedBuild
    include InstallBinary
    def initialize(
      @guest_agent : Alpine::Agent::Bootstrap::GuestAgent,
      @run : Alpine::Run,
      @package_cache : Alpine::PackageCache?,
      @shared_path : String,
      apk_installer : APKInstaller? = nil
    )
      @apk_installer = apk_installer || APKInstaller.new(
        @guest_agent, @run, @shared_path, @package_cache
      )
      Dir.mkdir_p(@shared_path)
    end
  end

  class MKISOBuilder
    module Copy
      private def copy_iso(source, destination)
        raise "Guest did not stage an ISO at #{source}" unless
          File.file?(source) && File.size(source) > 0
        Dir.mkdir_p(File.dirname(destination))
        temporary = "#{destination}.tmp-#{Process.pid}"
        File.copy(source, temporary)
        File.rename(temporary, destination)
        File.delete(source)
      ensure
        File.delete(temporary) if temporary && File.file?(temporary)
      end
    end
  
    module Execution
      def run(
        config_path : String,
        destination : String,
        &on_status : String ->
      ) : Nil
        log_path = File.join(@run.directory, "mkiso-build.log")
        File.write(log_path, "[agent] mkiso started\n")
        Alpine::ISOBuildWindow.new(log_path, "tmux", "mkiso-build").start
        execute_build(config_path, destination, log_path, &on_status)
      end
      
      private def execute_build(
        config : String,
        destination : String,
        log_path : String,
        &on_status : String ->
      ) : Nil
        File.open(log_path, "a") do |log|
          on_status.call("Validating ISO configuration in guest...")
          @provisioner.validate(config) { |s, c| write_output(log, s, c) }
          on_status.call("Building ISO in Alpine guest...")
          stage = @provisioner.build_to_shared(config) do |s, c|
            write_output(log, s, c)
          end
          on_status.call("Copying ISO to host...")
          copy_iso(stage, destination)
          log.puts("[agent] ISO saved to #{destination}")
        end
        on_status.call("ISO saved: #{destination}")
      rescue error
        File.open(log_path, "a") { |log| log.puts("[agent] Failed: #{error}") }
        raise error
      end
    end
  
    module Log
      private def write_output(log, stream, chunk)
        log << "[#{stream}] " << chunk
        log.flush
      end
    end
  
    @run : Run
    @provisioner : ISOProvisioner
    
    include Execution
    include Copy
    include Log
    
    def initialize(@run : Run, @provisioner : ISOProvisioner)
    end
  end

  class MKISOConfig
    module DefaultConfig
      TEXT = <<-YAML
      alpine:
        arch: x86_64
        branch: v3.25
        mirror: https://dl-cdn.alpinelinux.org/alpine
        packages:
          - qemu-guest-agent
          - qemu-guest-agent-openrc
          - font-terminus
          - kbd
        services:
          boot:
            - consolefont
          default:
            - qemu-guest-agent
        modules:
          - virtio_console
      
      iso:
        tag: v3.25.1
        output_dir: ~/Downloads/ISOs
        profile: virt
        hostname: alpine
        aports_repository: https://gitlab.alpinelinux.org/alpine/aports.git
        aports_branch: 3.25-stable
        checksum: true
      
      state_dir: ~/.local/state/alpine.iso/runs
      YAML
    end
  
    module GuestBuild
      def guest_build_path(
        run : Alpine::Run, shared_path : String
      ) : String
        directory = File.join(run.directory, "iso-build")
        Dir.mkdir_p(directory)
        output = File.join(shared_path, "alpine", "iso", "output")
        Dir.mkdir_p(output)
        source = File.join(directory, "default.yml")
        content = Alpine::MKISOConfig::DEFAULT_CONFIG.sub(
          "output_dir: ~/Downloads/ISOs",
          "output_dir: /mnt/shared/alpine/iso/output"
        )
        raise "Default ISO output path is missing" if
          content == Alpine::MKISOConfig::DEFAULT_CONFIG
        File.write(source, content)
        resolved = File.join(directory, "resolved.yml")
        Alpine::MKISOConfig.resolve_filename(source, resolved, run.id)
      end
    end
  
    module GuestCopy
      def guest_copy_command(destination : String) : String
        [
          "output_dir=#{shell_quote(@output_dir)}",
          "case \"$output_dir\" in",
          "  '~') output_dir=\"$HOME\" ;;",
          "  '~/'*) output_dir=\"$HOME/${output_dir#??}\" ;;",
          "  /*) ;;",
          "  *) output_dir=\"$PWD/$output_dir\" ;;",
          "esac",
          "source=\"$output_dir/#{@filename}\"",
          "test -s \"$source\"",
          "cp -f \"$source\" #{shell_quote(destination)}",
        ].join("\n")
      end
      
      private def shell_quote(value : String) : String
        "'" + value.gsub("'", "'\\''") + "'"
      end
    end
  
    module HostPath
      def host_output_path(
        destination : String? = nil,
        shared_path : String? = nil
      ) : String
        if path = destination
          expanded = expand_host_path(path)
          is_directory = path.ends_with?("/") || Dir.exists?(expanded)
          is_directory ||= File.extname(expanded).downcase != ".iso"
          return File.join(expanded, @filename) if is_directory
          return expanded
        end
        directory = expand_host_path(@output_dir)
        directory = map_shared_path(directory, shared_path)
        File.join(directory, @filename)
      end
      
      private def map_shared_path(path, shared_path)
        return path unless shared = shared_path
        return shared if path == "/mnt/shared"
        prefix = "/mnt/shared/"
        return path unless path.starts_with?(prefix)
        File.join(shared, path[prefix.size..])
      end
      
      private def expand_host_path(path : String) : String
        home = ENV.fetch("HOME", Dir.current)
        value = if path == "~"
          home
        elsif path.starts_with?("~/")
          File.join(home, path[2..])
        else
          path
        end
        File.expand_path(value)
      end
    end
  
    module Read
      def read(path : String) : MKISOConfig
        root = YAML.parse(File.read(path)).as_h
        iso = root["iso"]?.try(&.as_h)
        output = iso.try { |v| v["output_dir"]?.try(&.as_s) }
        filename = iso.try { |v| v["filename"]?.try(&.as_s) }
        new(output || DEFAULT_OUTPUT_DIR, filename || DEFAULT_FILENAME)
      end
    end
  
    module ResolveFilename
      def resolve_filename(
        source : String, destination : String,
        run_id : String, now : Time = Time.utc
      ) : String
        document = YAML::Nodes.parse(File.read(source))
        root = document.nodes.first.as(YAML::Nodes::Mapping)
        iso = find_mapping(root, "iso")
        return source if iso && mapping_has_key?(iso, "filename")
        unless iso
          iso = YAML::Nodes::Mapping.new
          root[YAML::Nodes::Scalar.new("iso")] = iso
        end
        iso << YAML::Nodes::Scalar.new("filename")
        iso << YAML::Nodes::Scalar.new(timestamped_filename(run_id, now))
        yaml = YAML.build { |builder| document.to_yaml(builder) }
        File.write(destination, yaml)
        destination
      end
      
      private def find_mapping(
        root : YAML::Nodes::Mapping, name : String
      ) : YAML::Nodes::Mapping?
        root.each do |key, value|
          return value.as(YAML::Nodes::Mapping) if
            key.as(YAML::Nodes::Scalar).value == name
        end
        nil
      end
      
      private def mapping_has_key?(mapping, name : String) : Bool
        mapping.each do |key, _|
          return true if key.as(YAML::Nodes::Scalar).value == name
        end
        false
      end
    end
  
    module TimestampedFilename
      private def timestamped_filename(run_id : String, now : Time) : String
        suffix = run_id.split("-", 2)[1]?
        raise ArgumentError.new("Invalid run ID: #{run_id}") unless suffix
        timestamp = now.to_utc.to_s("%Y%m%dT%H%M%SZ")
        "alpine-#{timestamp}-#{suffix}.iso"
      end
    end
  
    DEFAULT_OUTPUT_DIR = "~/Downloads/ISOs"
    DEFAULT_FILENAME = "alpine-custom.iso"
    DEFAULT_CONFIG = DefaultConfig::TEXT
    @output_dir : String
    @filename : String
    
    getter output_dir : String
    getter filename : String
    
    include HostPath
    include GuestCopy
    extend Read
    extend ResolveFilename
    extend TimestampedFilename
    extend GuestBuild
    
    def initialize(@output_dir : String, @filename : String)
      validate!
    end
    
    private def validate! : Nil
      raise "ISO output directory is empty" if @output_dir.strip.empty?
      valid = @filename.matches?(/\A[A-Za-z0-9][A-Za-z0-9_.-]*\.iso\z/)
      raise "Invalid ISO filename: #{@filename}" unless valid
    end
  end

  class MKISORequest
    getter config_path : String
    getter destination : String
    
    def initialize(@config_path : String, @destination : String)
    end
  end

  class PackageCache
    module APKCommand
      def apk_add_command(
        cache_directory : String,
        packages : Array(String)
      ) : String
        unless cache_directory.starts_with?("#{MOUNT_POINT}/")
          message = "APK cache directory must be inside "
          raise ArgumentError.new(message + MOUNT_POINT)
        end
        if packages.empty?
          raise ArgumentError.new("At least one APK package must be provided")
        end
        packages.each do |package|
          unless package.matches?(/\A[a-z0-9][a-z0-9-]*\z/)
            message = "Invalid APK package name: #{package.inspect}"
            raise ArgumentError.new(message)
          end
        end
        [
          "apk", "--cache-dir", cache_directory,
          "--cache-predownload", "add", packages.join(" "),
        ].join(" ")
      end
    end
  
    module Coordinates
      def iso_coordinates(iso_path : String) : Tuple(String, String)?
        pattern = [
          "\\Aalpine-(?:virt|extended)-",
          "(\\d+\\.\\d+\\.\\d+)-([a-z0-9_]+)\\.iso\\z",
        ].join
        match = File.basename(iso_path).match(Regex.new(pattern))
        return nil unless match
        {match[1], match[2]}
      end
      
      def relative_path(version : String, architecture : String) : String
        match = version.match(/\A(\d+)\.(\d+)(?:\.\d+)?\z/)
        unless match
          raise ArgumentError.new("Invalid Alpine version: #{version.inspect}")
        end
        valid = architecture.matches?(/\A[a-z0-9_]+\z/)
        raise ArgumentError.new("Invalid Alpine architecture") unless valid
        File.join(
          "alpine", "apk-cache", "v#{match[1]}.#{match[2]}", architecture
        )
      end
      
      def for_iso(shared_path : String, iso_path : String) : PackageCache?
        coordinates = iso_coordinates(iso_path)
        return nil unless coordinates
        new(shared_path, coordinates[0], coordinates[1])
      end
    end
  
    module Directory
      def initialize(
        shared_path : String,
        version : String,
        architecture : String
      )
        relative = self.class.relative_path(version, architecture)
        @host_directory = File.join(shared_path, relative)
        @guest_directory = File.join(MOUNT_POINT, relative)
        Dir.mkdir_p(@host_directory)
      end
      
      def apk_add_command(packages : Array(String)) : String
        self.class.apk_add_command(@guest_directory, packages)
      end
    end
  
    MOUNT_POINT = "/mnt/shared"
    
    getter host_directory : String
    getter guest_directory : String
    
    extend Coordinates
    extend APKCommand
    include Directory
  end

  class REPL
    module Commands
      module Binary
        private def register_binary(repl) : Nil
          repl.on_command("binary") do |context, arguments|
            action = arguments.shift?
            unless action == "list" && arguments.empty?
              raise ArgumentError.new("Usage: binary list")
            end
            @agent.binary_definitions.each do |binary|
              context.puts(binary.name)
            end
          end
        end
      end
    
      module Bootstrap
        private def register_bootstrap(repl) : Nil
          repl.on_command("bootstrap") do |context, arguments|
            raise ArgumentError.new("Usage: bootstrap") unless arguments.empty?
            if @install_cmdd
              if @agent.bootstrap_cmdd
                if commands_file = @commands_file
                  @agent.run_cmdd(commands_file)
                end
                context.puts("Guest and cmdd are ready.")
              else
                context.puts("Guest provisioning is already running.")
              end
            elsif @agent.guest_provisioned?
              context.puts("Guest is already provisioned.")
            elsif @agent.bootstrap
              context.puts("Guest provisioning completed.")
            else
              context.puts("Guest provisioning is already running.")
            end
          end
        end
      end
    
      module DefaultISOBuild
        private def default_iso_build_config : String
          Alpine::MKISOConfig.guest_build_path(
            @agent.run, @agent.vm.shared_path
          )
        end
      end
    
      module Font
        private def register_font(repl) : Nil
          repl.on_command("font") do |context, arguments|
            height = arguments.size == 1 ? arguments[0].to_i? : nil
            unless height
              available = GuestConsole::FONT_HEIGHTS.map(&.to_s).join(", ")
              raise ArgumentError.new(
                "Usage: font <height>; available heights: #{available}"
              )
            end
            ready = @agent.guest_provisioned? && @agent.guest_agent_ready?
            unless ready
              raise "Guest is not ready for commands yet. " +
                "Wait for bootstrap or run bootstrap to retry."
            end
            command = "setfont #{GuestConsole.font_path(height)}"
            result = @agent.interaction.execute(command)
            unless result.success?
              output = [result.stdout.strip, result.stderr.strip]
                .reject(&.empty?).join("\n")
              details = output.empty? ? "" : ": #{output}"
              message = "setfont failed with exit code #{result.exit_code}"
              raise "#{message}#{details}"
            end
            context.puts("Set Terminus console font height to #{height}px.")
          end
        end
      end
    
      module ISO
        private def register_iso(repl) : Nil
          repl.on_command("iso") do |context, arguments|
            action = arguments.shift?
            case action
            when "validate"
              validate_iso(context, arguments)
            when "build"
              build_iso(context, arguments)
            else
              usage = "Usage: iso validate CONFIG.yml | "
              usage += "iso build [CONFIG.yml]"
              raise ArgumentError.new(usage)
            end
          end
        end
        
        private def ensure_iso_guest : Nil
          ensure_binary_guest
        end
      end
    
      module ISOBuild
        private def build_iso(context, arguments) : Nil
          unless arguments.size <= 1
            raise ArgumentError.new("Usage: iso build [CONFIG.yml]")
          end
          default = arguments.empty?
          path = default ? default_iso_build_config : iso_config_path(arguments)
          ensure_iso_guest
          @agent.validate_iso(path) do |_stream, chunk|
            context.write(chunk)
          end
          context.puts("ISO configuration is valid in the Alpine guest.")
          @agent.start_iso_build(path)
          context.puts("ISO build started in the Alpine guest.")
          if default
            name = Alpine::MKISOConfig.read(path).filename
            output = File.join(
              @agent.vm.shared_path, "alpine", "iso", "output", name
            )
            context.puts("ISO output will be saved to: #{output}")
          end
          context.puts(
            "Follow its output with: tmux select-window -t alpine:iso-build"
          )
        end
      end
    
      module ISOUpdate
      end
    
      module ISOValidation
        private def validate_iso(context, arguments) : Nil
          path = iso_config_path(arguments)
          ensure_iso_guest
          @agent.validate_iso(path) do |_stream, chunk|
            context.write(chunk)
          end
          context.puts("ISO configuration is valid in the Alpine guest.")
        end
        
        private def iso_config_path(arguments) : String
          unless arguments.size == 1
            raise ArgumentError.new("Usage: iso validate CONFIG.yml")
          end
          path = File.expand_path(arguments.first)
          raise "YAML file not found: #{path}" unless File.file?(path)
          path
        end
      end
    
      module OCR
        private def register_ocr(repl) : Nil
          repl.on_command("ocr") do |context, arguments|
            raise ArgumentError.new("Usage: ocr") unless arguments.empty?
            result = @agent.interaction.latest_ocr
            raise "OCR failed: #{result.error}" if result.error
            if result.text.strip.empty?
              context.puts("(no text recognized)")
            else
              context.write(result.text)
            end
          end
        end
      end
    
      module PackageManagement
        private def register_package_management(repl) : Nil
          repl.on_command("add") do |context, arguments|
            package_command(context, arguments, false)
          end
          repl.on_command("update") do |context, arguments|
            package_command(context, arguments, true)
          end
        end
        
        private def package_command(context, arguments, update : Bool) : Nil
          name = arguments.shift?
          raise ArgumentError.new("Package name required") unless name
          usage = "Usage: #{update ? "update" : "add"} NAME"
          raise ArgumentError.new(usage) unless arguments.empty?
          ensure_binary_guest
          action = update ? "Updating" : "Adding"
          context.puts("#{action} #{name}...")
          callback = ->(stream : Symbol, chunk : String) {
            context.write(chunk)
          }
          if update
            @agent.update_package(name, &callback)
          else
            @agent.add_package(name, &callback)
          end
          context.puts("#{name} is installed in the Alpine guest.")
        end
        
        private def ensure_binary_guest : Nil
          return if @agent.guest_provisioned?
          message = "Guest bootstrap is running; retry when it finishes"
          raise message unless @agent.bootstrap
        end
      end
    
      module RuntimeProbe
        private def register_runtime_probe(repl) : Nil
          repl.on_command("runtime-probe") do |context, arguments|
            action = arguments.shift?
            valid = action == "install" && arguments.empty?
            unless valid
              raise ArgumentError.new("Usage: runtime-probe install")
            end
            ensure_binary_guest
            context.puts("Installing Rust runtime probe APK...")
            @agent.install_runtime_probe do |_stream, chunk|
              context.write(chunk)
            end
            context.puts("Installed: #{@agent.runtime_probe_binary_path}")
            context.puts("Install log: #{@agent.runtime_probe_log_path}")
          end
        end
      end
    
      module UpdateBinary
        private def update_binary_command(
          context, arguments, name : String? = nil
        ) : Nil
          name ||= arguments.shift?
          raise ArgumentError.new("Binary name required") unless name
          unless arguments.size <= 1
            raise ArgumentError.new("Usage: binary update NAME [SOURCE_PATH]")
          end
          ensure_binary_guest
          context.puts("Updating #{name} source on the host...")
          revision = @agent.update_binary(
            name, arguments.first?
          ) { |_stream, chunk| context.write(chunk) }
          context.puts("Built and installed #{name} #{revision} in Alpine guest.")
        end
        
        private def ensure_binary_guest : Nil
          return if @agent.guest_provisioned?
          message = "Guest bootstrap is running; retry when it finishes"
          raise message unless @agent.bootstrap
        end
      end
    
      include OCR
      include Bootstrap
      include Font
      include ISO
      include ISOValidation
      include ISOBuild
      include DefaultISOBuild
      include Binary
      include PackageManagement
      
      def initialize(
        @agent : Agent,
        @install_cmdd : Bool = false,
        @commands_file : String? = nil,
        @mkiso_request : MKISORequest? = nil
      )
        @definition = TmuxREPL.define("alpine") do |repl|
          register_commands(repl)
        end
      end
      
      private def register_commands(repl) : Nil
        register_ocr(repl)
        register_bootstrap(repl)
        register_font(repl)
        register_iso(repl)
        register_binary(repl)
        register_package_management(repl)
      end
    end
  
    module Focus
      def focus? : Bool
        value = ENV.fetch(FOCUS_ENV, "true").strip.downcase
        case value
        when "1", "true", "yes", "on"
          true
        when "0", "false", "no", "off"
          false
        else
          message = "#{FOCUS_ENV} must be a boolean "
          message += "(true/false, yes/no, on/off, or 1/0)"
          raise ArgumentError.new("#{message}; got #{value.inspect}")
        end
      end
      
      def focus_for(mkiso : Bool) : Bool
        return ENV["TMUX"]?.nil? if mkiso
        focus?
      end
    end
  
    module ISOUpdate
    end
  
    module Lifecycle
      module AutomaticBootstrap
        private def bootstrap_in_background : Nil
          spawn do
            begin
              if @install_cmdd
                if @agent.bootstrap_cmdd
                  if commands_file = @commands_file
                    @agent.run_cmdd(commands_file)
                  end
                end
              elsif request = @mkiso_request
                run_mkiso(request)
              else
                @agent.bootstrap
              end
            rescue error
              Log.error do
                message = setup_error_prefix
                message += error.message || error.to_s
                message
              end
            end
          end
        end
        
        private def setup_error_prefix : String
          return "Automatic cmdd setup failed; host REPL remains available: " if
            @install_cmdd
          return "Automatic mkiso failed; host REPL remains available: " if
            @mkiso_request
          "Automatic guest bootstrap failed; host REPL remains available: "
        end
      end
    
      module MKISO
        private def run_mkiso(request : MKISORequest) : Nil
          puts "Preparing Alpine guest..."
          ready = @agent.guest_provisioned? || @agent.bootstrap
          raise "Alpine guest provisioning did not complete" unless ready
          @agent.mkiso(request.config_path, request.destination) do |status|
            puts status
          end
        end
      end
    
      module Session
        private def log_session(focus : Bool) : Nil
          if focus
            Log.info { "Alpine REPL started in session 'alpine'." }
          else
            Log.info do
              "Alpine REPL started in session 'alpine'; switch to it with: " +
                "tmux switch-client -t alpine"
            end
          end
        end
      end
    
      module Shutdown
        def stop : Nil
          return if @stopped
          @stopped = true
          @definition.stop if @started
        end
        
        private def terminate_on_signal : Nil
          begin
            stop
          ensure
            @agent.terminate
            exit
          end
        end
      end
    
      include Session
      include MKISO
      include AutomaticBootstrap
      include Shutdown
      
      def run : Nil
        Signal::INT.trap { terminate_on_signal }
        Signal::TERM.trap { terminate_on_signal }
        begin
          focus = self.class.focus_for(!@mkiso_request.nil?)
          @definition.start(focus: focus)
          @started = true
          log_session(focus)
          bootstrap_in_background
          @definition.serve
        ensure
          stop
        end
      end
    end
  
    FOCUS_ENV = "ALPINE_AGENT_REPL_FOCUS"
    
    @definition : TmuxREPL::Definition
    @started = false
    @stopped = false
    
    extend Focus
    include Commands
    include Lifecycle
  end

  class Run
    module BootSource
      def set_boot_source(iso_path : String?, disk_paths : Array(String)) : Nil
        @mutex.synchronize do
          @metadata.set_boot_source(iso_path, disk_paths)
          @store.write_metadata(@metadata)
        end
      end
    end
  
    module Bootstrap
      module Step
        def bootstrap_step(command : String, &) : Nil
          @mutex.synchronize do
            @store.append_bootstrap_event("step_started", command)
          end
          begin
            yield
            @mutex.synchronize do
              @store.append_bootstrap_event("step_succeeded", command)
            end
          rescue error
            @mutex.synchronize do
              @store.append_bootstrap_event("step_failed", command, error.message)
            end
            raise error
          end
        end
      end
    
      include Step
      
      def bootstrap_started : Nil
        @mutex.synchronize do
          @metadata.bootstrap_started
          @store.write_metadata(@metadata)
          @store.append_bootstrap_event("started")
        end
      end
      
      def bootstrap_succeeded : Nil
        @mutex.synchronize do
          @metadata.bootstrap_succeeded
          @store.write_metadata(@metadata)
          @store.append_bootstrap_event("succeeded")
        end
      end
      
      def bootstrap_failed(message : String) : Nil
        @mutex.synchronize do
          @metadata.bootstrap_failed(message)
          @store.write_metadata(@metadata)
          @store.append_bootstrap_event("failed", nil, message)
        end
      end
    end
  
    module BuildLog
      def record_cmdd_build_output(stream : Symbol, chunk : String) : Nil
        return if chunk.empty?
        @mutex.synchronize { append_complete_lines(stream, chunk) }
      end
      
      def finish_cmdd_build_output : Nil
        @mutex.synchronize do
          output = String.build do |text|
            @cmdd_build_buffers.each do |stream, line|
              next if line.empty?
              text << "[#{stream}] " << line << '\n'
            end
          end
          @store.append_cmdd_build_output(output) unless output.empty?
          @cmdd_build_buffers.clear
        end
      end
      
      private def append_complete_lines(stream : Symbol, chunk : String)
        buffer = (@cmdd_build_buffers[stream]? || "") + chunk
        lines = buffer.split('\n', remove_empty: false)
        remainder = if buffer.ends_with?("\n")
          lines.pop
          ""
        else
          lines.pop? || ""
        end
        @cmdd_build_buffers[stream] = remainder
        output = String.build do |text|
          lines.each do |line|
            text << "[#{stream}] " << line << '\n'
          end
        end
        @store.append_cmdd_build_output(output) unless output.empty?
      end
    end
  
    module Finish
      def finish(status : String = "completed", message : String? = nil) : Nil
        @mutex.synchronize do
          if @metadata.finish(status, message)
            @store.write_metadata(@metadata)
          end
        end
      end
    end
  
    module GuestConsole
      def record_guest_console_ocr(command : String, text : String) : Nil
        @mutex.synchronize do
          @store.append_guest_console_ocr(command, text)
        end
      end
    end
  
    module Initialize
      def initialize(state_directory : String? = nil)
        @store = Store.new(state_directory || self.class.state_directory)
        @metadata = Metadata.new(@store.id)
        @mutex = Mutex.new
        @cmdd_build_buffers = Hash(Symbol, String).new
        @store.write_metadata(@metadata)
      end
    end
  
    module Paths
      def id : String
        @store.id
      end
      
      def directory : String
        @store.directory
      end
      
      def metadata_path : String
        @store.metadata_path
      end
      
      def bootstrap_log_path : String
        @store.bootstrap_log_path
      end
      
      def agent_log_path : String
        @store.agent_log_path
      end
      
      def guest_console_directory : String
        @store.guest_console_directory
      end
      
      def ocr_log_path : String
        @store.ocr_log_path
      end
      
      def cmdd_build_log_path : String
        @store.cmdd_build_log_path
      end
    end
  
    @store : Store
    @metadata : Metadata
    @mutex : Mutex
    @cmdd_build_buffers : Hash(Symbol, String)
    
    def self.state_directory(
      xdg_state_home : String? = ENV["XDG_STATE_HOME"]?,
      home : String = ENV.fetch("HOME", Dir.current)
    ) : String
      Store.state_directory(xdg_state_home, home)
    end
    
    include Initialize
    include Paths
    include BootSource
    include Bootstrap
    include GuestConsole
    include BuildLog
    include Finish
  
    class Metadata
      module BootSource
        def set_boot_source(iso_path : String?, disk_paths : Array(String)) : Nil
          @iso_path = iso_path
          @disk_paths = disk_paths.dup
        end
      end
    
      module Bootstrap
        def bootstrap_started : Nil
          @bootstrap_status = "running"
          @bootstrap_error = nil
        end
        
        def bootstrap_succeeded : Nil
          @bootstrap_status = "succeeded"
          @bootstrap_error = nil
        end
        
        def bootstrap_failed(message : String) : Nil
          @bootstrap_status = "failed"
          @bootstrap_error = message
        end
      end
    
      module Finish
        def finish(status : String, message : String? = nil) : Bool
          return false if @finished_at
          @status = status
          @error = message
          @finished_at = Time.utc
          true
        end
      end
    
      module Initialize
        def initialize(@run_id : String)
          @host_pid = Process.pid
          @started_at = Time.utc
          @finished_at = nil
          @status = "running"
          @bootstrap_status = "pending"
          @bootstrap_error = nil
          @iso_path = nil
          @disk_paths = [] of String
          @error = nil
        end
      end
    
      module Serialization
        def to_json : String
          JSON.build do |json|
            json.object do
              json.field "schema_version", 1
              json.field "run_id", @run_id
              json.field "host_pid", @host_pid
              json.field "started_at", @started_at.to_s
              json.field "finished_at", @finished_at.try(&.to_s)
              json.field "status", @status
              json.field "bootstrap_status", @bootstrap_status
              json.field "bootstrap_error", @bootstrap_error
              json.field "iso_path", @iso_path
              json.field "disk_paths", @disk_paths
              json.field "error", @error
            end
          end
        end
      end
    
      @run_id : String
      @host_pid : Int64
      @started_at : Time
      @finished_at : Time?
      @status : String
      @bootstrap_status : String
      @bootstrap_error : String?
      @iso_path : String?
      @disk_paths : Array(String)
      @error : String?
      
      include Initialize
      include BootSource
      include Bootstrap
      include Finish
      include Serialization
    end
  
    class Store
      module BootstrapEvents
        def append_bootstrap_event(
          event : String,
          command : String? = nil,
          message : String? = nil
        ) : Nil
          line = JSON.build do |json|
            json.object do
              json.field "timestamp", timestamp
              json.field "event", event
              json.field "command", command
              json.field "message", message
            end
          end
          File.open(@bootstrap_log_path, "a") { |file| file.puts(line) }
        end
      end
    
      module CMDDBuildLog
        def append_cmdd_build_output(output : String) : Nil
          File.open(@cmdd_build_log_path, "a") { |file| file << output }
        end
      end
    
      module ConsoleLog
        def append_guest_console_ocr(command : String, text : String) : Nil
          File.open(@ocr_log_path, "a") do |file|
            file.puts("[#{timestamp}] #{command}")
            file.puts(text)
            file.puts
          end
        end
      end
    
      module Directories
        private def create_run_directory(runs : String) : String
          prefix = "#{Time.utc.to_s("%Y%m%dT%H%M%S")}-#{Process.pid}"
          suffix = 0
          loop do
            id = suffix == 0 ? prefix : "#{prefix}-#{suffix}"
            directory = File.join(runs, id)
            unless Dir.exists?(directory)
              Dir.mkdir(directory, 0o700)
              return id
            end
            suffix += 1
          end
        end
        
        private def update_latest(base : String) : Nil
          temporary = File.join(base, ".latest-#{@id}")
          File.symlink(File.join("runs", @id), temporary)
          File.rename(temporary, File.join(base, "latest"))
        end
        
        private def timestamp : String
          Time.utc.to_s("%Y-%m-%dT%H:%M:%SZ")
        end
      end
    
      module Initialize
        def initialize(state_directory : String)
          base = File.expand_path(state_directory)
          runs = File.join(base, "runs")
          [base, runs].each do |path|
            Dir.mkdir_p(path, 0o700)
            File.chmod(path, 0o700)
          end
          @id = create_run_directory(runs)
          @directory = File.join(runs, @id)
          @metadata_path = File.join(@directory, "run.json")
          @bootstrap_log_path = File.join(@directory, "bootstrap.jsonl")
          @agent_log_path = File.join(@directory, "agent.log")
          File.write(@agent_log_path, "")
          File.chmod(@agent_log_path, 0o600)
          @cmdd_build_log_path = File.join(@directory, "cmdd-build.log")
          File.write(@cmdd_build_log_path, "")
          File.chmod(@cmdd_build_log_path, 0o600)
          @guest_console_directory = File.join(@directory, "guest-console")
          Dir.mkdir(@guest_console_directory, 0o700)
          @ocr_log_path = File.join(@guest_console_directory, "ocr.log")
          update_latest(base)
        end
      end
    
      module MetadataFile
        def write_metadata(metadata : Metadata) : Nil
          File.write(@metadata_path, metadata.to_json + "\n")
        end
      end
    
      module StateDirectory
        def state_directory(
          xdg_state_home : String? = ENV["XDG_STATE_HOME"]?,
          home : String = ENV.fetch("HOME", Dir.current)
        ) : String
          state_home = if xdg_state_home && xdg_state_home.starts_with?("/")
            xdg_state_home
          else
            File.join(home, ".local", "state")
          end
          File.join(state_home, "alpine.agent")
        end
      end
    
      getter id : String
      getter directory : String
      getter metadata_path : String
      getter bootstrap_log_path : String
      getter agent_log_path : String
      getter guest_console_directory : String
      getter ocr_log_path : String
      getter cmdd_build_log_path : String
      
      extend StateDirectory
      include Initialize
      include MetadataFile
      include BootstrapEvents
      include ConsoleLog
      include CMDDBuildLog
      include Directories
    end
  end

  class RuntimeProbeInstaller
    BINARY = Alpine::Binary.new(
      name: "alpine-runtime-probe",
      repository: "https://github.com/ch1c0t/rust.alpine-runtime-probe.git",
      revision: "240415d4a10a7996fb5dd70cc894beb8ae86a2a1",
      target: "src/main.rs",
      install_path: "/usr/bin/alpine-runtime-probe"
    )
    
    @apk_installer : APKInstaller
    getter log_path : String
    getter binary_path : String
    
    def initialize(
      guest_agent : Alpine::Agent::Bootstrap::GuestAgent,
      run : Alpine::Run,
      shared_path : String,
      apk_installer : APKInstaller? = nil
    )
      @apk_installer = apk_installer ||
        APKInstaller.new(guest_agent, run, shared_path)
      @log_path = @apk_installer.log_path(BINARY.name)
      @binary_path = BINARY.install_path
    end
    
    def install(&on_output : Symbol, String ->) : Nil
      @apk_installer.install(BINARY.name, BINARY, "0.1.0", &on_output)
    end
  end
end