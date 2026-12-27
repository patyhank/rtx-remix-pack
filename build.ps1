# Builds dist/RTX-Remix-26.3-Prism.zip, an instance Prism Launcher imports directly.
# game/ holds the locked versions and the patch. They belong to the one-click launcher, so when
# its source is beside this folder they are refreshed from there and both install the same thing.
param([string]$Launcher = (Join-Path $PSScriptRoot '..\launcher'))
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$utf8 = New-Object Text.UTF8Encoding $false
function Write-Text($path, $text) { [IO.File]::WriteAllText($path, $text, $utf8) }

$gameDir = Join-Path $PSScriptRoot 'game'
$source = Join-Path $Launcher 'internal\game'
if (Test-Path $source) {
    if (Test-Path $gameDir) { Remove-Item -Recurse -Force $gameDir }
    New-Item -ItemType Directory $gameDir | Out-Null
    Copy-Item (Join-Path $source 'pack.lock.json') $gameDir
    Copy-Item -Recurse (Join-Path $source 'rtxpatch') $gameDir
}
$lock = Get-Content -Raw -Encoding UTF8 (Join-Path $gameDir 'pack.lock.json') | ConvertFrom-Json
$patch = Get-Content -Raw -Encoding UTF8 (Join-Path $gameDir 'rtxpatch\patch.json') | ConvertFrom-Json
$patchRoot = Join-Path $gameDir 'rtxpatch\files'

$build = Join-Path $PSScriptRoot 'build'
$dist = Join-Path $PSScriptRoot 'dist'
$lib = Join-Path $PSScriptRoot 'lib'
if (Test-Path $build) { Remove-Item -Recurse -Force $build }
$classes = Join-Path $build 'classes'
$inst = Join-Path $build 'instance'
New-Item -ItemType Directory -Force $classes, $inst, $dist, $lib, (Join-Path $inst 'minecraft') | Out-Null

# The art pack is a 7z. commons-compress 1.25 is the last one without further dependencies.
$jars = @(
    @{ url = 'https://repo1.maven.org/maven2/org/apache/commons/commons-compress/1.25.0/commons-compress-1.25.0.jar'; name = 'commons-compress-1.25.0.jar' }
    @{ url = 'https://repo1.maven.org/maven2/org/tukaani/xz/1.10/xz-1.10.jar'; name = 'xz-1.10.jar' }
)
foreach ($j in $jars) {
    $f = Join-Path $lib $j.name
    if (-not (Test-Path $f)) {
        Invoke-WebRequest $j.url -OutFile $f
        $sha1 = (Invoke-RestMethod ($j.url + '.sha1')).Trim().Substring(0, 40)
        if ((Get-FileHash $f -Algorithm SHA1).Hash -ne $sha1) { Remove-Item $f; throw "$($j.name): SHA-1 mismatch" }
    }
    Push-Location $classes
    try { jar -xf $f; if ($LASTEXITCODE) { throw 'jar -xf failed' } } finally { Pop-Location }
    foreach ($n in 'LICENSE.txt', 'NOTICE.txt') {
        $m = Join-Path $classes "META-INF\$n"
        if (Test-Path $m) { Move-Item $m (Join-Path $classes "META-INF\$($j.name)-$n") }
    }
}
Get-ChildItem $classes -Recurse -Filter module-info.class | Remove-Item

$cp = ($jars | ForEach-Object { Join-Path $lib $_.name }) -join ';'
javac --release 21 -encoding UTF-8 -cp $cp -d $classes (Join-Path $PSScriptRoot 'src\Setup.java')
if ($LASTEXITCODE) { throw 'javac failed' }

