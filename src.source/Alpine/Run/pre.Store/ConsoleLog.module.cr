def append_guest_console_ocr(command : String, text : String) : Nil
  File.open(@ocr_log_path, "a") do |file|
    file.puts("[#{timestamp}] #{command}")
    file.puts(text)
    file.puts
  end
end
