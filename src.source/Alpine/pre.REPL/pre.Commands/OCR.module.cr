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