$p = [Collections.Generic.List[string]]::new()
$i = 0
foreach ($m in $lock.mods) {
    $p.Add("mod.$i.name=$($m.path)"); $p.Add("mod.$i.url=$($m.url)"); $p.Add("mod.$i.algorithm=SHA-512")
    $p.Add("mod.$i.hash=$($m.sha512)"); $p.Add("mod.$i.size=$($m.size)")
    $i++
}
$p.Add("mods=$i")
foreach ($k in 'rtx', 'art') {
    $r = $lock.$k
    $p.Add("$k.name=$($r.path)"); $p.Add("$k.url=$($r.url)"); $p.Add("$k.algorithm=SHA-256")
    $p.Add("$k.hash=$($r.sha256)"); $p.Add("$k.size=$($r.size)")
}
# Copies a patch tree into the installer jar and returns its entry names and id lines.
function Add-Patch($root, $folder) {
    foreach ($f in Get-ChildItem $root -Recurse -File | Sort-Object FullName) {
        $n = $f.FullName.Substring($root.Length + 1).Replace('\', '/')
        $t = Join-Path $classes "$folder\$n"
        New-Item -ItemType Directory -Force (Split-Path $t) | Out-Null
        Copy-Item -LiteralPath $f.FullName $t
        [pscustomobject]@{ name = $n; id = "$n $((Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash)" }
    }
}
function Get-PatchId($files) {
    $sha = [Security.Cryptography.SHA256]::Create()
    -join ($sha.ComputeHash($utf8.GetBytes(($files.id) -join "`n")) | Select-Object -First 4 | ForEach-Object { $_.ToString('x2') })
}
$jarName = Split-Path $lock.rtx.entry -Leaf
$files = @()
if ($patch.sha256 -eq $lock.rtx.sha256) { $files = @(Add-Patch $patchRoot 'patch') }
# Windows 10 gets one more tree on top, whatever the release.
$files10 = @(Add-Patch (Join-Path $gameDir 'rtxpatch\windows10') 'windows10')
$p.Add("rtx.entry=$($lock.rtx.entry)")
$p.Add("rtx.files=$($files.name -join '|')")
$p.Add("rtx.windows10.files=$($files10.name -join '|')")
$patchId = if ($files) { Get-PatchId $files } else { 'none' }
$patchId10 = Get-PatchId ($files + $files10)
$p.Add("rtx.jar=$(if ($files) { $jarName -replace '\.jar$', "+$($patch.name)-$patchId.jar" } else { $jarName })")
$p.Add("rtx.patch=$patchId")
$p.Add("rtx.windows10.jar=$($jarName -replace '\.jar$', "+$($patch.name)-$patchId10-win10.jar")")
$p.Add("rtx.windows10.patch=$patchId10")
Write-Text (Join-Path $classes 'pack.properties') ($p -join "`n")

$setup = Join-Path $inst 'remix-setup.jar'
jar --create --file $setup --main-class Setup -C $classes .
if ($LASTEXITCODE) { throw 'jar failed' }

$components = @(
    @{ uid = 'net.minecraft'; version = $lock.minecraft; important = $true }
    @{ uid = 'net.fabricmc.intermediary'; version = $lock.minecraft; dependencyOnly = $true }
    @{ uid = 'net.fabricmc.fabric-loader'; version = $lock.loader }
)
Write-Text (Join-Path $inst 'mmc-pack.json') (@{ formatVersion = 1; components = $components } | ConvertTo-Json -Depth 5)
$cfg = (Get-Content -Raw -Encoding UTF8 (Join-Path $PSScriptRoot 'instance.cfg')).Replace('@VERSION@', "$($lock.minecraft)").Replace('@RTX@', $lock.rtx.version)
Write-Text (Join-Path $inst 'instance.cfg') $cfg
Copy-Item (Join-Path $PSScriptRoot 'options.txt') (Join-Path $inst 'minecraft\options.txt')
Copy-Item (Join-Path $gameDir 'rtxpatch\LICENSE') (Join-Path $inst 'LICENSE-RTXRemix-patch.txt')
$icon = Join-Path $PSScriptRoot 'rtxremix.png'
if (Test-Path $icon) { Copy-Item $icon $inst }

$zip = Join-Path $dist "RTX-Remix-$($lock.minecraft)-Prism.zip"
if (Test-Path $zip) { Remove-Item $zip }
jar --create --no-manifest --file $zip -C $inst .
if ($LASTEXITCODE) { throw 'zip failed' }
Get-FileHash $zip -Algorithm SHA256 | Format-List Path, Hash
Write-Output "$((Get-Item $zip).Length) bytes, RTX Remix $($lock.rtx.version), patch $patchId ($($files.Count) files), Windows 10 patch $patchId10"
