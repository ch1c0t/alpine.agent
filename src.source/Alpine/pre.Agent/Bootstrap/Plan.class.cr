record Step,
  command : String,
  timeout : Time::Span,
  verify_shared_cache : Bool

extend CacheSteps
extend SharedMount
extend ServiceSteps

def self.console_steps(cache_directory : String? = nil) : Array(Step)
  steps = [
    Step.new("setup-interfaces -ar", 120.seconds, false),
    Step.new("setup-apkrepos -1c", 120.seconds, false),
  ]
  append_cache_steps(steps, cache_directory)
  append_service_steps(steps)
  steps
end
