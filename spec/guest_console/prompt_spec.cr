require "spec"
require "../../src/alpine"

describe Alpine::GuestConsole do
  it "recognizes the normal root prompt" do
    prompt = "setup complete\nlocalhost:~#"
    Alpine::GuestConsole.prompt?(prompt).should be_true
  end

  it "recognizes the captured Alpine console prompt" do
    prompt = "udhcpc: lease of 10.0.2.15 obtained\nlocalhost :“# _"
    Alpine::GuestConsole.prompt?(prompt).should be_true
  end

  it "recognizes a cursor on a separate line" do
    Alpine::GuestConsole.prompt?("localhost :“#\n_").should be_true
  end

  it "does not match echoed commands or arbitrary hashes" do
    echoed = "localhost:~# setup-interfaces -ar"
    Alpine::GuestConsole.prompt?(echoed).should be_false
    Alpine::GuestConsole.prompt?("Starting service...\n#").should be_false
  end
end
