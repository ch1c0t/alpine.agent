getter id : String
getter directory : String
getter metadata_path : String
getter bootstrap_log_path : String
getter agent_log_path : String
getter guest_console_directory : String
getter ocr_log_path : String
getter cmdd_build_log_path : String

extend StateDirectory
include Initialize
include MetadataFile
include BootstrapEvents
include ConsoleLog
include CMDDBuildLog
include Directories
