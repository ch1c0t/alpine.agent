include OCR
include Bootstrap
include Font

def initialize(@agent : Agent)
  @definition = TmuxREPL.define("alpine") do |repl|
    register_commands(repl)
  end
end

private def register_commands(repl) : Nil
  register_ocr(repl)
  register_bootstrap(repl)
  register_font(repl)
end
