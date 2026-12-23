@run : Run
@provisioner : ISOProvisioner

include Execution
include Copy
include Log

def initialize(@run : Run, @provisioner : ISOProvisioner)
end
