def initialize(
  @name : String,
  @repository : String,
  @revision : String,
  @target : String,
  @install_path : String,
  @branch : String = "main",
  @shards : Bool = false,
  packages : Array(String) = [] of String,
  @source_path : String? = nil,
  package_name : String? = nil
)
  @packages = packages.uniq.sort
  @package_name = package_name || name.gsub(".", "-")
  validate!
end
