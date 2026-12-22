private def register_bootstrap(repl) : Nil
  repl.on_command("bootstrap") do |context, arguments|
    raise ArgumentError.new("Usage: bootstrap") unless arguments.empty?
    if @install_cmdd
      if @agent.bootstrap_cmdd
        if commands_file = @commands_file
          @agent.run_cmdd(commands_file)
        end
        context.puts("Guest and cmdd are ready.")
      else
        context.puts("Guest provisioning is already running.")
      end
    elsif @agent.guest_provisioned?
      context.puts("Guest is already provisioned.")
    elsif @agent.bootstrap
      context.puts("Guest provisioning completed.")
    else
      context.puts("Guest provisioning is already running.")
    end
  end
end
