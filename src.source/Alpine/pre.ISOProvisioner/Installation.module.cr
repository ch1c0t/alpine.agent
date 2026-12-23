private def install_builder_command : String
  String.build do |io|
    cache_root = Alpine::ISOProvisioner::CACHE_ROOT
    revision = Alpine::ISOProvisioner::SOURCE_REVISION
    repository = Alpine::ISOProvisioner::SOURCE_REPOSITORY

    io << "set -eu\n"
    io << "cache_dir=\"#{cache_root}/#{revision}/$(uname -m)\"\n"
    io << "cache=\"$cache_dir/alpine.iso\"\n"
    io << "manifest=\"$cache.manifest\"\n"
    io << "checksum=\"$cache.sha256\"\n"
    io << "if [ ! -s \"$cache\" ] || [ ! -f \"$manifest\" ] || "
    io << "[ ! -f \"$checksum\" ] || \\\n"
    io << "  ! grep -qx 'source: #{revision}' \"$manifest\" || \\\n"
    io << "  ! grep -qx \"architecture: $(uname -m)\" \"$manifest\" || \\\n"
    io << "  ! grep -qx 'linkage: static' \"$manifest\" || \\\n"
    io << "  ! (cd \"$cache_dir\" && sha256sum -c \"$(basename \"$checksum\")\" >/dev/null 2>&1); then\n"
    io << "  echo 'Building the pinned alpine.iso executable'\n"
    io << "  #{apk_add_command(%w(crystal git binutils gc-static pcre2-static yaml-static ruby-bundler))}\n"
    io << "  work=\"/tmp/alpine.iso-#{revision}\"\n"
    io << "  rm -rf \"$work\"\n"
    io << "  git init \"$work\" >/dev/null 2>&1\n"
    io << "  git -C \"$work\" fetch --depth 1 '#{repository}' '#{revision}'\n"
    io << "  git -C \"$work\" checkout --detach FETCH_HEAD\n"
    io << "  cd \"$work\"\n"
    io << "  bundle install\n"
    io << "  bundle exec bgem\n"
    io << "  mkdir -p bin\n"
    io << "  crystal build src/bin/alpine.iso.cr --release --static --no-debug -o bin/alpine.iso\n"
    io << "  readelf -l \"$work/bin/alpine.iso\" > \"$work/program.headers\"\n"
    io << "  readelf -d \"$work/bin/alpine.iso\" > \"$work/program.dynamic\"\n"
    io << "  ! grep -q INTERP \"$work/program.headers\"\n"
    io << "  ! grep -q NEEDED \"$work/program.dynamic\"\n"
    io << "  mkdir -p \"$cache_dir\"\n"
    io << "  install -m 755 \"$work/bin/alpine.iso\" \"$cache\"\n"
    io << "  (cd \"$cache_dir\" && sha256sum alpine.iso > alpine.iso.sha256)\n"
    io << "  manifest_tmp=\"$manifest.tmp.$$\"\n"
    io << "  printf 'source: %s\\narchitecture: %s\\nlinkage: static\\n' '#{revision}' \"$(uname -m)\" > \"$manifest_tmp\"\n"
    io << "  mv -f \"$manifest_tmp\" \"$manifest\"\n"
    io << "  rm -rf \"$work\"\n"
    io << "else\n"
    io << "  echo 'Using cached alpine.iso executable'\n"
    io << "fi\n"
    io << "cd /\n"
    io << "temporary=\"/usr/local/bin/.alpine.iso.$\"\n"
    io << "cp \"$cache\" \"$temporary\"\n"
    io << "chmod 755 \"$temporary\"\n"
    io << "mv -f \"$temporary\" /usr/local/bin/alpine.iso\n"
  end
end

private def apk_add_command(packages : Array(String)) : String
  if cache = @package_cache
    cache.apk_add_command(packages)
  else
    "apk add --no-cache #{packages.join(" ")}"
  end
end

private def shell_quote(value : String) : String
  "'" + value.gsub("'", "'\\''") + "'"
end

private def build_tools_command : String
  packages = %w(
    alpine-sdk alpine-conf git grub-efi mtools squashfs-tools
    xorriso openssl coreutils fakeroot
  )
  apk_add_command(packages)
end
