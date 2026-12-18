def boot : Nil
  Log.info { "Waiting for Alpine login prompt" }
  @interaction.wait_for_text("login:", 180.seconds, :third_quadrant)
  Log.info { "Alpine login prompt detected; logging in as root to configure the console font" }
  @interaction.type("root")
  @vm.send_key("ret")
  @interaction.wait_for_text("You can setup the system", 30.seconds, :third_quadrant)

  command = "setup-apkrepos -1c && apk add font-terminus kbd && #{Alpine::REPL.font_command(32)}"
  @interaction.type(command)
  @vm.send_key("ret")
  @interaction.wait_for_text("FONTSETDONE", 180.seconds, :third_quadrant)

  Log.info { "Configured Alpine main and community repositories, installed console fonts, and applied the initial 32px Terminus font" }
end
