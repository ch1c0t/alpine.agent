def initialize(state_directory : String? = nil)
  @store = Store.new(state_directory || self.class.state_directory)
  @metadata = Metadata.new(@store.id)
  @mutex = Mutex.new
  @cmdd_build_buffers = Hash(Symbol, String).new
  @store.write_metadata(@metadata)
end
