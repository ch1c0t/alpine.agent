FOCUS_ENV = "ALPINE_AGENT_REPL_FOCUS"

FONT_HEIGHTS = [12, 14, 16, 18, 20, 22, 24, 28, 32] of Int32

def self.font_path(height : Int32) : String
  unless FONT_HEIGHTS.includes?(height)
    available = FONT_HEIGHTS.map(&.to_s).join(", ")
    raise ArgumentError.new("Unsupported font height #{height}px. Available heights: #{available}.")
  end
  "/usr/share/consolefonts/ter-1#{height}n.psf.gz"
end

# This is the only command typed into the guest console. It establishes
# networking and installs the agent that enables reliable structured commands.
# The final marker is emitted even when an earlier step fails.
def self.guest_agent_bootstrap_command : String
  "setup-interfaces -ar && setup-apkrepos -1c && apk add qemu-guest-agent qemu-guest-agent-openrc && rc-update add qemu-guest-agent default && rc-service qemu-guest-agent start; echo QEMU_BOOTSTRAP_COMMAND_FINISHED"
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
    # prevent the user from entering the host REPL.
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
