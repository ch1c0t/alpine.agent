@@file : File? = nil

def self.attach(path : String) : Nil
  file = File.open(path, "a", 0o600)
  File.chmod(path, 0o600)
  previous = @@file
  @@file = file
  configure
  previous.try &.close
end

def self.detach : Nil
  previous = @@file
  @@file = nil
  configure
  previous.try &.close
end

def self.configure : Nil
  Configurator.configure(@@file)
end
