def boot : Nil
  Log.info { "Waiting for Alpine login prompt" }
  @interaction.wait_for_text("login:", 180.seconds, :third_quadrant)
  Log.info { "Alpine login prompt detected; logging in as root" }
  @interaction.type("root")
  @vm.send_key("ret")
  @interaction.wait_for_text(
    "You can setup the system", 30.seconds, :third_quadrant
  )
  Log.info do
    "Alpine guest login completed; host REPL can start " +
      "before provisioning"
  end
end
