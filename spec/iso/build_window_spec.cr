require "spec"
require "../../src/alpine"
require "../support/state_directory"

describe Alpine::ISOBuildWindow do
  it "opens a detached window and reuses it on retry" do
    SpecSupport.with_state_directory do |directory|
      Dir.mkdir_p(directory)
      capture = File.join(directory, "tmux-args")
      marker = File.join(directory, "window")
      tmux = File.join(directory, "tmux")
      script = [
        "#!/bin/sh",
        "if [ \"$1\" = list-windows ]; then",
        "  [ -f '#{marker}' ] && printf '@7|iso-build\\n'",
        "  exit 0",
        "fi",
        "printf '%s\\n' \"$@\" > '#{capture}'",
        "touch '#{marker}'",
      ].join("\n")
      File.write(tmux, script)
      File.chmod(tmux, 0o700)
      path = File.join(directory, "iso-build.log")
      window = Alpine::ISOBuildWindow.new(path, tmux)
      window.start
      command = File.read(capture)
      command.should contain("new-window\n-d\n-t\n=alpine")
      command.should contain("iso-build")
      command.should contain("tail -f -n +1")
      window.start
      command = File.read(capture)
      command.should contain("respawn-window\n-k\n-t\n=alpine:@7")
    end
  end
end
