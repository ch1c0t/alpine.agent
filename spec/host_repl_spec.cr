require "spec"
require "../src/alpine"

describe Alpine::HostREPL do
  it "can be created without an Alpine guest agent" do
    repl = Alpine::HostREPL.new
    repl.should be_a(Alpine::HostREPL)
  end
end
