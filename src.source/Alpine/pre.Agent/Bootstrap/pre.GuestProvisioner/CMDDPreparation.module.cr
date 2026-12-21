def prepare_cmdd : Nil
  @run.bootstrap_step("prepare static cmdd") do
    @guest_agent.execute(cmdd_command, 1800.seconds)
  end
end
