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

  def self.with_tmux(value : String?, &block : -> T) : T forall T
    previous = ENV["TMUX"]?
    if value
      ENV["TMUX"] = value
    else
      ENV.delete("TMUX")
    end
    yield
  ensure
    if previous
      ENV["TMUX"] = previous
    else
      ENV.delete("TMUX")
    end
  end
end
