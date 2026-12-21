module SpecSupport
  class GuestAgent < Alpine::Agent::Bootstrap::GuestAgent
    @events : Array(String)
    @connected : Bool

    def initialize(@events : Array(String), @connected = false)
    end

    def connected? : Bool
      @events << "qga.connected?"
      @connected
    end

    def wait_until_connected(timeout : Time::Span) : Nil
      @events << "qga.wait"
      @connected = true
    end

    def execute(command : String, timeout : Time::Span = 30.seconds) : Nil
      @events << "qga.execute:#{command}"
    end

    def copy_file(source_path : String, guest_path : String) : Int64
      @events << "qga.copy_file:#{source_path}:#{guest_path}"
      File.size(source_path)
    end
  end
end
