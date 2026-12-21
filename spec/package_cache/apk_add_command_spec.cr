require "spec"
require "../../src/alpine"

describe Alpine::PackageCache do
  it "uses the shared cache and predownload options" do
    cache = "/mnt/shared/alpine/apk-cache/v3.25/x86_64"
    packages = ["qemu-guest-agent", "qemu-guest-agent-openrc"]
    command = Alpine::PackageCache.apk_add_command(cache, packages)
    expected = "apk --cache-dir #{cache} --cache-predownload add "
    expected += "qemu-guest-agent qemu-guest-agent-openrc"
    command.should eq(expected)
  end

  it "rejects paths outside the mounted shared directory" do
    expect_raises(ArgumentError) do
      Alpine::PackageCache.apk_add_command(
        "/tmp/cache", ["qemu-guest-agent"]
      )
    end
  end

  it "rejects package names that could alter the shell command" do
    expect_raises(ArgumentError) do
      Alpine::PackageCache.apk_add_command(
        "/mnt/shared/cache", ["qemu-guest-agent; touch /tmp/pwned"]
      )
    end
  end
end
