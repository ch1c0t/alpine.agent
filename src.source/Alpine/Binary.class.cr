@name : String
@package_name : String
@repository : String
@revision : String
@branch : String
@target : String
@install_path : String
@shards : Bool
@packages : Array(String)
@source_path : String?
getter name : String
getter package_name : String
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
include Compiler
include Initialize
