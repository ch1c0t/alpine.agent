private def build_agent_apk(
  binary : Binary,
  version : String,
  path : String,
  &on_output : Symbol, String ->
) : Nil
  message = "Building Agent-signed APK for "
  record(path, :stdout,
    message + "#{binary.name} from #{binary.branch}\n", &on_output)
  @binary_updater.update(binary, nil, version) do |stream, chunk|
    record(path, stream, chunk, &on_output)
  end
end
