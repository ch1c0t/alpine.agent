def record_guest_console_ocr(command : String, text : String) : Nil
  @mutex.synchronize do
    @store.append_guest_console_ocr(command, text)
  end
end
