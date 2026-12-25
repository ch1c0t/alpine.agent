private def stage_package : String
  destination = "#{@package_root}#{@binary.install_path}"
  [
    "install -Dm755 '#{@work}/bin/#{@binary.name}' " +
      "'#{destination}'",
    "chown -R root:root '#{@package_root}'",
    "chmod -R go-w '#{@package_root}'",
  ].join("\n")
end
