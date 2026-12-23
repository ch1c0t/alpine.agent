require "spec"
require "../../src/alpine"
require "../support/state_directory"

describe Alpine::ISOBuildWindow do
  it "opens a detached mkiso log window without selecting it" do
    SpecSupport.with_state_directory do |directory|
      Dir.mkdir_p(directory)
      capture = File.join(directory, "args")
      tmux = File.join(directory, "tmux")
      script = [
        "#!/bin/sh",
        "printf '%s\\n' \"$@\" > '#{capture}'",
      ].join("\n")
      File.write(tmux, script)
      File.chmod(tmux, 0o700)
      path = File.join(directory, "mkiso.log")
      Alpine::ISOBuildWindow.new(path, tmux, "mkiso-build").start
      args = File.read(capture)
      args.should contain("new-window\n-d\n-t\n=alpine")
      args.should contain("mkiso-build")
      args.should contain("tail -f -n +1")
    end
  end
end
