
private def validate_source : Nil
  source = File.join(@checkout_path, "src/bin/alpine.iso.cr")
  raise "alpine.iso source tree not found at #{@checkout_path}" unless
    File.file?(source)
  git = File.join(@checkout_path, ".git")
  raise "alpine.iso source must be a Git working tree" unless
    File.exists?(git)
end
