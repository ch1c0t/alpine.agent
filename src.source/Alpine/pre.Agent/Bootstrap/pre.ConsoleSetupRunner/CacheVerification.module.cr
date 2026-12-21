private def verify_cache(directory : String) : Nil
  command = "ls -ld #{directory}"
  Log.info { "Verifying guest APK cache access: #{directory}" }
  execute_console_step(command, 30.seconds)
end
