def binary_definitions : Array(Binary)
  BinaryCatalog.all
end

def update_binary(
  name : String,
  source_path : String? = nil,
  &on_output : Symbol, String ->
) : String
  binary = BinaryCatalog.fetch(name)
  @binary_updater.update(binary, source_path, &on_output)
end
