private def validate_source : Nil
  source = File.join(@checkout_path, "src/bin/alpine.iso.cr")
  raise "alpine.iso source tree not found at #{@checkout_path}" unless
    File.file?(source)
end
