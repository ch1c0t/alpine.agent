private def log_session(focus : Bool) : Nil
  if focus
    Log.info { "Alpine REPL started in session 'alpine'." }
  else
    Log.info do
      "Alpine REPL started in session 'alpine'; switch to it with: " +
        "tmux switch-client -t alpine"
    end
  end
end
