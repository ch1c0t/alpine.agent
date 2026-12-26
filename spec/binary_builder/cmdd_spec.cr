require "spec"
require "../../src/alpine"

describe Alpine::BinaryBuilder do
  it "uses shared APK and Shards caches for offline builds" do
    binary = Alpine::CMDD::BINARY
    builder = Alpine::BinaryBuilder.new(binary, nil, "agent-key-id")
    command = builder.command
    command.should contain(
      "mirror='https://dl-cdn.alpinelinux.org/alpine/v'"
    )
    command.should contain(
      "apk_repositories=\"-X $mirror/main -X $mirror/community\""
    )
    command.should contain("apk $apk_repositories --no-network")
    command.should contain(
      "apk $apk_repositories --cache-dir \"$apk_cache\" update"
    )
    command.should contain("/mnt/shared/alpine/apk-cache/v")
    command.should contain("readlink /etc/apk/cache")
    command.should contain("ln -s \"$apk_cache\" /etc/apk/cache")
    command.should contain("SHARDS_CACHE_PATH")
    command.should contain("/mnt/shared/alpine/shards-cache")
    command.should contain("shards install --local")
    command.should contain("shards install")
    command.should contain("crystal build 'src/bin/cmdd.cr'")
    command.should contain("--release --static")
    command.should contain("pcre2-static")
    command.should contain("yaml-static")
    command.should contain("readelf -l")
    command.should contain("readelf -d")
    command.should contain("agent-build")
    command.should_not contain("apk --sign-key")
    builder.sign_command.should contain("apk --sign-key")
  end
end
