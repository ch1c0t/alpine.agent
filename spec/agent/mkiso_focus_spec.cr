require "spec"
require "../../src/logger"
require "../../src/alpine"
require "../support/repl_focus"

describe Alpine::REPL do
  it "keeps the caller focus for mkiso" do
    SpecSupport.with_repl_focus("true") do
      Alpine::REPL.focus_for(true).should be_false
    end
  end
end
