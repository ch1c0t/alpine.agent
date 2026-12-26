private def fallback_source(
  error : Exception,
  &on_output : String -> 
) : Nil
  snapshot = self.class.latest_snapshot(@binary, @shared_path)
  if snapshot
    @checkout_path = snapshot
    @refresh_checkout = false
    yield("Using cached #{@binary.name} source snapshot.\n")
  elsif valid_checkout?
    yield("Using existing #{@binary.name} checkout.\n")
  else
    raise error
  end
end

private def valid_checkout? : Bool
  git = File.join(@checkout_path, ".git")
  target = File.join(@checkout_path, @binary.target)
  File.exists?(git) && File.file?(target)
end
