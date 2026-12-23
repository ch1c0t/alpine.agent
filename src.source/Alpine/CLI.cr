def self.run(arguments : Array(String) = ARGV.dup) : Nil
  args = arguments.dup
  command = args.shift?

  case command
  when "boot"
    Act::Boot.new(args).run
  when "cmdd"
    Act::CMDD.new(args).run
  when "mkiso"
    Act::MKISO.new(args).run
  else
    STDERR.puts "Usage: alpine.agent boot | cmdd | mkiso [PATH]"
    STDERR.puts "       alpine.agent --help | --version"
    exit 1
  end
end
