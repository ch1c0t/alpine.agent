@directory : String
getter private_key : String
getter public_key : String
getter fingerprint : String
include Generate
include PublicKey

def initialize(state_directory : String)
  @directory = File.join(File.expand_path(state_directory), "keys")
  Dir.mkdir_p(@directory)
  File.chmod(@directory, 0o700)
  ensure_private_key
  @private_key = File.read(private_path)
  @public_key = refresh_public_key
  @fingerprint = Digest::SHA256.hexdigest(@public_key)[0, 16]
end

private def private_path : String
  File.join(@directory, "agent.rsa")
end
