# Builds the signed Play Store bundle builds/android/rewind.aab with the upload key from
# tools/android_upload_key.ps1. The password is asked for each time and never written to disk:
# Godot reads it from environment variables that live only for this script.
# Raise version/code in export_presets.cfg (both Android presets) before every upload.
param([string]$Keystore = (Join-Path $HOME '.android-keys\rewind-upload.jks'))
$env:JAVA_HOME = [Environment]::GetEnvironmentVariable('JAVA_HOME', 'User')
$env:ANDROID_HOME = [Environment]::GetEnvironmentVariable('ANDROID_HOME', 'User')
$godot = 'C:\Users\chann\AppData\Local\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64_console.exe'
if (-not (Test-Path $Keystore)) { "No upload key at $Keystore. Run tools\android_upload_key.ps1 first."; exit 1 }
$secure = Read-Host 'Upload key password' -AsSecureString
$env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = $Keystore
$env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = 'rewind'
$env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = [Runtime.InteropServices.Marshal]::PtrToStringBSTR([Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure))
try {
	Set-Location (Split-Path $PSScriptRoot)
	New-Item -ItemType Directory -Force 'builds\android' | Out-Null
	& $godot --headless --path . --export-release 'Android AAB' 'builds/android/rewind.aab' *> 'builds\android\export_release.log'
	"exit code $LASTEXITCODE (log: builds\android\export_release.log)"
	Get-Item 'builds\android\rewind.aab' -ErrorAction SilentlyContinue
} finally {
	Remove-Item Env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD, Env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH, Env:GODOT_ANDROID_KEYSTORE_RELEASE_USER -ErrorAction SilentlyContinue
}
