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
