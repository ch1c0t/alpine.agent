private def perform : Nil
  unless @guest_agent.connected?
    @console_setup.run
    @run.bootstrap_step("wait for QEMU Guest Agent") do
      @guest_agent.wait_until_connected(30.seconds)
    end
    @run.bootstrap_step(
      "verify QEMU Guest Agent command execution"
    ) do
      @guest_agent.execute("true", 5.seconds)
    end
  else
    Log.info do
      "QEMU Guest Agent is already connected; " +
        "skipping console bootstrap"
    end
  end
  @provisioner.run
end
