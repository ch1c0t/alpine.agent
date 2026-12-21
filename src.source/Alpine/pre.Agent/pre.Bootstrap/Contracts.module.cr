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
  abstract def copy_file(
    source_path : String,
    guest_path : String
  ) : Int64
end

abstract class Provisioner
  abstract def run : Nil
end
