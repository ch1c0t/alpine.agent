def ensure_console_font : Nil
  @run.bootstrap_step("ensure 24px Terminus console font") do
    @guest_agent.execute(consolefont_command, 180.seconds)
  end
end

private def consolefont_command : String
  command = "if [ -L /etc/runlevels/boot/consolefont ] && "
  command += "grep -Fqx 'consolefont=\"ter-124n.psf.gz\"' "
  command += "/etc/conf.d/consolefont; then "
  command += "echo '24px Terminus font configured at boot'; else "
  command += package_setup_command
  command += " && setfont #{Alpine::GuestConsole.font_path(24)}; fi"
end

private def package_setup_command : String
  installed = "apk info -e font-terminus >/dev/null && "
  installed += "apk info -e kbd >/dev/null"
  packages = if cache = @package_cache
    cache.apk_add_command(["font-terminus", "kbd"])
  else
    "apk add font-terminus kbd"
  end
  "if #{installed}; then :; else apk update && #{packages}; fi"
end
