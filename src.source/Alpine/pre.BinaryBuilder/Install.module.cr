private def install : String
  destination = @binary.install_path
  [
    "mkdir -p '#{File.dirname(destination)}'",
    "temporary='#{destination}.tmp'.$$",
    "install -m 755 \"$cache\" \"$temporary\"",
    "mv -f \"$temporary\" '#{destination}'",
  ].join("\n")
end
