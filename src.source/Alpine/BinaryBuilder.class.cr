CACHE_ROOT = "/mnt/shared/alpine/bin"
BUILD_FORMAT = "1"
COMMON_PACKAGES = %w(crystal git binutils gc-static)

@binary : Binary
@package_cache : PackageCache?

getter binary : Binary

def initialize(
  @binary : Binary,
  @package_cache : PackageCache? = nil
)
end

def command : String
  [
    "set -eu",
    cache_variables,
    cache_condition,
    build,
    "else",
    "  echo 'Using cached static #{@binary.name} binary'",
    "fi",
    install,
  ].join("\n")
end

def self.apk_add_command(
  packages : Array(String),
  package_cache : PackageCache? = nil
) : String
  if cache = package_cache
    cache.apk_add_command(packages)
  else
    "apk add --no-cache #{packages.join(" ")}"
  end
end

private def compiler_packages : Array(String)
  packages = COMMON_PACKAGES + @binary.packages
  packages << "shards" if @binary.shards
  packages.uniq.sort
end

private def cache_variables : String
  root = File.join(CACHE_ROOT, @binary.name, @binary.revision)
  [
    "cache_dir='#{root}'/$(uname -m)",
    "cache=\"$cache_dir/#{@binary.name}\"",
    "manifest=\"$cache.manifest\"",
    "checksum=\"$cache.sha256\"",
    "compiler_version=\"$(crystal --version 2>/dev/null | sed -n '1p' || true)\"",
    "compiler_matches=true",
    "if [ -n \"$compiler_version\" ] && [ -f \"$manifest\" ]; then",
    "  grep -Fxq \"compiler: $compiler_version\" \"$manifest\" || compiler_matches=false",
    "fi",
  ].join("\n")
end

private def cache_condition : String
  [
    "if [ ! -s \"$cache\" ] || [ ! -x \"$cache\" ] || \\",
    "  [ ! -f \"$manifest\" ] || [ ! -f \"$checksum\" ] || \\",
    "  ! grep -Fxq 'format: #{BUILD_FORMAT}' \"$manifest\" || \\",
    "  ! grep -Fxq 'source: #{@binary.revision}' \"$manifest\" || \\",
    "  ! grep -Fxq \"architecture: $(uname -m)\" \"$manifest\" || \\",
    "  ! grep -Fxq 'linkage: static' \"$manifest\" || \\",
    "  ! grep -Fxq 'definition: #{@binary.fingerprint}' \"$manifest\" || \\",
    "  [ \"$compiler_matches\" != true ] || \\",
    "  ! (cd \"$cache_dir\" && sha256sum -c \"$(basename \"$checksum\")\" >/dev/null 2>&1); then",
  ].join("\n")
end

private def build : String
  commands = [
    "  echo 'Cache miss; building static #{@binary.name}'",
    "  #{self.class.apk_add_command(compiler_packages, @package_cache)}",
    "  work=\"$(mktemp -d '/tmp/alpine-binary.XXXXXX')\"",
    "  trap 'rm -rf \"$work\"' EXIT",
    "  git init \"$work\" >/dev/null 2>&1",
    "  git -C \"$work\" fetch --depth 1 '#{@binary.repository}' '#{@binary.revision}'",
    "  git -C \"$work\" checkout --detach FETCH_HEAD",
    "  cd \"$work\"",
  ]
  commands << "  shards install" if @binary.shards
  commands.concat([
    "  mkdir -p bin",
    "  crystal build '#{@binary.target}' --release --static --no-debug -o 'bin/#{@binary.name}'",
    "  readelf -l 'bin/#{@binary.name}' > program.headers",
    "  readelf -d 'bin/#{@binary.name}' > program.dynamic",
    "  ! grep -q INTERP program.headers",
    "  ! grep -q NEEDED program.dynamic",
    "  mkdir -p \"$cache_dir\"",
    "  cache_tmp=\"$cache.tmp.$$\"",
    "  install -m 755 'bin/#{@binary.name}' \"$cache_tmp\"",
    "  mv -f \"$cache_tmp\" \"$cache\"",
    "  (cd \"$cache_dir\" && sha256sum '#{@binary.name}' > '#{@binary.name}.sha256')",
    "  compiler_version=\"$(crystal --version | sed -n '1p')\"",
    "  manifest_tmp=\"$manifest.tmp.$$\"",
    "  printf 'format: %s\\nsource: %s\\narchitecture: %s\\nlinkage: static\\ndefinition: %s\\ncompiler: %s\\n' \\\n    '#{BUILD_FORMAT}' '#{@binary.revision}' \"$(uname -m)\" \\\n    '#{@binary.fingerprint}' \"$compiler_version\" > \"$manifest_tmp\"",
    "  mv -f \"$manifest_tmp\" \"$manifest\"",
    "  cd /",
  ])
  commands.join("\n")
end

private def install : String
  destination = @binary.install_path
  [
    "mkdir -p '#{File.dirname(destination)}'",
    "temporary='#{destination}.tmp'.$$",
    "install -m 755 \"$cache\" \"$temporary\"",
    "mv -f \"$temporary\" '#{destination}'",
  ].join("\n")
end
