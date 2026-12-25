include ExecuteBuild
include Git
include Output
include PrepareSource
include StageSource
include ValidateSource

def install(&on_output : Symbol, String ->) : Nil
  Dir.mkdir_p(@directory)
  File.write(@log_path, "")
  File.chmod(@log_path, 0o600)
  prepare_source { |chunk| record(:stdout, chunk, &on_output) }
  stage_source
  execute_build(&on_output)
rescue error
  message = "Runtime probe installation failed: #{error}"
  record(:stderr, "#{message}\n", &on_output)
  raise "#{message}. Shared log: #{@log_path}"
end
