require "qemu"
require "tmux_repl"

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
      
      # Provision the guest after the host REPL is available. The console is used
      # only to configure networking, mount the persistent package cache, and
      # install/start QEMU Guest Agent; all subsequent commands use guest-exec.
      def bootstrap : Bool
        should_bootstrap = @bootstrap_mutex.synchronize do
          if @bootstrap_running || @guest_provisioned
            false
          else
            @bootstrap_running = true
            true
          end
        end
      
        return false unless should_bootstrap
      
        begin
          unless guest_agent_connected?
            Log.info { "Configuring guest networking and installing QEMU Guest Agent" }
            cache_directory = @package_cache.try(&.guest_directory)
            Alpine::REPL.guest_agent_bootstrap_steps(cache_directory).each do |step|
              command, timeout = step
              Log.info { "Running guest console bootstrap step: #{command}" }
              execute_guest_console_command(command, timeout)
      
              if cache_directory && command.starts_with?("mount -t 9p ")
                # The host creates this directory before QEMU starts. Listing it from
                # the guest is a functional check that the 9p mount exposes the host
                # share. Avoid parsing /proc/mounts through OCR: small path errors
                # such as "/mt/shared" instead of "/mnt/shared" cause false failures.
                execute_guest_console_command("ls -ld #{cache_directory}", 10.seconds)
              end
            end
            wait_for_guest_agent(30.seconds)
            execute_guest_command("true", 5.seconds)
          end
      
          if cache = @package_cache
            execute_guest_command(cache.apk_add_command(["font-terminus", "kbd"]), 180.seconds)
          else
            execute_guest_command("apk add font-terminus kbd", 180.seconds)
          end
          execute_guest_command("setfont #{Alpine::REPL.font_path(32)}")
      
          @bootstrap_mutex.synchronize { @guest_provisioned = true }
          Log.info { "Guest provisioning completed; the 32px Terminus font is active" }
          true
        rescue error
          screen_text = begin
            @interaction.latest_ocr.text.strip
          rescue
            ""
          end
          details = screen_text.empty? ? "" : "\nGuest console: #{screen_text}"
          raise "Guest bootstrap failed: #{error.message}#{details}"
        ensure
          @bootstrap_mutex.synchronize { @bootstrap_running = false }
        end
      end
      
      def guest_agent_ready? : Bool
        guest_agent_connected?
      rescue
        false
      end
      
      def guest_provisioned? : Bool
        @bootstrap_mutex.synchronize { @guest_provisioned }
      end
      
      private def execute_guest_console_command(command : String, timeout : Time::Span) : String
        deadline = Time.instant + timeout
        region = XephyrContext::ScreenRegion.from_symbol(:third_quadrant)
        triggered = false
        last_text = ""
      
        loop do
          remaining = deadline - Time.instant
          if remaining <= 0.seconds
            raise "Timed out waiting for the guest shell prompt after #{command.inspect}. Last guest-console OCR: #{last_text}"
          end
      
          # Wait for a frame that actually contains the guest hostname instead
          # of accepting an arbitrary framebuffer update. Otherwise an unrelated
          # frame (for example, a leftover OpenRC message) can be consumed first;
          # the subsequent wait would then miss the already-rendered shell prompt
          # if the framebuffer becomes static.
          state = if triggered
            @interaction.text_recognition.wait_until("localhost", remaining, region)
          else
            @interaction.text_recognition.wait_until("localhost", remaining, region) do
              type_guest_console_command(command)
              @vm.send_key("ret")
              triggered = true
            end
          end
      
          remaining = deadline - Time.instant
          if remaining <= 0.seconds
            raise "Timed out waiting for the guest shell prompt after #{command.inspect}. Last guest-console OCR: #{last_text}"
          end
      
          result = @interaction.text_recognition.wait_for(state.timestamp, remaining, region)
          if error = result.error
            raise "Guest-console OCR failed after #{command.inspect}: #{error}"
          end
      
          last_text = result.text
          if Alpine::REPL.guest_console_command_error?(last_text)
            raise "Guest console command failed: #{command.inspect}. Last guest-console OCR: #{last_text}"
          end
          return last_text if Alpine::REPL.guest_console_prompt?(last_text)
        end
      end
      
      # Use QEMU keycodes for path separators and punctuation. Sending these keys
      # directly avoids the host/guest keyboard-layout translation that affected
      # shell metacharacters in the earlier console bootstrap.
      private def type_guest_console_command(command : String) : Nil
        buffer = String::Builder.new
      
        command.each_char do |character|
          keycodes = Alpine::REPL.console_keycodes(character)
      
          if keycodes
            segment = buffer.to_s
            # Keep xdotool text injection slow enough for the guest console to
            # consume every character before switching input mechanisms.
            @interaction.type(segment, 40) unless segment.empty?
            buffer = String::Builder.new
            send_guest_console_keycodes(keycodes)
            # QMP schedules key-up events asynchronously. Do not overlap them with
            # the next xdotool segment.
            sleep 60.milliseconds
          else
            buffer << character
          end
        end
      
        segment = buffer.to_s
        @interaction.type(segment, 40) unless segment.empty?
      end
      
      # QMP's send-key command accepts a list of keys pressed at the same time.
      # Modifier chords must be expressed as separate QKeyCodes; "shift-minus" is
      # not a valid QKeyCode and is silently ignored by the older one-key helper.
      private def send_guest_console_keycodes(keycodes : Array(String)) : Nil
        keys = keycodes.map { |keycode| {"type" => "qcode", "data" => keycode} }
        # QMP defaults to holding keys for 100 ms. Use an explicit hold time
        # so the delay before the next text segment is predictable.
        arguments = JSON.parse({"keys" => keys, "hold-time" => 50}.to_json).as_h
        response = @vm.execute_qmp("send-key", arguments)
      
        if error = response.as_h["error"]?
          raise "QEMU rejected guest-console key sequence #{keycodes.inspect}: #{error}"
        end
      end
      
      private def guest_agent_connected? : Bool
        response = @vm.execute_qmp("query-chardev")
        chardevs = response.as_h["return"]?.try(&.as_a) || [] of JSON::Any
        chardevs.any? do |chardev|
          info = chardev.as_h
          label = info["label"]?.try(&.as_s)
          frontend_open = info["frontend-open"]?.try(&.as_bool)
          label == "qga0" && frontend_open == true
        end
      end
      
      private def wait_for_guest_agent(timeout : Time::Span) : Nil
        deadline = Time.instant + timeout
        last_error = nil.as(String?)
        loop do
          begin
            return if guest_agent_connected?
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
      
      private def execute_guest_command(command : String, timeout : Time::Span = 30.seconds) : QEMU::CommandResult
        result = @interaction.execute(command, timeout)
        return result if result.success?
        output = [result.stdout.strip, result.stderr.strip].reject(&.empty?).join("\n")
        details = output.empty? ? "" : ": #{output}"
        raise "Guest command failed with exit code #{result.exit_code}#{details}"
      end
    end
  
    module Initialize
      def initialize
        iso = File.expand_path(File.join(ENV.fetch("HOME"), "Downloads", "ISOs", "alpine-virt-3.25.1-x86_64.iso"))
        iso_path = File.file?(iso) && File.size(iso) > 0 ? iso : nil
        disks = Dir.exists?("./disks") ? Dir.glob("./disks/*").select { |path| File.file?(path) && File.size(path) > 0 }.sort : [] of String
      
        if iso_path
          Log.info { "Booting Alpine ISO from #{iso_path}" }
        elsif disks.empty?
          raise "Alpine ISO not found at #{iso}; no non-empty virtual disks found in ./disks"
        else
          Log.info { "Booting Alpine from disk #{disks.first}" }
        end
      
        @vm = QEMU::VM.new(iso_path: iso_path, name: "Alpine")
        @package_cache = if iso_path
          Alpine::PackageCache.for_iso(@vm.shared_path, iso_path)
        else
          nil
        end
      
        if cache = @package_cache
          Log.info { "Persistent Alpine APK cache: #{cache.host_directory}" }
        else
          Log.info { "Persistent Alpine APK cache is disabled for this boot source" }
        end
      
        @interaction = QEMU::Interaction.new(@vm)
        @bootstrap_mutex = Mutex.new
        @bootstrap_running = false
        @guest_provisioned = false
        @terminated = false
      end
    end
  
    module Terminate
      def terminate : Bool
        return true if @terminated
        Log.info { "Terminating Alpine agent" }
        @terminated = @interaction.terminate
        if @terminated
          Log.info { "Alpine agent terminated" }
        else
          Log.error { "Alpine agent reported a shutdown failure" }
        end
        @terminated
      end
    end
  
    getter vm : QEMU::VM
    getter interaction : QEMU::Interaction
    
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
    FOCUS_ENV = "ALPINE_AGENT_REPL_FOCUS"
    
    FONT_HEIGHTS = [12, 14, 16, 18, 20, 22, 24, 28, 32] of Int32
    
    def self.font_path(height : Int32) : String
      unless FONT_HEIGHTS.includes?(height)
        available = FONT_HEIGHTS.map(&.to_s).join(", ")
        raise ArgumentError.new("Unsupported font height #{height}px. Available heights: #{available}.")
      end
      "/usr/share/consolefonts/ter-1#{height}n.psf.gz"
    end
    
    # Keep console input free of shell operators. Characters whose guest-console
    # key positions are commonly layout-sensitive are sent as QEMU keycodes.
    def self.guest_agent_bootstrap_steps(cache_directory : String? = nil) : Array(Tuple(String, Time::Span))
      steps = [
        {"setup-interfaces -ar", 120.seconds},
        {"setup-apkrepos -1c", 120.seconds},
      ]
    
      if cache_directory
        steps << {"modprobe 9pnet_virtio", 30.seconds}
        steps << {"ls -d /sys/module/9pnet_virtio", 10.seconds}
        steps << {"mkdir -p /mnt/shared", 30.seconds}
        steps << {"mount -t 9p -o trans=virtio shared0 /mnt/shared", 30.seconds}
        steps << {PackageCache.apk_add_command(cache_directory, ["qemu-guest-agent", "qemu-guest-agent-openrc"]), 180.seconds}
      else
        steps << {"apk add qemu-guest-agent qemu-guest-agent-openrc", 180.seconds}
      end
    
      steps << {"rc-update add qemu-guest-agent default", 30.seconds}
      steps << {"rc-service qemu-guest-agent start", 30.seconds}
      steps
    end
    
    # Return QEMU QKeyCodes for characters that are unreliable through
    # host-layout-aware text injection. Modifier keys are represented separately.
    def self.console_keycodes(character : Char) : Array(String)?
      case character
      when '/' then ["slash"]
      when '.' then ["dot"]
      when '_' then ["shift", "minus"]
      when '=' then ["equal"]
      when '0'..'9' then [character.to_s]
      else nil
      end
    end
    
    # Detect command failures in console output before treating a returned prompt
    # as successful completion. This prevents later bootstrap steps from running
    # after a failed module load, mount, or APK operation.
    def self.guest_console_command_error?(text : String) : Bool
      normalized = text.downcase
      [
        "error:",
        "not found",
        "no such file or directory",
        "does not exist",
        "not a mountpoint",
        "not a mount point",
        "permission denied",
        "operation not permitted",
        "failed",
        "unable to",
        "can't ",
        "cannot ",
      ].any? { |message| normalized.includes?(message) }
    end
    
    # Recognize the live Alpine root prompt. OCR may misread the tilde in "~#",
    # and the cursor may appear as an underscore on the same or following line.
    def self.guest_console_prompt?(text : String) : Bool
      line = text.lines.reverse_each
        .map { |candidate| candidate.downcase.gsub(/\s+/, "").gsub(/[_█▏▎▌]+$/, "") }
        .find { |candidate| !candidate.empty? }
    
      !!(line && line.includes?("localhost") && line.ends_with?("#"))
    end
    
    def self.focus? : Bool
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
    
    @definition : TmuxREPL::Definition
    @started = false
    @stopped = false
    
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
            available = FONT_HEIGHTS.map(&.to_s).join(", ")
            raise ArgumentError.new("Usage: font <height>; available heights: #{available}")
          end
          unless @agent.guest_provisioned? && @agent.guest_agent_ready?
            raise "Guest is not ready for commands yet. Wait for bootstrap or run bootstrap to retry."
          end
          result = @agent.interaction.execute("setfont #{Alpine::REPL.font_path(height)}")
          unless result.success?
            output = [result.stdout.strip, result.stderr.strip].reject(&.empty?).join("\n")
            details = output.empty? ? "" : ": #{output}"
            raise "setfont failed with exit code #{result.exit_code}#{details}"
          end
          context.puts("Set Terminus console font height to #{height}px.")
        end
      end
    end
    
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
end