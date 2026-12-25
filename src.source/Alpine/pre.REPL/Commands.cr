include OCR
include Bootstrap
include Font
include ISO
include ISOValidation
include ISOBuild
include DefaultISOBuild
include Binary
include PackageManagement

def initialize(
  @agent : Agent,
  @install_cmdd : Bool = false,
  @commands_file : String? = nil,
  @mkiso_request : MKISORequest? = nil
)
  @definition = TmuxREPL.define("alpine") do |repl|
    register_commands(repl)
  end
end

private def register_commands(repl) : Nil
  register_ocr(repl)
  register_bootstrap(repl)
  register_font(repl)
  register_iso(repl)
  register_binary(repl)
  register_package_management(repl)
end
