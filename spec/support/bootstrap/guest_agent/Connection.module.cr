module SpecSupport
  module GuestAgentConnection
    def connected? : Bool
      @events << "qga.connected?"
      @connected
    end

    def wait_until_connected(timeout : Time::Span) : Nil
      @events << "qga.wait"
      @connected = true
    end

    def execute(command : String,
      timeout : Time::Span = 30.seconds) : Nil
      @events << "qga.execute:#{command}"
    end
  end
end
