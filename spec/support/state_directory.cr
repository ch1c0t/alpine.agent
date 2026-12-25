module SpecSupport
  def self.with_state_directory(&block : String ->)
    File.tempfile("alpine-agent-state") do |file|
      directory = "#{file.path}.state"
      previous = ENV["XDG_STATE_HOME"]?
      ENV["XDG_STATE_HOME"] = directory
      begin
        yield directory
      ensure
        if previous
          ENV["XDG_STATE_HOME"] = previous
        else
          ENV.delete("XDG_STATE_HOME")
        end
        remove(directory)
      end
    end
  end

  private def self.remove(path : String) : Nil
    if File.symlink?(path) || File.file?(path)
      File.delete(path)
    elsif Dir.exists?(path)
      Dir.each_child(path) do |entry|
        remove(File.join(path, entry))
      end
      Dir.delete(path)
    end
  end
end
