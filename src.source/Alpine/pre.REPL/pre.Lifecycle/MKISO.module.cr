private def run_mkiso(request : MKISORequest) : Nil
  puts "Preparing Alpine guest..."
  ready = @agent.guest_provisioned? || @agent.bootstrap
  raise "Alpine guest provisioning did not complete" unless ready
  @agent.mkiso(request.config_path, request.destination) do |status|
    puts status
  end
end
