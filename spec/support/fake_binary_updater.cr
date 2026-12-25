module SpecSupport
  class FakeBinaryUpdater < Alpine::BinaryUpdater
    getter names = [] of String
    @failure : Bool

    def initialize(agent, shared_path, @failure = false)
      super(agent, nil, shared_path)
    end

    def update(binary : Alpine::Binary, source_path : String? = nil,
      &on_output : Symbol, String ->) : String
      @names << binary.name
      message = "built #{binary.name} from #{binary.branch}\n"
      on_output.call(:stdout, message)
      if @failure
        on_output.call(:stderr, "partial build output\n")
        raise "build failed"
      end
      "test-source"
    end
  end
end
