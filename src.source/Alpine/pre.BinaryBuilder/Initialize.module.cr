def initialize(
  @binary : Alpine::Binary,
  @package_cache : Alpine::PackageCache?,
  @key_fingerprint : String,
  @version : String = "0.1.0"
)
  suffix = "#{Process.pid}-#{Random.rand(1..99999999)}"
  @work = "/tmp/alpine-agent-build-#{suffix}"
  @package_root = "#{Alpine::BinaryBuilder::KEY_ROOT}/package-root"
end
