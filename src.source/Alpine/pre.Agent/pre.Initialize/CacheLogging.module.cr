private def log_package_cache : Nil
  if cache = @package_cache
    Log.info { "Persistent APK cache: #{cache.host_directory}" }
  else
    Log.info { "Persistent APK cache is disabled" }
  end
end
