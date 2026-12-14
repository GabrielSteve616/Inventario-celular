$ErrorActionPreference = 'Stop'
$toolchain = 'C:\Walkman-tools'
$flutter = Join-Path $toolchain 'flutter\bin\flutter.bat'
$jdk = Get-ChildItem (Join-Path $toolchain 'java') -Directory -Filter 'jdk-17*' | Select-Object -First 1
if (-not $jdk) { throw 'JDK 17 não encontrado em C:\Walkman-tools\java.' }
$env:JAVA_HOME = $jdk.FullName
$sdk = Join-Path $toolchain 'android-sdk'
if (-not (Test-Path $sdk)) { $sdk = Join-Path $env:LOCALAPPDATA 'Android\Sdk' }
$env:ANDROID_HOME = $sdk
$env:ANDROID_SDK_ROOT = $sdk
Push-Location $PSScriptRoot
try {
    & $flutter pub get
    if ($LASTEXITCODE -ne 0) { throw 'Falha ao resolver dependências.' }
    & $flutter analyze
    if ($LASTEXITCODE -ne 0) { throw 'Análise estática falhou.' }
    & $flutter test
    if ($LASTEXITCODE -ne 0) { throw 'Testes falharam.' }
    & $flutter build apk --release
    if ($LASTEXITCODE -ne 0) { throw 'Compilação falhou.' }
    Copy-Item -LiteralPath 'build\app\outputs\flutter-apk\app-release.apk' -Destination 'Maleta.apk'
    Get-FileHash -Algorithm SHA256 -LiteralPath 'Maleta.apk'
} finally {
    Pop-Location
}
