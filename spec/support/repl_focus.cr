module SpecSupport
  def self.with_repl_focus(value : String?, &block : -> T) : T forall T
    previous = ENV[Alpine::REPL::FOCUS_ENV]?
    if value
      ENV[Alpine::REPL::FOCUS_ENV] = value
    else
      ENV.delete(Alpine::REPL::FOCUS_ENV)
    end
    yield
  ensure
    if previous
      ENV[Alpine::REPL::FOCUS_ENV] = previous
    else
      ENV.delete(Alpine::REPL::FOCUS_ENV)
    end
  end
end
