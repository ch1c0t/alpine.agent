module SpecSupport
  class ConsoleSetup < Alpine::Agent::Bootstrap::ConsoleSetup
    getter calls = 0
    @events : Array(String)
    @failure : String?
    @started : Channel(Nil)?
    @release : Channel(Nil)?

    def initialize(
      @events : Array(String),
      @failure : String? = nil,
      @started : Channel(Nil)? = nil,
      @release : Channel(Nil)? = nil
    )
    end

    def run : Nil
      @calls += 1
      @events << "console"
      @started.try(&.send(nil))
      @release.try(&.receive)
      raise @failure.not_nil! if @failure
    end

    def latest_ocr_text : String
      "console diagnostics"
    end
  end
end
