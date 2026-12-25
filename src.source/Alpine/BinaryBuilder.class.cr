KEY_ROOT = "/run/alpine-agent"
CACHE_ROOT = "/mnt/shared/alpine/apk-cache/agent"
KEYRING = "#{KEY_ROOT}/keyring"
INSTALL_KEYRING = "#{KEY_ROOT}/install-keyring"
PRIVATE_KEY = "#{KEY_ROOT}/private/agent.rsa"
SIGNED_APK = "#{KEY_ROOT}/signed.apk"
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
include StagePackage
include Store
include Install
include Initialize
include Commands
include SignatureCommand
