private def current_revision : String
  revision = capture_command("git", ["rev-parse", "HEAD"])
  dirty = capture_command("git", ["status", "--porcelain"])
  dirty.empty? ? revision : "#{revision}-dirty"
end
