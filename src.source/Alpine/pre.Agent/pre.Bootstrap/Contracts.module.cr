abstract class ConsoleSetup
  abstract def run : Nil
  abstract def latest_ocr_text : String
end

abstract class GuestAgent
  abstract def connected? : Bool
  abstract def wait_until_connected(timeout : Time::Span) : Nil
  abstract def execute(
    command : String,
    timeout : Time::Span = 30.seconds
  ) : Nil

  abstract def execute_streaming(
    command : String,
    timeout : Time::Span = 30.seconds,
    &on_output : Symbol, String ->
  ) : Nil
end

abstract class Provisioner
  abstract def run : Nil
end
