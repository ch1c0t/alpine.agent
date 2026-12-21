def append_service_steps(steps) : Nil
  steps << Step.new(
    "rc-update add qemu-guest-agent default", 30.seconds, false
  )
  steps << Step.new(
    "rc-service qemu-guest-agent start", 30.seconds, false
  )
end
