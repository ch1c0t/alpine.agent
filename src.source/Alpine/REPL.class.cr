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

# Build an ordered sequence of QEMU key-down/key-up events for the
# lowercase ASCII characters used by bootstrap commands. Keeping the whole
# command on the QMP input path avoids interleaving xdotool and QMP input.
def self.console_input_events(command : String) : Array(Tuple(String, Bool))
  events = [] of Tuple(String, Bool)

  command.each_char do |character|
    case character
    when 'a'..'z', '0'..'9'
      keycode = character.to_s
      events << {keycode, true}
      events << {keycode, false}
    when ' '
      events << {"spc", true}
      events << {"spc", false}
    when '-'
      events << {"minus", true}
      events << {"minus", false}
    when '_'
      events << {"shift", true}
      events << {"minus", true}
      events << {"minus", false}
      events << {"shift", false}
    when '/'
      events << {"slash", true}
      events << {"slash", false}
    when '.'
      events << {"dot", true}
      events << {"dot", false}
    when '='
      events << {"equal", true}
      events << {"equal", false}
    else
      raise ArgumentError.new("Unsupported guest-console character: #{character.inspect}")
    end
  end

  events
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
