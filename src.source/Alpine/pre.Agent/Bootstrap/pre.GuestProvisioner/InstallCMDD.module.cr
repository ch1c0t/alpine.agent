def install_cmdd(source_path : String?) : Nil
  source = Alpine::CMDD.source(source_path)
  suffix = "#{Process.pid}-#{Random.rand(1_i64..Int64::MAX)}"
  temporary = "/usr/local/bin/.cmdd-#{suffix}"
  description = "copy host cmdd to #{Alpine::CMDD::GUEST_PATH}"
  begin
    @run.bootstrap_step(description) do
      actual = @guest_agent.copy_file(source, temporary)
      expected = File.size(source)
      unless actual == expected
        raise "Incomplete cmdd copy: #{actual} of #{expected} bytes"
      end
    end
    command = "chmod 755 #{temporary} && mv -f #{temporary} "
    execute_guest_step(command + Alpine::CMDD::GUEST_PATH)
  rescue error
    cleanup_cmdd(temporary)
    raise error
  end
end

private def cleanup_cmdd(path : String) : Nil
  @guest_agent.execute("rm -f #{path}")
rescue
  nil
end
