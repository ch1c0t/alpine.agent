private def validate_source : Nil
  entrypoint = File.join(@checkout_path, @binary.target)
  raise "#{@binary.name} source target not found: #{entrypoint}" unless
    File.file?(entrypoint)
  git = File.join(@checkout_path, ".git")
  raise "#{@binary.name} source must be a Git working tree" unless
    File.exists?(git)
end
