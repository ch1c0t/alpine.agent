module SpecSupport
  class GuestAgent < Alpine::Agent::Bootstrap::GuestAgent
    include FileTransfer
    include GuestAgentConnection
    include GuestAgentStreaming

    def initialize(
      @events : Array(String),
      @connected = false,
      @streaming_error : String? = nil,
      @stage_path : String? = nil
    )
    end
  end
end
