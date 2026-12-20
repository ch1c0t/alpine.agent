require "qemu"
require "tmux_repl"
require "json"

module Alpine

  class Agent
    module Boot
      def boot : Nil
        Log.info { "Waiting for Alpine login prompt" }
        @interaction.wait_for_text("login:", 180.seconds, :third_quadrant)
        Log.info { "Alpine login prompt detected; logging in as root" }
        @interaction.type("root")
        @vm.send_key("ret")
        @interaction.wait_for_text("You can setup the system", 30.seconds, :third_quadrant)
        Log.info { "Alpine guest login completed; the host REPL can start before guest provisioning" }
      end
    end
  
    class Bootstrap
      module Call
        # Compose the production collaborators from the QEMU runtime.
        def self.build(
          vm : QEMU::VM,
          interaction : QEMU::Interaction,
          run : Alpine::Run,
          package_cache : Alpine::PackageCache?
        ) : Alpine::Agent::Bootstrap
          guest_agent = QMPGuestAgent.new(vm, interaction)
          console = Console.new(vm, interaction, run)
          dependencies : Dependencies = {
            run: run,
            console_setup: ConsoleSetupRunner.new(console, run, package_cache),
            guest_agent: guest_agent,
            provisioner: GuestProvisioner.new(guest_agent, run, package_cache),
          }
          Alpine::Agent::Bootstrap.new(dependencies)
        end

        # Run one bootstrap attempt. Failed attempts may be retried; concurrent or
        # already-successful attempts are ignored.
        def call : Bool
          return false unless start?

          begin
            @dependencies[:run].bootstrap_started
            perform
            succeed
          rescue error
            handle_failure(error)
          end
        end

        # Execute one bootstrap attempt using the collaborators supplied at construction.
        private def perform : Nil
          dependencies = @dependencies
          run = dependencies[:run]
          guest_agent = dependencies[:guest_agent]

          if guest_agent.connected?
            Log.info { "QEMU Guest Agent is already connected; skipping console bootstrap" }
          else
            dependencies[:console_setup].run

            run.bootstrap_step("wait for QEMU Guest Agent") do
              guest_agent.wait_until_connected(30.seconds)
            end
            run.bootstrap_step("verify QEMU Guest Agent command execution") do
              guest_agent.execute("true", 5.seconds)
            end
          end

          dependencies[:provisioner].run
        end

        # Claim the lifecycle so concurrent calls cannot start a second attempt.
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

        # Persist success before exposing the terminal state.
        private def succeed : Bool
          @dependencies[:run].bootstrap_succeeded
          @mutex.synchronize { @state = State::Succeeded }
          Log.info { "Guest provisioning completed; the 32px Terminus font is active" }
          true
        end

        # Preserve the original failure while recording the most useful console context.
        private def handle_failure(error : Exception)
          @mutex.synchronize { @state = State::Failed }
          message = failure_message(error)
          @dependencies[:run].bootstrap_failed(message)
          raise Exception.new(message)
        end

        private def failure_message(error : Exception) : String
          "Guest bootstrap failed: #{error.message}#{guest_console_details}"
        end

        private def guest_console_details : String
          screen_text = begin
            @dependencies[:console_setup].latest_ocr_text.strip
          rescue
            ""
          end
          screen_text.empty? ? "" : "\nGuest console: #{screen_text}"
        end
      end
      
      module Initialize
        def initialize(@dependencies : Dependencies)
          @mutex = Mutex.new
          @state = State::Pending
        end
      end
      
      enum State
        Pending
        Running
        Succeeded
        Failed
      end
      
      # The collaborators expose the three parts of bootstrap without coupling the
      # coordinator to QMP, OCR, or APK command details.
      abstract class ConsoleSetup
        abstract def run : Nil
        abstract def latest_ocr_text : String
      end
      
      abstract class GuestAgent
        abstract def connected? : Bool
        abstract def wait_until_connected(timeout : Time::Span) : Nil
        abstract def execute(command : String, timeout : Time::Span = 30.seconds) : Nil
      end
      
      abstract class Provisioner
        abstract def run : Nil
      end
      
      alias Dependencies = NamedTuple(
        run: Alpine::Run,
        console_setup: ConsoleSetup,
        guest_agent: GuestAgent,
        provisioner: Provisioner
      )
      
      @dependencies : Dependencies
      @mutex : Mutex
      @state : State
      
      include Call
      include Initialize
      
      def state : State
        @mutex.synchronize { @state }
      end
      
      def provisioned? : Bool
        state == State::Succeeded
      end
      
      def guest_agent_ready? : Bool
        @dependencies[:guest_agent].connected?
      rescue
        false
      end
    end
      class Console
        @vm : QEMU::VM
        @interaction : QEMU::Interaction
        @run : Alpine::Run
        
        def initialize(@vm : QEMU::VM, @interaction : QEMU::Interaction, @run : Alpine::Run)
        end
        
        def execute(command : String, timeout : Time::Span) : String
          deadline = Time.instant + timeout
          region = XephyrContext::ScreenRegion.from_symbol(:third_quadrant)
          # wait_until counts the trigger duration. Reserve typing time separately so
          # one QMP round-trip per character does not consume the command's wait budget.
          remaining = deadline - Time.instant + Alpine::GuestConsole.input_timeout(command)
          if remaining <= 0.seconds
            raise "Timed out waiting for the guest shell prompt after #{command.inspect}"
          end
        
          # Keep the exact OCR frame whose text satisfied the root-prompt predicate.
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
            remaining,
            region,
            matcher
          ) do
            type_command(command)
            @vm.send_key("ret")
          end
        
          unless matched_text
            raise "Guest-console wait returned without retaining the matched prompt after #{command.inspect}"
          end
          text = matched_text.not_nil!
          @run.record_guest_console_ocr(command, text)
        
          command_output = Alpine::GuestConsole.command_output(text)
          if Alpine::GuestConsole.command_error?(command_output)
            raise "Guest console command failed: #{command.inspect}. Command output: #{command_output}. Last guest-console OCR: #{text}"
          end
          text
        end
        
        def latest_ocr_text : String
          @interaction.latest_ocr.text.strip
        end
        
        # Send one character at a time so the guest keyboard driver sees distinct key-down and key-up transitions.
        private def type_command(command : String) : Nil
          command.each_char do |character|
            keycodes = Alpine::GuestConsole.keycodes(character)
            send_keycodes(keycodes, command)
          end
        end
        
        # QMP send-key releases a key asynchronously; wait beyond its hold interval before sending the next character.
        private def send_keycodes(keycodes : Array(String), command : String) : Nil
          keys = keycodes.map { |keycode| {"type" => "qcode", "data" => keycode} }
          arguments = JSON.parse({"keys" => keys, "hold-time" => 50}.to_json).as_h
          response = @vm.execute_qmp("send-key", arguments)
        
          if error = response.as_h["error"]?
            raise "QEMU rejected guest-console input for #{command.inspect} (#{keycodes.inspect}): #{error}"
          end
          sleep 75.milliseconds
        end
      end
    
      class ConsoleSetupRunner < ConsoleSetup
        @console : Alpine::Agent::Bootstrap::Console
        @run : Alpine::Run
        @package_cache : Alpine::PackageCache?
        
        def initialize(@console : Alpine::Agent::Bootstrap::Console, @run : Alpine::Run, @package_cache : Alpine::PackageCache?)
        end
        
        def run : Nil
          Log.info { "Bootstrap stage 1/2: configure networking and start QEMU Guest Agent through the console" }
          cache_directory = @package_cache.try(&.guest_directory)
          Plan.console_steps(cache_directory).each do |step|
            Log.info { "Running guest-console bootstrap step: #{step.command}" }
            execute_console_step(step.command, step.timeout)
            verify_guest_package_cache(cache_directory) if step.verify_shared_cache && cache_directory
          end
        end
        
        def latest_ocr_text : String
          @console.latest_ocr_text
        end
        
        private def verify_guest_package_cache(cache_directory : String) : Nil
          command = "ls -ld #{cache_directory}"
          Log.info { "Verifying that the guest can access the shared APK cache: #{cache_directory}" }
          execute_console_step(command, 30.seconds)
        end
        
        private def execute_console_step(command : String, timeout : Time::Span) : Nil
          @run.bootstrap_step(command) { @console.execute(command, timeout) }
        end
      end
    
      class GuestProvisioner < Provisioner
        @guest_agent : Alpine::Agent::Bootstrap::GuestAgent
        @run : Alpine::Run
        @package_cache : Alpine::PackageCache?
        
        def initialize(
          @guest_agent : Alpine::Agent::Bootstrap::GuestAgent,
          @run : Alpine::Run,
          @package_cache : Alpine::PackageCache?
        )
        end
        
        # Stage 2: after the handoff, use QGA rather than simulated keyboard input.
        def run : Nil
          Log.info { "Bootstrap stage 2/2: install guest console tools and configure the font through QEMU Guest Agent" }
        
          package_command = if cache = @package_cache
            cache.apk_add_command(["font-terminus", "kbd"])
          else
            "apk add font-terminus kbd"
          end
          execute_guest_step(package_command, 180.seconds)
        
          font_command = "setfont #{Alpine::GuestConsole.font_path(32)}"
          execute_guest_step(font_command)
        end
        
        private def execute_guest_step(command : String, timeout : Time::Span = 30.seconds) : Nil
          @run.bootstrap_step(command) { @guest_agent.execute(command, timeout) }
        end
      end
    
      class Plan
        # Ordered commands that must run through the login console before QEMU Guest Agent exists.
        # After this plan completes, all remaining guest commands use the QGA API.
        record Step,
          command : String,
          timeout : Time::Span,
          verify_shared_cache : Bool
        
        def self.console_steps(cache_directory : String? = nil) : Array(Step)
          steps = [
            Step.new("setup-interfaces -ar", 120.seconds, false),
            Step.new("setup-apkrepos -1c", 120.seconds, false),
          ]
        
          if cache_directory
            steps << Step.new("modprobe 9pnet_virtio", 30.seconds, false)
            steps << Step.new("ls -d /sys/module/9pnet_virtio", 10.seconds, false)
            steps << Step.new("mkdir -p /mnt/shared", 30.seconds, false)
            steps << Step.new("mount -t 9p -o trans=virtio shared0 /mnt/shared", 30.seconds, true)
            steps << Step.new(Alpine::PackageCache.apk_add_command(cache_directory, ["qemu-guest-agent", "qemu-guest-agent-openrc"]), 180.seconds, false)
          else
            steps << Step.new("apk add qemu-guest-agent qemu-guest-agent-openrc", 180.seconds, false)
          end
        
          steps << Step.new("rc-update add qemu-guest-agent default", 30.seconds, false)
          steps << Step.new("rc-service qemu-guest-agent start", 30.seconds, false)
          steps
        end
      end
    
      class QMPGuestAgent < GuestAgent
        @vm : QEMU::VM
        @interaction : QEMU::Interaction
        
        def initialize(@vm : QEMU::VM, @interaction : QEMU::Interaction)
        end
        
        def connected? : Bool
          response = @vm.execute_qmp("query-chardev")
          chardevs = response.as_h["return"]?.try(&.as_a) || [] of JSON::Any
          chardevs.any? do |chardev|
            info = chardev.as_h
            label = info["label"]?.try(&.as_s)
            frontend_open = info["frontend-open"]?.try(&.as_bool)
            label == "qga0" && frontend_open == true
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
              raise "Timed out waiting for the QEMU Guest Agent to connect#{detail}"
            end
            sleep 250.milliseconds
          end
        end
        
        def execute(command : String, timeout : Time::Span = 30.seconds) : Nil
          result = @interaction.execute(command, timeout)
          return if result.success?
        
          output = [result.stdout.strip, result.stderr.strip].reject(&.empty?).join("\n")
          details = output.empty? ? "" : ": #{output}"
          raise "Guest command failed with exit code #{result.exit_code}#{details}"
        end
      end
    end
  
    module Initialize
      def initialize
        @run = Alpine::Run.new
      
        begin
          Logger.attach_file(@run.agent_log_path)
          iso_path = Alpine::Agent.iso_path
          disks = Dir.exists?("./disks") ? Dir.glob("./disks/*").select { |path| File.file?(path) && File.size(path) > 0 }.sort : [] of String
      
          if iso_path
            Log.info { "Booting Alpine ISO from #{iso_path}" }
          elsif disks.empty?
            raise "Alpine ISO not found at #{Alpine::Agent.default_iso_path}; no non-empty virtual disks found in ./disks. Set #{Alpine::Agent::ISO_ENV} to select another ISO."
          else
            Log.info { "Booting Alpine from disk #{disks.first}" }
          end
        rescue error
          @run.finish("failed", error.message)
          raise error
        end
      
        @run.set_boot_source(iso_path, iso_path ? [] of String : disks)
        vm, package_cache, interaction = initialize_guest_resources(iso_path)
        @vm = vm
        @package_cache = package_cache
        @interaction = interaction
      
        if cache = @package_cache
          Log.info { "Persistent Alpine APK cache: #{cache.host_directory}" }
        else
          Log.info { "Persistent Alpine APK cache is disabled for this boot source" }
        end
      
        @bootstrapper = Bootstrap::Call.build(@vm, @interaction, @run, @package_cache)
        @terminated = false
      end
      
      private def initialize_guest_resources(iso_path : String?) : Tuple(QEMU::VM, Alpine::PackageCache?, QEMU::Interaction)
        vm = QEMU::VM.new(iso_path: iso_path, name: "Alpine")
        package_cache = if iso_path
          Alpine::PackageCache.for_iso(vm.shared_path, iso_path)
        else
          nil
        end
        interaction = QEMU::Interaction.new(vm)
        {vm, package_cache, interaction}
      rescue error
        @run.finish("failed", error.message)
        raise error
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
    
    def self.default_iso_path(home : String = ENV.fetch("HOME")) : String
      File.expand_path(File.join(home, "Downloads", "ISOs", DEFAULT_ISO_FILENAME))
    end
    
    # Select an explicit ISO when configured. An invalid explicit path is an error
    # rather than a reason to silently boot a disk image instead.
    def self.iso_path(override : String? = ENV[ISO_ENV]?, home : String = ENV.fetch("HOME")) : String?
      if configured_path = override
        configured_path = configured_path.strip
        raise ArgumentError.new("#{ISO_ENV} is set but empty") if configured_path.empty?
    
        path = File.expand_path(configured_path)
        unless File.file?(path) && File.size(path) > 0
          raise ArgumentError.new("#{ISO_ENV} must point to an existing, non-empty ISO file: #{path}")
        end
    
        path
      else
        path = default_iso_path(home)
        File.file?(path) && File.size(path) > 0 ? path : nil
      end
    end
    
    @vm : QEMU::VM
    @interaction : QEMU::Interaction
    @package_cache : Alpine::PackageCache?
    @bootstrapper : Bootstrap
    
    getter vm : QEMU::VM
    getter interaction : QEMU::Interaction
    getter run : Alpine::Run
    
    # Keep the public Agent API small; Bootstrap owns provisioning state and behavior.
    def bootstrap : Bool
      @bootstrapper.call
    end
    
    def guest_provisioned? : Bool
      @bootstrapper.provisioned?
    end
    
    def guest_agent_ready? : Bool
      @bootstrapper.guest_agent_ready?
    end
    
    include Initialize
    include Boot
    include Terminate
  end

  module CLI
    def self.run(arguments : Array(String) = ARGV.dup) : Nil
      args = arguments.dup
      command = args.shift?
    
      case command
      when "boot"
        Act::Boot.new(args).run
      else
        STDERR.puts "Usage: alpine.agent boot | --help | --version"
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
    end
  end

  class GuestConsole
    # Pure guest-console helpers shared by bootstrap and the host REPL.
    #
    # The agent uses these while QEMU Guest Agent is not yet available. Keeping
    # key mapping and OCR interpretation here prevents the REPL from owning boot logic.
    FONT_HEIGHTS = [12, 14, 16, 18, 20, 22, 24, 28, 32] of Int32
    
    def self.font_path(height : Int32) : String
      unless FONT_HEIGHTS.includes?(height)
        available = FONT_HEIGHTS.map(&.to_s).join(", ")
        raise ArgumentError.new("Unsupported font height #{height}px. Available heights: #{available}.")
      end
      "/usr/share/consolefonts/ter-1#{height}n.psf.gz"
    end
    
    # Map supported characters to QEMU keycodes for the guest's US console layout.
    def self.keycodes(character : Char) : Array(String)
      case character
      when 'a'..'z', '0'..'9' then [character.to_s]
      when ' ' then ["spc"]
      when '-' then ["minus"]
      when '_' then ["shift", "minus"]
      when '/' then ["slash"]
      when '.' then ["dot"]
      when '=' then ["equal"]
      else raise ArgumentError.new("Unsupported guest-console character: #{character.inspect}")
      end
    end
    
    # Reserve a conservative input budget for one QMP round-trip per character.
    def self.input_timeout(command : String) : Time::Span
      command.size.seconds
    end
    
    def self.command_error?(text : String) : Bool
      normalized = text.downcase
      [
        "error:", "not found", "no such file or directory", "does not exist",
        "not a mountpoint", "not a mount point", "permission denied",
        "operation not permitted", "failed", "unable to", "can't ", "cannot ",
      ].any? { |message| normalized.includes?(message) }
    end
    
    # Ignore the blinking cursor which OCR may append to the prompt.
    private def self.normalized_line(line : String) : String
      line.downcase.gsub(/\s+/, "").gsub(/[_█▏▎▌]+$/, "")
    end
    
    def self.prompt?(text : String) : Bool
      line = text.lines.reverse_each
        .map { |candidate| normalized_line(candidate) }
        .find { |candidate| !candidate.empty? }
      !!(line && line.includes?("localhost") && line.ends_with?("#"))
    end
    
    # Extract only the output belonging to the latest echoed command.
    def self.command_output(text : String) : String
      lines = text.lines
      prompt_index = lines.rindex do |candidate|
        normalized = normalized_line(candidate)
        normalized.includes?("localhost") && normalized.ends_with?("#")
      end
      return "" unless prompt_index
    
      command_index = lines[0...prompt_index].rindex do |candidate|
        normalized = normalized_line(candidate)
        normalized.includes?("localhost") && normalized.includes?("#") && !normalized.ends_with?("#")
      end
      return "" unless command_index
    
      lines[(command_index + 1)...prompt_index].join("\n").strip
    end
    
    def self.command_complete?(text : String) : Bool
      prompt?(text)
    end
  end

  class PackageCache
      MOUNT_POINT = "/mnt/shared"
    
      getter host_directory : String
      getter guest_directory : String
    
      def self.iso_coordinates(iso_path : String) : Tuple(String, String)?
        match = File.basename(iso_path).match(/\Aalpine-(?:virt|extended)-(\d+\.\d+\.\d+)-([a-z0-9_]+)\.iso\z/)
        return nil unless match
    
        {match[1], match[2]}
      end
    
      def self.relative_path(version : String, architecture : String) : String
        match = version.match(/\A(\d+)\.(\d+)(?:\.\d+)?\z/)
        raise ArgumentError.new("Invalid Alpine version: #{version.inspect}") unless match
        raise ArgumentError.new("Invalid Alpine architecture: #{architecture.inspect}") unless architecture.matches?(/\A[a-z0-9_]+\z/)
    
        architecture_directory = architecture
        File.join("alpine", "apk-cache", "v#{match[1]}.#{match[2]}", architecture_directory)
      end
    
      def self.for_iso(shared_path : String, iso_path : String) : PackageCache?
        coordinates = iso_coordinates(iso_path)
        return nil unless coordinates
    
        new(shared_path, coordinates[0], coordinates[1])
      end
    
      def self.apk_add_command(cache_directory : String, packages : Array(String)) : String
        unless cache_directory.starts_with?("#{MOUNT_POINT}/")
          raise ArgumentError.new("APK cache directory must be inside #{MOUNT_POINT}")
        end
    
        raise ArgumentError.new("At least one APK package must be provided") if packages.empty?
        packages.each do |package|
          unless package.matches?(/\A[a-z0-9][a-z0-9-]*\z/)
            raise ArgumentError.new("Invalid APK package name: #{package.inspect}")
          end
        end
    
        "apk --cache-dir #{cache_directory} --cache-predownload add #{packages.join(" ")}"
      end
    
      def initialize(shared_path : String, version : String, architecture : String)
        relative_path = self.class.relative_path(version, architecture)
        @host_directory = File.join(shared_path, relative_path)
        @guest_directory = File.join(MOUNT_POINT, relative_path)
        Dir.mkdir_p(@host_directory)
      end
    
      def apk_add_command(packages : Array(String)) : String
        self.class.apk_add_command(@guest_directory, packages)
      end
  end

  class REPL
    module Commands
      def initialize(@agent : Agent)
        @definition = TmuxREPL.define("alpine") do |repl|
          repl.on_command("ocr") do |context, arguments|
            raise ArgumentError.new("Usage: ocr") unless arguments.empty?
            result = @agent.interaction.latest_ocr
            if error = result.error
              raise "OCR failed for frame #{result.timestamp}: #{error}"
            end
            if result.text.strip.empty?
              context.puts("(no text recognized)")
            else
              context.write(result.text)
            end
          end
      
          repl.on_command("bootstrap") do |context, arguments|
            raise ArgumentError.new("Usage: bootstrap") unless arguments.empty?
            if @agent.guest_provisioned?
              context.puts("Guest is already provisioned.")
            elsif @agent.bootstrap
              context.puts("Guest provisioning completed.")
            else
              context.puts("Guest provisioning is already running.")
            end
          end
      
          repl.on_command("font") do |context, arguments|
            height = arguments.size == 1 ? arguments[0].to_i? : nil
            unless height
              available = Alpine::GuestConsole::FONT_HEIGHTS.map(&.to_s).join(", ")
              raise ArgumentError.new("Usage: font <height>; available heights: #{available}")
            end
            unless @agent.guest_provisioned? && @agent.guest_agent_ready?
              raise "Guest is not ready for commands yet. Wait for bootstrap or run bootstrap to retry."
            end
            result = @agent.interaction.execute("setfont #{Alpine::GuestConsole.font_path(height)}")
            unless result.success?
              output = [result.stdout.strip, result.stderr.strip].reject(&.empty?).join("\n")
              details = output.empty? ? "" : ": #{output}"
              raise "setfont failed with exit code #{result.exit_code}#{details}"
            end
            context.puts("Set Terminus console font height to #{height}px.")
          end
        end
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
          raise ArgumentError.new("#{FOCUS_ENV} must be a boolean (true/false, yes/no, on/off, or 1/0); got #{value.inspect}")
        end
      end
    end
  
    module Lifecycle
      def run : Nil
        Signal::INT.trap { terminate_on_signal }
        Signal::TERM.trap { terminate_on_signal }
        begin
          focus = self.class.focus?
          @definition.start(focus: focus)
          @started = true
      
          if focus
            Log.info { "Alpine REPL started in session 'alpine'." }
          else
            Log.info { "Alpine REPL started in session 'alpine'; switch to it with: tmux switch-client -t alpine" }
          end
      
          # Provision asynchronously so DNS, mirror, and package failures never
          # prevent the user from entering or using the host REPL.
          spawn do
            begin
              @agent.bootstrap
            rescue error
              Log.error { "Automatic guest bootstrap failed; the host REPL remains available. Run bootstrap to retry: #{error.message}" }
            end
          end
      
          @definition.serve
        ensure
          stop
        end
      end
      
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
      def bootstrap_started : Nil
        @mutex.synchronize do
          @metadata.bootstrap_started
          @store.write_metadata(@metadata)
          @store.append_bootstrap_event("started")
        end
      end
      
      # Own the complete lifecycle of one bootstrap command, including failure events.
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
    end
  
    # Metadata holds the run state; Store owns its files and diagnostic logs.
    @store : Store
    @metadata : Metadata
    @mutex : Mutex
    
    def self.state_directory(xdg_state_home : String? = ENV["XDG_STATE_HOME"]?, home : String = ENV.fetch("HOME", Dir.current)) : String
      Store.state_directory(xdg_state_home, home)
    end
    
    include Initialize
    include Paths
    include BootSource
    include Bootstrap
    include GuestConsole
    include Finish
  
    class Metadata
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
      
      def set_boot_source(iso_path : String?, disk_paths : Array(String)) : Nil
        @iso_path = iso_path
        @disk_paths = disk_paths.dup
      end
      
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
      
      def finish(status : String, message : String? = nil) : Bool
        return false if @finished_at
      
        @status = status
        @error = message
        @finished_at = Time.utc
        true
      end
      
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
  
    class Store
      getter id : String
      getter directory : String
      getter metadata_path : String
      getter bootstrap_log_path : String
      getter agent_log_path : String
      getter guest_console_directory : String
      getter ocr_log_path : String
      
      def self.state_directory(xdg_state_home : String? = ENV["XDG_STATE_HOME"]?, home : String = ENV.fetch("HOME", Dir.current)) : String
        state_home = if xdg_state_home && xdg_state_home.starts_with?("/")
          xdg_state_home
        else
          File.join(home, ".local", "state")
        end
      
        File.join(state_home, "alpine.agent")
      end
      
      def initialize(state_directory : String)
        state_directory = File.expand_path(state_directory)
        runs_directory = File.join(state_directory, "runs")
      
        Dir.mkdir_p(state_directory, 0o700)
        File.chmod(state_directory, 0o700)
        Dir.mkdir_p(runs_directory, 0o700)
        File.chmod(runs_directory, 0o700)
      
        @id = create_run_directory(runs_directory)
        @directory = File.join(runs_directory, @id)
        @metadata_path = File.join(@directory, "run.json")
        @bootstrap_log_path = File.join(@directory, "bootstrap.jsonl")
        @agent_log_path = File.join(@directory, "agent.log")
        File.write(@agent_log_path, "")
        File.chmod(@agent_log_path, 0o600)
        @guest_console_directory = File.join(@directory, "guest-console")
        Dir.mkdir(@guest_console_directory, 0o700)
        @ocr_log_path = File.join(@guest_console_directory, "ocr.log")
      
        update_latest(state_directory)
      end
      
      def write_metadata(metadata : Metadata) : Nil
        File.write(@metadata_path, metadata.to_json + "\n")
      end
      
      def append_bootstrap_event(event : String, command : String? = nil, message : String? = nil) : Nil
        line = JSON.build do |json|
          json.object do
            json.field "timestamp", timestamp
            json.field "event", event
            json.field "command", command
            json.field "message", message
          end
        end
      
        File.open(@bootstrap_log_path, "a") do |file|
          file.puts(line)
        end
      end
      
      def append_guest_console_ocr(command : String, text : String) : Nil
        File.open(@ocr_log_path, "a") do |file|
          file.puts("[#{timestamp}] #{command}")
          file.puts(text)
          file.puts
        end
      end
      
      private def create_run_directory(runs_directory : String) : String
        timestamp = Time.utc.to_s("%Y%m%dT%H%M%S")
        prefix = "#{timestamp}-#{Process.pid}"
        suffix = 0
      
        loop do
          id = suffix == 0 ? prefix : "#{prefix}-#{suffix}"
          directory = File.join(runs_directory, id)
          unless Dir.exists?(directory)
            Dir.mkdir(directory, 0o700)
            return id
          end
          suffix += 1
        end
      end
      
      private def update_latest(state_directory : String) : Nil
        temporary_path = File.join(state_directory, ".latest-#{@id}")
        File.symlink(File.join("runs", @id), temporary_path)
        File.rename(temporary_path, File.join(state_directory, "latest"))
      end
      
      private def timestamp : String
        Time.utc.to_s("%Y-%m-%dT%H:%M:%SZ")
      end
    end
  end
end