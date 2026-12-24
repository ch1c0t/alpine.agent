def update_iso_builder(
  source_path : String? = nil,
  &on_output : String ->
) : String
  builder = Alpine::ISOSourceBuilder.new(
    @vm.shared_path, source_path
  )
  builder.update(&on_output)
end
