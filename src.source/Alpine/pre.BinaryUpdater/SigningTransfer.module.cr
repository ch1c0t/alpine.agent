KEY_ROOT = "/run/alpine-agent"
PUBLIC_KEY_PATH = "#{KEY_ROOT}/keyring/agent.rsa.pub"
PRIVATE_KEY_PATH = "#{KEY_ROOT}/private/agent.rsa"

private def prepare_signing_area : Nil
  command = [
    "rm -rf '#{KEY_ROOT}'",
    "install -d -m 700 '#{KEY_ROOT}'",
    "install -d -m 700 '#{KEY_ROOT}/keyring' '#{KEY_ROOT}/private'",
  ].join(" && ")
  @guest_agent.execute(command)
end

private def cleanup_signing_area : Nil
  @guest_agent.execute("rm -rf '#{KEY_ROOT}'")
rescue
  nil
end
