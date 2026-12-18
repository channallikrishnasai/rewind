# Creates REWIND's Play Store upload key, once. keytool asks for the password and your name.
# The key stays outside the repo; back it up (Play can reset a lost upload key, but it takes days).
$java = [Environment]::GetEnvironmentVariable('JAVA_HOME', 'User')
$dir = Join-Path $HOME '.android-keys'
$key = Join-Path $dir 'rewind-upload.jks'
if (Test-Path $key) { "Already exists: $key"; exit 1 }
New-Item -ItemType Directory -Force $dir | Out-Null
& "$java\bin\keytool.exe" -genkeypair -v -keystore $key -alias rewind -keyalg RSA -keysize 2048 -validity 10000
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
"Created $key (alias rewind). SHA-1 for the Play Games OAuth client:"
& "$java\bin\keytool.exe" -list -v -keystore $key -alias rewind | Select-String 'SHA1:'
