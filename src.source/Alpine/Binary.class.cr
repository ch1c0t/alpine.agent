@name : String
@repository : String
@revision : String
@target : String
@install_path : String
@shards : Bool
@packages : Array(String)

getter name : String
getter repository : String
getter revision : String
getter target : String
getter install_path : String
getter shards : Bool
getter packages : Array(String)

def initialize(
  @name : String,
  @repository : String,
  @revision : String,
  @target : String,
  @install_path : String,
  @shards : Bool = false,
  packages : Array(String) = [] of String
)
  @packages = packages.uniq.sort
  validate!
end

def fingerprint : String
  definition = [
    "format=1",
    name,
    repository,
    revision,
    target,
    install_path,
    "shards=#{shards}",
    "packages=#{packages.join(",")}",
    "flags=--release --static --no-debug",
  ].join("\n")
  Digest::SHA256.hexdigest(definition)
end

private def validate! : Nil
  raise ArgumentError.new("invalid binary name") unless
    name.matches?(/\A[a-z0-9][a-z0-9.-]*\z/)
  raise ArgumentError.new("invalid source repository") unless
    repository.matches?(/\Ahttps:\/\/[A-Za-z0-9._\/:+-]+\z/)
  raise ArgumentError.new("source revision must be a full commit SHA") unless
    revision.matches?(/\A[0-9a-f]{40}\z/)
  raise ArgumentError.new("invalid Crystal target path") unless
    target.matches?(/\Asrc\/[A-Za-z0-9._\/-]+\.cr\z/) &&
      !target.includes?("..")
  raise ArgumentError.new("invalid binary installation path") unless
    install_path.starts_with?("/usr/local/bin/") &&
      File.basename(install_path) == name
  packages.each do |package|
    unless package.matches?(/\A[a-z0-9][a-z0-9-]*\z/)
      raise ArgumentError.new("invalid APK package: #{package.inspect}")
    end
  end
end
