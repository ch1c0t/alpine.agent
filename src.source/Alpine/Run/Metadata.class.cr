@run_id : String
@host_pid : Int64
@started_at : Time
@finished_at : Time?
@status : String
@bootstrap_status : String
@bootstrap_error : String?
@iso_path : String?
@disk_paths : Array(String)
@error : String?

include Initialize
include BootSource
include Bootstrap
include Finish
include Serialization
