# Keep console input free of shell operators. Characters whose guest-console
# key positions are commonly layout-sensitive are sent as QEMU keycodes.
def guest_agent_bootstrap_steps(cache_directory : String? = nil) : Array(Tuple(String, Time::Span))
  steps = [
    {"setup-interfaces -ar", 120.seconds},
    {"setup-apkrepos -1c", 120.seconds},
  ]

  if cache_directory
    steps << {"modprobe 9pnet_virtio", 30.seconds}
    steps << {"ls -d /sys/module/9pnet_virtio", 10.seconds}
    steps << {"mkdir -p /mnt/shared", 30.seconds}
    steps << {"mount -t 9p -o trans=virtio shared0 /mnt/shared", 30.seconds}
    steps << {PackageCache.apk_add_command(cache_directory, ["qemu-guest-agent", "qemu-guest-agent-openrc"]), 180.seconds}
  else
    steps << {"apk add qemu-guest-agent qemu-guest-agent-openrc", 180.seconds}
  end

  steps << {"rc-update add qemu-guest-agent default", 30.seconds}
  steps << {"rc-service qemu-guest-agent start", 30.seconds}
  steps
end

# Map each supported bootstrap character to the QEMU key (or simultaneous
# modifier chord) required to produce it on the guest's US console layout.
def console_keycodes(character : Char) : Array(String)
  case character
  when 'a'..'z', '0'..'9'
    [character.to_s]
  when ' '
    ["spc"]
  when '-'
    ["minus"]
  when '_'
    ["shift", "minus"]
  when '/'
    ["slash"]
  when '.'
    ["dot"]
  when '='
    ["equal"]
  else
    raise ArgumentError.new("Unsupported guest-console character: #{character.inspect}")
  end
end

# wait_until counts the trigger duration against its timeout. Since typing is
# performed as individual QMP key presses, reserve a conservative input budget.
def guest_console_input_timeout(command : String) : Time::Span
  command.size.seconds
end
