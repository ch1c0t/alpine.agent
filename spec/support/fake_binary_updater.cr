module SpecSupport
  class FakeBinaryUpdater < Alpine::BinaryUpdater
    getter names = [] of String
    @failure : Bool
    @streaming : Bool

    def initialize(
      agent, shared_path, @failure = false, @streaming = false
    )
      super(agent, nil, shared_path)
    end

    def update(
      binary : Alpine::Binary, source_path : String? = nil,
      version : String = "0.1.0",
      &on_output : Symbol, String ->
    ) : String
      @names << binary.name
      if @streaming
        on_output.call(:stdout, "cmdd build ")
        on_output.call(:stdout, "output\npartial")
        on_output.call(:stderr, "cmdd build diag")
        on_output.call(:stderr, "nostics\n")
      else
        message = "built #{binary.name} from #{binary.branch}\n"
        on_output.call(:stdout, message)
      end
      if @failure
        on_output.call(:stderr, "partial build output\n")
        raise "build failed"
      end
      "test-source"
    end
  end
end
