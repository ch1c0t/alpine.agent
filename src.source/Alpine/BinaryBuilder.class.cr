CACHE_ROOT = "/mnt/shared/alpine/apk-cache/agent"
KEYRING = "/run/alpine-agent/keyring"
PRIVATE_KEY = "/run/alpine-agent/private/agent.rsa"
UNSIGNED_APK = "/run/alpine-agent/unsigned.apk"
BUILD_FORMAT = "3"
@binary : Binary
@package_cache : Alpine::PackageCache?
@key_fingerprint : String
@version : String
@work : String
@package_root : String
getter binary : Binary
include CacheVariables
include CacheCheck
include Dependencies
include Build
include BuildScript
include SourceCheckout
include Compile
include PackageVersion
include Store
include Install
include Initialize
include Commands
include SignatureCommand
