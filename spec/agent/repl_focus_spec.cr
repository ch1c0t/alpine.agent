require "spec"
require "../../src/logger"
require "../../src/alpine"
require "../support/repl_focus"

describe Alpine::REPL do
  it "focuses the REPL by default" do
    SpecSupport.with_repl_focus(nil) do
      Alpine::REPL.focus?.should be_true
    end
  end

  it "accepts common true values" do
    {"true", "TRUE", "yes", "on", "1"}.each do |value|
      SpecSupport.with_repl_focus(value) do
        Alpine::REPL.focus?.should be_true
      end
    end
  end

  it "accepts common false values" do
    {"false", "FALSE", "no", "off", "0"}.each do |value|
      SpecSupport.with_repl_focus(value) do
        Alpine::REPL.focus?.should be_false
      end
    end
  end

  it "rejects invalid values" do
    SpecSupport.with_repl_focus("sometimes") do
      expect_raises(ArgumentError, "ALPINE_AGENT_REPL_FOCUS") do
        Alpine::REPL.focus?
      end
    end
  end
end
