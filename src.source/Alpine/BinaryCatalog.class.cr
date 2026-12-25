def self.all : Array(Binary)
  [
    ISOProvisioner::BINARY,
    RuntimeProbeInstaller::BINARY,
    CMDD::BINARY,
  ]
end

def self.fetch(name : String) : Binary
  name = "alpine-runtime-probe" if name == "runtime-probe"
  all.find { |binary| binary.name == name } ||
    raise ArgumentError.new("Unknown package: #{name}")
end
