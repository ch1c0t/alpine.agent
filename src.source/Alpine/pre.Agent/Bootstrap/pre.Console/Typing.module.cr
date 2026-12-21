private def type_command(command : String) : Nil
  command.each_char do |character|
    keycodes = Alpine::GuestConsole.keycodes(character)
    send_keycodes(keycodes, command)
  end
end
