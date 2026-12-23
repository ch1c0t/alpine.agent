require "spec"
require "../../src/logger"
require "../../src/alpine"
require "../support/repl_focus"

describe Alpine::REPL do
  it "attaches to the host REPL when mkiso runs outside tmux" do
    SpecSupport.with_tmux(nil) do
      Alpine::REPL.focus_for(true).should be_true
    end
  end

  it "keeps the caller focused when mkiso runs inside tmux" do
    SpecSupport.with_tmux("test") do
      SpecSupport.with_repl_focus("true") do
        Alpine::REPL.focus_for(true).should be_false
      end
    end
  end
end
