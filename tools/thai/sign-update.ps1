# Sign only trusted workflow artifacts from this fork. Run from PowerShell 7.
param(
    [Parameter(Mandatory)][string]$InputDirectory,
    [Parameter(Mandatory)][string]$OutputDirectory,
    [string]$KeyStore = "$HOME/.android/debug.keystore",
    [string]$Sdk = "$env:LOCALAPPDATA/Android/Sdk"
)
$ErrorActionPreference = 'Stop'
$expected = 'fa822766c2d3d27eddcf84c4b1f0580ed4ecdb81b03023232a82f839d8fef56e'
$tools = Get-ChildItem "$Sdk/build-tools" -Directory |
    Where-Object { $_.Name -match '^\d+\.\d+\.\d+$' } |
    Sort-Object { [version]$_.Name } -Descending | Select-Object -First 1
if (!$tools -or !(Test-Path -LiteralPath $KeyStore -PathType Leaf)) { throw "Missing Android SDK or original keystore" }
$signer = Join-Path $tools.FullName 'apksigner.bat'
$align = Join-Path $tools.FullName 'zipalign.exe'
$aapt = Join-Path $tools.FullName 'aapt.exe'
$certificate = & keytool -exportcert -rfc -alias androiddebugkey -keystore $KeyStore -storepass android
if ($LASTEXITCODE) { throw 'Cannot read signing certificate' }
$der = [Convert]::FromBase64String((($certificate -notmatch '^-----') -join ''))
$fingerprint = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($der))
if ($fingerprint -ne $expected) { throw 'Keystore does not match the installed Thai release' }
$source = (Resolve-Path -LiteralPath $InputDirectory).Path
if (Test-Path -LiteralPath $OutputDirectory) { throw 'Use a fresh output directory' }
$inputs = foreach ($arch in 'arm64','arm32') {
    $name = "koreader-thai-android-$arch"
    $file = Join-Path $source "$name-unsigned/$name.apk.unsigned"
    $info = & $aapt dump badging $file
    if ($LASTEXITCODE -or $info[0] -notmatch "^package: name='org\.koreader\.launcher' versionCode='(\d+)' versionName='(v\d+\.\d+\.\d+-thai\.\d+)'") { throw "Unexpected package for $arch" }
    $code = $Matches[1]
    $version = $Matches[2]
    $abi = if ($arch -eq 'arm64') { 'arm64-v8a' } else { 'armeabi-v7a' }
    if (!($info -match "^native-code: '$abi'\s*$")) { throw "Wrong architecture for $arch" }
    & $align -c -p 4 $file
    if ($LASTEXITCODE) { throw "Unaligned input for $arch" }
    [pscustomobject]@{ Path=$file; Version=$version; Code=[int]$code; Arch=$arch }
}
if ($inputs.Count -ne 2 -or $inputs[0].Version -ne $inputs[1].Version -or
        $inputs[0].Code -ne $inputs[1].Code+1) { throw 'Mismatched APK pair' }
$dest = (New-Item -ItemType Directory -Path $OutputDirectory).FullName
$sums = foreach ($item in $inputs) {
    $leaf = "koreader-thai-$($item.Version)-$($item.Arch)-update.apk"
    $target = Join-Path $dest $leaf
    & $signer sign --ks $KeyStore --ks-key-alias androiddebugkey --ks-pass pass:android --key-pass pass:android `
        --v1-signing-enabled true --v2-signing-enabled true --v3-signing-enabled true --v4-signing-enabled false `
        --out $target $item.Path
    if ($LASTEXITCODE) { throw 'Signing failed' }
    $report = & $signer verify --print-certs --verbose $target
    if ($LASTEXITCODE -or !($report -match "^Signer #1 certificate SHA-256 digest: $expected$") -or
        ($report -match '^Verified using v[123] .*: true$').Count -ne 3) { throw 'Signature verification failed' }
    & $align -c -p 4 $target
    if ($LASTEXITCODE) { throw 'Signed package alignment failed' }
    "$((Get-FileHash $target).Hash.ToLowerInvariant())  $leaf"
}
$sums | Set-Content -LiteralPath (Join-Path $dest 'SHA256SUMS.txt') -Encoding ascii
$sums
