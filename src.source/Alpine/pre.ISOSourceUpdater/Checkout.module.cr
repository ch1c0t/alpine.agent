
private def checkout(&on_output : String ->) : Nil
  if Dir.exists?(@checkout_path)
    git = File.join(@checkout_path, ".git")
    raise "Managed alpine.iso checkout is invalid" unless
      Dir.exists?(git)
    fetch = [
      "-C", @checkout_path, "fetch", "--depth", "1",
      "origin", SOURCE_BRANCH,
    ]
    run_command("git", fetch, @checkout_path, &on_output)
    reset = ["-C", @checkout_path, "reset", "--hard", "FETCH_HEAD"]
    run_command("git", reset, @checkout_path, &on_output)
  else
    clone = [
      "clone", "--depth", "1", "--single-branch",
      "--branch", SOURCE_BRANCH, SOURCE_REPOSITORY,
      @checkout_path,
    ]
    run_command("git", clone, nil, &on_output)
  end
end
