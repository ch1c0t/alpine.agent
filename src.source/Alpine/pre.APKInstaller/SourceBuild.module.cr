private def build_from_source(
  binary : Binary,
  path : String,
  &on_output : Symbol, String ->
) : Nil
  message = "No cached APK for #{binary.name}; building from "
  record(path, :stdout, message + "#{binary.branch}\n", &on_output)
  @binary_updater.update(binary) do |stream, chunk|
    record(path, stream, chunk, &on_output)
  end
end
