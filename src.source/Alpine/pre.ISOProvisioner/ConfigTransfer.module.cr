private def transfer_config(config_path : String) : String
  source = File.expand_path(config_path)
  unless File.file?(source)
    raise "YAML file not found: #{source}"
  end

  relative = File.join("alpine", "iso", @run.id)
  host_directory = File.join(@shared_path, relative)
  Dir.mkdir_p(host_directory)
  File.copy(source, File.join(host_directory, "config.yml"))

  File.join("/mnt/shared", relative, "config.yml")
end
