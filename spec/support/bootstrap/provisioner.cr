module SpecSupport
  class Provisioner < Alpine::Agent::Bootstrap::Provisioner
    getter calls = 0
    @events : Array(String)
    @failures_remaining : Int32

    def initialize(@events : Array(String), @failures_remaining = 0)
    end

    def run : Nil
      @calls += 1
      @events << "provision"
      if @failures_remaining > 0
        @failures_remaining -= 1
        raise "provisioning failed"
      end
    end
  end
end
