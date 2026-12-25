def self.all : Array(Binary)
  [
    ISOProvisioner::BINARY,
    RuntimeProbeInstaller::BINARY,
    CMDD::BINARY,
  ]
end

def self.fetch(name : String) : Binary
  all.find { |binary| binary.name == name } ||
    raise ArgumentError.new("Unknown binary: #{name}")
end
