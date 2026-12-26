private def prepare_source(
  &on_output : String -> 
) : Nil
  if @refresh_checkout
    Dir.mkdir_p(File.dirname(@checkout_path))
    yield("Refreshing #{@binary.name} #{@binary.branch}...\n")
    begin
      checkout(&on_output)
    rescue error
      fallback_source(error, &on_output)
    end
  else
    yield("Using local #{@binary.name} source...\n")
  end
  validate_source
end
