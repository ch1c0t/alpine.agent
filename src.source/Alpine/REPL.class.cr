FOCUS_ENV = "ALPINE_AGENT_REPL_FOCUS"

FONT_HEIGHTS = [12, 14, 16, 18, 20, 22, 24, 28, 32] of Int32

def self.font_path(height : Int32) : String
  unless FONT_HEIGHTS.includes?(height)
    available = FONT_HEIGHTS.map(&.to_s).join(", ")
    raise ArgumentError.new("Unsupported font height #{height}px. Available heights: #{available}.")
  end

  "/usr/share/consolefonts/ter-1#{height}n.psf.gz"
end

# Build a guest-shell command without typing path separators. QEMU's guest
# keyboard input can be layout-dependent, so navigate using simple relative
# directory names and pass setfont only the filename.
def self.font_command(height : Int32) : String
  filename = font_path(height).split('/').last
  "cd && cd .. && cd usr && cd share && cd consolefonts && setfont #{filename} && cd && echo FONTSETDONE"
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

    repl.on_command("font") do |context, arguments|
      height = arguments.size == 1 ? arguments[0].to_i? : nil
      unless height
        available = FONT_HEIGHTS.map(&.to_s).join(", ")
        raise ArgumentError.new("Usage: font <height>; available heights: #{available}")
      end

      @agent.interaction.type(Alpine::REPL.font_command(height))
      @agent.vm.send_key("ret")
      @agent.interaction.wait_for_text("FONTSETDONE", 30.seconds, :third_quadrant)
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
