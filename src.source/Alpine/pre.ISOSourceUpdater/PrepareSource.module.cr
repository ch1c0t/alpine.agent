
private def prepare_source(
  &on_output : String ->
) : Nil
  if @refresh_checkout
    Dir.mkdir_p(File.dirname(@checkout_path))
    yield("Refreshing alpine.iso main branch...\n")
    checkout(&on_output)
  else
    yield("Using local alpine.iso working tree...\n")
  end
  validate_source
end
