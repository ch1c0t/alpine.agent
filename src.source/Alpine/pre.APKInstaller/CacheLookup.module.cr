private def cached_apk(name, version) : String?
  return unless cache = @package_cache
  key = File.join(cache.host_directory, "#{name}.rsa.pub")
  asset = File.join(cache.host_directory, "#{name}-x86_64.apk")
  return asset if File.file?(asset) && File.file?(key)
  pattern = File.join(cache.host_directory, "#{name}-#{version}-r*.apk")
  apk = Dir.glob(pattern).first?
  apk if apk && File.file?(key)
end
