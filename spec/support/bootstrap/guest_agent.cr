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
  end
end
