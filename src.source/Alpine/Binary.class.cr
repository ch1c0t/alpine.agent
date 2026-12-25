@name : String
@repository : String
@revision : String
@branch : String
@target : String
@install_path : String
@shards : Bool
@packages : Array(String)
@source_path : String?
getter name : String
getter repository : String
getter revision : String
getter branch : String
getter target : String
getter install_path : String
getter shards : Bool
getter packages : Array(String)
getter source_path : String?
include Fingerprint
include Validate

def rust? : Bool
  target.ends_with?(".rs")
end

def compiler_name : String
  rust? ? "rustc" : "crystal"
end

def initialize(
  @name : String,
  @repository : String,
  @revision : String,
  @target : String,
  @install_path : String,
  @branch : String = "main",
  @shards : Bool = false,
  packages : Array(String) = [] of String,
  @source_path : String? = nil
)
  @packages = packages.uniq.sort
  validate!
end
