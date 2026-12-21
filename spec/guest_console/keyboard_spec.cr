require "spec"
require "../../src/alpine"

describe Alpine::GuestConsole do
  it "maps letters, digits, spaces, and hyphens" do
    Alpine::GuestConsole.keycodes('a').should eq(["a"])
    Alpine::GuestConsole.keycodes('9').should eq(["9"])
    Alpine::GuestConsole.keycodes(' ').should eq(["spc"])
    Alpine::GuestConsole.keycodes('-').should eq(["minus"])
  end

  it "maps path punctuation and shifted underscores" do
    Alpine::GuestConsole.keycodes('/').should eq(["slash"])
    Alpine::GuestConsole.keycodes('.').should eq(["dot"])
    Alpine::GuestConsole.keycodes('_').should eq(["shift", "minus"])
    Alpine::GuestConsole.keycodes('=').should eq(["equal"])
  end

  it "rejects unmapped characters" do
    expect_raises(ArgumentError) do
      Alpine::GuestConsole.keycodes('$')
    end
  end
end
