def terminate : Bool
  return true if @terminated
  Log.info { "Terminating Alpine agent" }

  begin
    @terminated = @interaction.terminate
    if @terminated
      Log.info { "Alpine agent terminated" }
      @run.finish("completed")
    else
      Log.error { "Alpine agent reported a shutdown failure" }
      @run.finish("failed", "QEMU reported a shutdown failure")
    end
    @terminated
  rescue error
    @run.finish("failed", error.message)
    raise error
  end
end
