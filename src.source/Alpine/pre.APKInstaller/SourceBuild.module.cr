private def build_agent_apk(
  binary : Binary,
  version : String,
  path : String,
  refresh_source : Bool,
  &on_output : Symbol, String -> 
) : Nil
  message = "Building Agent-signed APK for "
  record(path, :stdout,
    message + "#{binary.name} from #{binary.branch}\n", &on_output)
  source = refresh_source ? nil :
    BinarySourceUpdater.available_source(binary, @shared_path)
  @binary_updater.update(binary, source, version) do |stream, chunk|
    record(path, stream, chunk, &on_output)
  end
end
