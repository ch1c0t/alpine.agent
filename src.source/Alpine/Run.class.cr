  # Metadata holds the run state; Store owns its files and diagnostic logs.
  @store : Store
  @metadata : Metadata
  @mutex : Mutex

  def self.state_directory(xdg_state_home : String? = ENV["XDG_STATE_HOME"]?, home : String = ENV.fetch("HOME", Dir.current)) : String
    Store.state_directory(xdg_state_home, home)
  end

  include Initialize
  include Paths
  include BootSource
  include Bootstrap
  include GuestConsole
  include Finish
