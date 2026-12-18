require "spec"
require "../src/alpine"

describe Alpine::PackageCache do
  describe ".iso_coordinates" do
    it "extracts the Alpine release and architecture from the default virt ISO name" do
      Alpine::PackageCache.iso_coordinates("/home/user/Downloads/ISOs/alpine-virt-3.25.1-x86_64.iso").should eq({"3.25.1", "x86_64"})
    end

    it "also recognizes the extended ISO naming convention" do
      Alpine::PackageCache.iso_coordinates("alpine-extended-3.24.2-x86_64.iso").should eq({"3.24.2", "x86_64"})
    end

    it "returns nil when the ISO name does not identify a supported Alpine image" do
      Alpine::PackageCache.iso_coordinates("custom-alpine.iso").should be_nil
    end
  end

  describe ".relative_path" do
    it "partitions the shared cache by Alpine minor release and architecture" do
      Alpine::PackageCache.relative_path("3.25.1", "x86_64").should eq("alpine/apk-cache/v3.25/x86-64")
      Alpine::PackageCache.relative_path("3.24.2", "aarch64").should eq("alpine/apk-cache/v3.24/aarch64")
    end

    it "rejects invalid release and architecture values" do
      expect_raises(ArgumentError) do
        Alpine::PackageCache.relative_path("latest", "x86_64")
      end

      expect_raises(ArgumentError) do
        Alpine::PackageCache.relative_path("3.25.1", "../x86_64")
      end
    end
  end

  describe ".apk_add_command" do
    it "uses APK's cache directory and predownload options without disabling signature checks" do
      Alpine::PackageCache.apk_add_command(
        "/mnt/shared/alpine/apk-cache/v3.25/x86-64",
        ["qemu-guest-agent", "qemu-guest-agent-openrc"]
      ).should eq(
        "apk --cache-dir /mnt/shared/alpine/apk-cache/v3.25/x86-64 --cache-predownload add qemu-guest-agent qemu-guest-agent-openrc"
      )
    end

    it "rejects paths outside the mounted shared directory" do
      expect_raises(ArgumentError) do
        Alpine::PackageCache.apk_add_command("/tmp/cache", ["qemu-guest-agent"])
      end
    end

    it "rejects package names that could alter the shell command" do
      expect_raises(ArgumentError) do
        Alpine::PackageCache.apk_add_command("/mnt/shared/cache", ["qemu-guest-agent; touch /tmp/pwned"])
      end
    end
  end
end
