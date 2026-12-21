require "spec"
require "../../../src/alpine"

describe Alpine::Agent::Bootstrap::Plan do
  it "uses guest-console keyboard characters only" do
    cache = "/mnt/shared/alpine/apk-cache/v3.25/x86_64"
    steps = Alpine::Agent::Bootstrap::Plan.console_steps(cache)
    steps.each do |step|
      step.command.each_char do |character|
        Alpine::GuestConsole.keycodes(character).should_not be_empty
      end
    end
  end
end
