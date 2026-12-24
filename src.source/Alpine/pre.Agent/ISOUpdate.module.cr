def update_iso_source(
  source_path : String? = nil,
  &on_output : Symbol, String ->
) : String
  update_binary("alpine.iso", source_path, &on_output)
end
