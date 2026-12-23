@run : Run
@provisioner : ISOProvisioner

include Execution

def initialize(@run : Run, @provisioner : ISOProvisioner)
end
