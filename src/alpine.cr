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
      # only to install and start QEMU Guest Agent; all subsequent commands use the
      # structured guest-exec protocol.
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
            Alpine::REPL.guest_agent_bootstrap_steps.each do |step|
              command, timeout = step
              Log.info { "Running guest console bootstrap step: #{command}" }
              execute_guest_console_command(command, timeout)
            end
            wait_for_guest_agent(30.seconds)
            execute_guest_command("true", 5.seconds)
          end
      
          execute_guest_command("apk add font-terminus kbd", 180.seconds)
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
      
      private def execute_guest_console_command(command : String, timeout : Time::Span) : Nil
        deadline = Time.instant + timeout
        region = XephyrContext::ScreenRegion.from_symbol(:third_quadrant)
        triggered = false
        last_text = ""
      
        loop do
          remaining = deadline - Time.instant
          if remaining <= 0.seconds
            raise "Timed out waiting for the guest shell prompt after #{command.inspect}. Last guest-console OCR: #{last_text}"
          end
      
          # wait_until sets the OCR region before yielding. An empty expected string
          # means "return the next fresh OCR result", allowing the caller to apply
          # its own prompt predicate to every frame in the guest-console region.
          state = if triggered
            @interaction.text_recognition.wait_until("", remaining, region)
          else
            @interaction.text_recognition.wait_until("", remaining, region) do
              @interaction.type(command)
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
          return if Alpine::REPL.guest_console_prompt?(last_text)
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
        iso = File.expand_path(File.join(ENV.fetch("HOME"), "Downloads", "ISOs", "alpine-extended-3.24.2-x86_64.iso"))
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
    
    # Keep console input to lowercase letters, digits, spaces, and hyphens. Each
    # command is sent separately because shell operators and punctuation are
    # especially vulnerable to host/guest keyboard-layout translation.
    def self.guest_agent_bootstrap_steps : Array(Tuple(String, Time::Span))
      [
        {"setup-interfaces -ar", 120.seconds},
        {"setup-apkrepos -1c", 120.seconds},
        {"apk add qemu-guest-agent qemu-guest-agent-openrc", 180.seconds},
        {"rc-update add qemu-guest-agent default", 30.seconds},
        {"rc-service qemu-guest-agent start", 30.seconds},
      ]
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