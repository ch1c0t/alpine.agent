SESSION = "=alpine"
NAME = "iso-build"

def initialize(
  @path : String,
  @tmux_command : String = "tmux",
  @name : String = NAME
); end

def start : Nil
  target = existing_target
  command = "exec tail -f -n +1 -- #{shell_quote(@path)}"
  args = target ? ["respawn-window", "-k", "-t", target, command] :
    ["new-window", "-d", "-t", SESSION, "-n", @name, command]
  status = Process.run(@tmux_command, args,
    output: Process::Redirect::Close,
    error: Process::Redirect::Close)
  Log.warn { "Failed to start #{@name} window" } unless status.success?
rescue error
  Log.warn { "Failed to start #{@name} window: #{error}" }
end

private def existing_target : String?
  output = IO::Memory.new
  Process.run(@tmux_command, ["list-windows", "-t", SESSION,
    "-F", "\\#{window_id}|\\#{window_name}"],
    output: output, error: Process::Redirect::Close)
  line = output.to_s.lines.find do |entry|
    entry.chomp.split("|", 2).last? == @name
  end
  line.try { |entry| "#{SESSION}:#{entry.chomp.split("|", 2).first}" }
end

private def shell_quote(value : String) : String
  "'" + value.gsub("'", "'\\''") + "'"
end
