private def execute_console_step(
  command : String,
  timeout : Time::Span
) : Nil
  @run.bootstrap_step(command) { @console.execute(command, timeout) }
end
