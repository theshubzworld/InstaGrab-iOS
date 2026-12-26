# Windows PowerShell 5.1 or PowerShell 7. Reuses Reword's local WSL distro and Swift toolchain.
[CmdletBinding()]
param([switch]$Install,[switch]$CheckOnly)
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$python = (Get-Command python.exe -ErrorAction Stop).Source
$verify = Join-Path $root 'Tests\verify.py'
& $python $verify
if ($LASTEXITCODE -ne 0) { throw 'InstaGrab source checks failed.' }
if ($CheckOnly) { return }
$wsl = Join-Path $env:SystemRoot 'System32\wsl.exe'
$linuxPath = '/root/.local/share/swiftly/toolchains/6.4.4/usr/bin:/root/.local/share/swiftly/bin:/root/.local/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin'
function Invoke-InstaGrabLinux {
    param([Parameter(Mandatory)][string[]]$Command)
    $arguments = @('-d','RewordUbuntu','-u','root','--cd',$root,'--exec','/usr/bin/env',"PATH=$linuxPath") + $Command
    & $wsl @arguments
    if ($LASTEXITCODE -ne 0) { throw "RewordUbuntu failed running $($Command[0]) (exit $LASTEXITCODE)." }
}
Invoke-InstaGrabLinux -Command @('/usr/bin/which','swiftc','xtool')
Invoke-InstaGrabLinux -Command @('swiftc','-swift-version','5','Sources/GrabCore/Media.swift','Sources/GrabCore/RapidAPI.swift','Sources/InstaGrabApp/TabHistory.swift','Tests/main.swift','-o','./core-checks')
Invoke-InstaGrabLinux -Command @('./core-checks')
$start = [DateTime]::UtcNow.AddSeconds(-2)
Invoke-InstaGrabLinux -Command @('xtool','dev','build','--ipa')
$ipa = Join-Path $root 'xtool\InstaGrabApp.ipa'
if (!(Test-Path -LiteralPath $ipa) -or (Get-Item -LiteralPath $ipa).LastWriteTimeUtc -lt $start) {
    throw 'xtool did not produce a fresh InstaGrabApp.ipa.'
}
& $python $verify $ipa
if ($LASTEXITCODE -ne 0) { throw 'IPA verification failed. The phone was not changed.' }
Write-Host "Verified package: $ipa" -ForegroundColor Green
if ($Install) {
    $route = (Invoke-InstaGrabLinux -Command @('ip','route','list','default')) -join ' '
    if ($route -notmatch 'via\s+(\d+\.\d+\.\d+\.\d+)') { throw 'Reword WSL relay gateway not found.' }
    $gateway = $Matches[1]
    Write-Host 'Using existing Reword USB relay. Keep the iPhone unlocked and connected.'
    Invoke-InstaGrabLinux -Command @("USBMUXD_SOCKET_ADDRESS=$($gateway):27015",'xtool','install','--usb','./xtool/InstaGrabApp.ipa')
}
