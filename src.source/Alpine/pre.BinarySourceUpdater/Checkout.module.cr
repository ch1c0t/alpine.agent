private def checkout(&on_output : String ->) : Nil
  if Dir.exists?(@checkout_path)
    git = File.join(@checkout_path, ".git")
    raise "Managed #{@binary.name} checkout is invalid" unless
      File.exists?(git)
    fetch = [
      "-C", @checkout_path, "fetch", "--depth", "1",
      "origin", @binary.branch,
    ]
    run_command("git", fetch, @checkout_path, &on_output)
    reset = ["-C", @checkout_path, "reset", "--hard", "FETCH_HEAD"]
    run_command("git", reset, @checkout_path, &on_output)
  else
    clone = [
      "clone", "--depth", "1", "--single-branch",
      "--branch", @binary.branch, @binary.repository, @checkout_path,
    ]
    run_command("git", clone, nil, &on_output)
  end
end
