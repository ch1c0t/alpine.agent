private def validate_source : Nil
  entrypoint = File.join(@checkout_path, @binary.target)
  raise "#{@binary.name} source target not found: #{entrypoint}" unless
    File.file?(entrypoint)
  git = File.join(@checkout_path, ".git")
  snapshot = @checkout_path.starts_with?("#{@staged_path}/")
  raise "#{@binary.name} source must be Git or staged" unless
    File.exists?(git) || snapshot
end
