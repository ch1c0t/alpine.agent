require "spec"
require "../../src/alpine"

describe Alpine::Run do
  it "uses an absolute XDG_STATE_HOME" do
    path = Alpine::Run.state_directory(
      "/home/example/.state", "/home/example"
    )
    path.should eq("/home/example/.state/alpine.agent")
  end

  it "ignores a relative XDG_STATE_HOME" do
    path = Alpine::Run.state_directory("relative/state", "/home/example")
    path.should eq("/home/example/.local/state/alpine.agent")
  end
end
