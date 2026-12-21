require "spec"
require "../../src/alpine"

describe Alpine::PackageCache do
  it "partitions the cache by minor release and architecture" do
    Alpine::PackageCache.relative_path("3.25.1", "x86_64").should eq(
      "alpine/apk-cache/v3.25/x86_64"
    )
    Alpine::PackageCache.relative_path("3.24.2", "aarch64").should eq(
      "alpine/apk-cache/v3.24/aarch64"
    )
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
