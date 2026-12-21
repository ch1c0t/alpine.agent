private def register_bootstrap(repl) : Nil
  repl.on_command("bootstrap") do |context, arguments|
    raise ArgumentError.new("Usage: bootstrap") unless arguments.empty?
    if @agent.guest_provisioned?
      context.puts("Guest is already provisioned.")
    elsif @agent.bootstrap
      context.puts("Guest provisioning completed.")
    else
      context.puts("Guest provisioning is already running.")
    end
  end
end
