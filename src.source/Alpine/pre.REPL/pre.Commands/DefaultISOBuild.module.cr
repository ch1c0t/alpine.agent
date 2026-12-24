private def default_iso_build_config : String
  Alpine::MKISOConfig.guest_build_path(
    @agent.run, @agent.vm.shared_path
  )
end
