def guest_build_path(
  run : Alpine::Run, shared_path : String
) : String
  directory = File.join(run.directory, "iso-build")
  Dir.mkdir_p(directory)
  output = File.join(shared_path, "alpine", "iso", "output")
  Dir.mkdir_p(output)
  source = File.join(directory, "default.yml")
  content = Alpine::MKISOConfig::DEFAULT_CONFIG.sub(
    "output_dir: ~/Downloads/ISOs",
    "output_dir: /mnt/shared/alpine/iso/output"
  )
  raise "Default ISO output path is missing" if
    content == Alpine::MKISOConfig::DEFAULT_CONFIG
  File.write(source, content)
  resolved = File.join(directory, "resolved.yml")
  Alpine::MKISOConfig.resolve_filename(source, resolved, run.id)
end
