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
