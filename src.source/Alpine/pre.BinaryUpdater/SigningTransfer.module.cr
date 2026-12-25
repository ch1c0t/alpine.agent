private def prepare_signing_area : Nil
  command = [
    "rm -rf '/run/alpine-agent'",
    "install -d -m 700 '/run/alpine-agent'",
    "install -d -m 700 '/run/alpine-agent/keyring'",
    "install -d -m 700 '/run/alpine-agent/private'",
  ].join(" && ")
  @guest_agent.execute(command)
end

private def cleanup_signing_area : Nil
  command = "rm -rf '/run/alpine-agent' && " +
    "test ! -e '/run/alpine-agent'"
  @guest_agent.execute(command)
end
