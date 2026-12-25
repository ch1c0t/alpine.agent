include Git
include ValidateSource

private def prepare_source(&on_output : String ->) : Nil
  if @local_source
    validate_source
    return
  end
  source = @checkout_path
  marker = File.join(source, ".git")
  unless Dir.exists?(marker)
    if Dir.exists?(source)
      raise "Existing runtime probe source is not Git"
    end
    Dir.mkdir_p(File.dirname(source))
    run_git(["clone", "--no-checkout",
      SOURCE_REPOSITORY, source], &on_output)
  end
  run_git(["-C", source, "fetch", "--depth", "1",
    "origin", SOURCE_REVISION], &on_output)
  run_git(["-C", source, "checkout", "--force",
    "--detach", "FETCH_HEAD"], &on_output)
  validate_source
end
