# DisplayX installer: one command from a Windows PC on the same Wi-Fi as the TV.
#   powershell -ExecutionPolicy Bypass -File install.ps1 -Tv <tv ip>:<port>
# On the TV first: Settings > System > About > press Build 7 times; then Developer options > Wireless debugging: on.
#   Android TV 8 to 10 has no Wireless debugging: turn on USB debugging and Network debugging there, use <tv ip>:5555,
#   and choose "Always allow" when the TV asks.
# Four optional choices (wallpapers, name, weather, update notes), each showing its cost. Enter keeps each off, or as it
# already is on a TV that has DisplayX. Pass options or -Quiet to skip them.
# Update: run it again. Undo: add -Uninstall, or on the TV, Settings > Apps > DisplayX > Uninstall. Your previous Home comes back.
# -Sha256 <value from the release notes> makes the installer compare the app file with it and stop if they differ.
param(
    [Parameter(Mandatory = $true)][string]$Tv,       # the address under Wireless debugging, e.g. 192.168.1.50:41234
    [string]$PairCode = '',                          # from Wireless debugging > Pair device with pairing code
    [string]$PairAt = '',                            # the address shown on that pairing screen
    [string]$Wallpapers = '',                        # a folder of your photos; empty = DisplayX's photo set
    [string]$Name = '',
    [string]$Weather = '',                           # "lat,lon", e.g. 51.5,-0.1; empty = no weather, nothing online
    [ValidateSet('', 'yes', 'no')][string]$UpdateNotice = '',
    [string]$Package = 'tv.displayx.home',
    [string]$Repo = 'Vansh-Wason/DisplayX',          # where releases come from
    [string]$Adb = '',                               # adb to use; empty = on PATH, else Google's, downloaded once
    [string]$Apk = '',                               # your own build; empty = the newest release, downloaded each run
    [string]$Sha256 = '',                            # the app file's SHA-256 from the release notes: compared, and a difference stops the run
    [switch]$Quiet,                                  # no questions: use the options as given, else what the TV already has
    [switch]$Uninstall                               # remove DisplayX from the TV; photos stay
)
$ErrorActionPreference = 'Stop'
$here = $PSScriptRoot
$cls = 'com.gathin.tvhome'                           # the code's own package; class names don't change with the app ID
function Ask([string]$q, [string]$now) { if ($Quiet -or $now) { return $now } ; return (Read-Host $q).Trim() }
function Step([string]$t) { Write-Host "`n>> $t" -ForegroundColor Cyan }

# 1. adb: given, on PATH, here, or Google's official platform-tools (downloaded once into .\tools).
Step 'Finding adb'
if ($Adb) {   # an adb you named must be there: nothing is downloaded in its place
    if (-not (Test-Path -LiteralPath $Adb -PathType Leaf)) { throw "No adb at $Adb." }
    $Adb = (Resolve-Path -LiteralPath $Adb).Path
}
if (-not $Adb) { $Adb = (Get-Command adb -ErrorAction SilentlyContinue).Source }
if (-not $Adb) { $Adb = Join-Path $here 'tools\platform-tools\adb.exe' }
if (-not (Test-Path $Adb)) {
    $zip = Join-Path $env:TEMP 'platform-tools.zip'
    try { Invoke-WebRequest 'https://dl.google.com/android/repository/platform-tools-latest-windows.zip' -OutFile $zip }
    catch { throw "No adb on this PC, and Google's could not be downloaded: $($_.Exception.Message)" }
    Expand-Archive $zip (Join-Path $here 'tools') -Force
    Remove-Item $zip
}
# adb writes progress and harmless warnings on stderr, which 'Stop' would treat as failures when output is captured.
function Sh([string]$c) { $ErrorActionPreference = 'Continue'; & $Adb -s $Tv shell $c }
# The same, read as UTF-8 text. Windows PowerShell 5.1 reads a program's output in the console's code page, which turns
# a name or file name with a letter outside ASCII into other letters.
function ShText([string]$c) {
    $run = New-Object Diagnostics.ProcessStartInfo $Adb, "-s $Tv shell `"$($c.Replace('"', '\"'))`""
    $run.UseShellExecute = $false; $run.RedirectStandardOutput = $true; $run.StandardOutputEncoding = New-Object Text.UTF8Encoding $false
    $p = [Diagnostics.Process]::Start($run); $text = $p.StandardOutput.ReadToEnd(); $p.WaitForExit()
    return $text
}
# adb's own reason out of what it printed: the line that says Failure, else the last line.
function Reason($lines) { $hit = @($lines | Where-Object { "$_" -match 'Failure|failed|error' }); if ($hit) { return "$($hit[-1])" }; return "$($lines | Select-Object -Last 1)" }
# True once the TV lets this PC in. $said keeps adb's own words, which tell a wrong port from a TV that is off.
function Connect {
    $ErrorActionPreference = 'Continue'
    $answer = "$(& $Adb connect $Tv 2>&1)"
    $state = "$(& $Adb -s $Tv get-state 2>&1)".Trim()
    $script:said = "$answer $state"
    return $state -eq 'device'
}
function Why {
    if ($said -match 'unauthorized|failed to authenticate') { return "The TV has not allowed this PC. Choose 'Always allow' in the TV's 'Allow debugging?' box, then run this again." }
    if ($said -match 'refused|10061') { return "The TV is there, but nothing answers at $Tv. The port changes every time Wireless debugging is switched on: read the address again under Wireless debugging (not the one on the pairing screen). Android TV 8 to 10: Network debugging on, and <tv ip>:5555." }
    if ($said -match 'timed out|10060|No route|unreachable') { return "No answer from $Tv. Is the TV on, on the same Wi-Fi as this PC, and is the address right?" }
    if ($said -match 'offline') { return 'The TV shows as offline. Switch its debugging off and on again, then run this again.' }
    return "Can't reach the TV at $Tv. Same Wi-Fi? Wireless debugging still on? Its port changes each time it is switched on."
}
# The TV's switched-on accessibility services without ours; $null when the TV did not answer.
# An empty answer or "null" is an answer: none are on. Only a failed command is "did not answer".
function Services {
    $raw = "$(Sh 'settings get secure enabled_accessibility_services')".Trim()
    if ($LASTEXITCODE) { return $null }
    return , @(($raw -split ':') | Where-Object { $_ -and $_ -ne 'null' -and $_ -ne $helper })
}
function Pictures([string]$folder) { @(Get-ChildItem -LiteralPath $folder -File -Recurse -ErrorAction SilentlyContinue | Where-Object { $_.Extension -match '^\.(jpe?g|png|webp)$' }) }
function Push([string]$from, [string]$to) {
    $ErrorActionPreference = 'Continue'
    & $Adb -s $Tv push $from $to 2>&1 | Out-Null
    if ($LASTEXITCODE) { throw "Could not copy $from to the TV." }
}

# 2. Connect. Android TV 8 to 10 asks "Allow debugging?" on screen; Android 11 and later want a pairing code once.
if ($Tv -notmatch ':\d+$') { $Tv = "${Tv}:5555" }   # no port given: the fixed one of Android TV 8 to 10
Step "Connecting to $Tv"
$ok = Connect
if (-not $ok -and $said -match 'unauthorized|failed to authenticate') {
    Write-Host "The TV is asking 'Allow debugging?': choose 'Always allow' with the remote. Waiting up to a minute."
    for ($i = 0; $i -lt 30 -and -not $ok; $i++) { Start-Sleep 2; $ok = Connect }
}
if (-not $ok) {
    if ($said -match 'unauthorized|failed to authenticate|refused|10061|timed out|10060|No route|unreachable|offline') { throw (Why) }
    if ($Quiet -and -not ($PairAt -and $PairCode)) { throw 'Not paired yet: pass -PairAt and -PairCode, both shown on the TV under Wireless debugging > Pair device with pairing code.' }
    $PairAt = Ask 'Not paired yet. On the TV open Wireless debugging > Pair device with pairing code. Address shown there' $PairAt
    $PairCode = Ask 'Pairing code' $PairCode
    & { $ErrorActionPreference = 'Continue'; & $Adb pair $PairAt $PairCode 2>&1 | ForEach-Object { Write-Host "$_" } }
    if (-not (Connect)) { throw (Why) }
}
$dir = "/sdcard/Android/data/$Package/files"
$helper = "$Package/$cls.HomeKeyService"

# What the TV's DisplayX is set to; an empty object where it has nothing yet, $null when the TV did not answer.
function OldSettings {
    $raw = ShText "cat $dir/config.json 2>/dev/null; echo; echo displayx-end"
    if ($raw -notmatch 'displayx-end') { return $null }
    try { $was = $raw.Replace('displayx-end', '') | ConvertFrom-Json } catch { }
    if ($was) { return $was }; return New-Object PSObject
}
# The Homes the TV has switched on besides DisplayX. Android's own stand-ins (a blank FallbackHome, the setup wizard) are not one.
function OtherHomes {
    $raw = Sh 'cmd package query-activities --brief -a android.intent.action.MAIN -c android.intent.category.HOME'
    if (-not ($raw -match '/')) { throw 'The TV did not say which Homes it has, so nothing was removed. Run this again.' }
    return @($raw | ForEach-Object { "$_".Trim() } | Where-Object { $_ -match '^[\w.]+/[\w.$]+$' -and $_ -notmatch 'FallbackHome$|setupwraith/' -and ($_ -split '/')[0] -ne $Package }).Count
}
# Before DisplayX goes: a TV whose own Home was switched off would be left with none. That Home is switched on again, or nothing is removed.
function KeepAHome($was) {
    if (OtherHomes) { return }
    $off = @((Sh 'pm list packages -d') -replace '^package:', '' | ForEach-Object { "$_".Trim() })
    $known = @("$($was.stock_home_redirect)", 'com.google.android.apps.tv.launcherx', 'com.google.android.tvlauncher', 'com.google.android.leanbacklauncher', 'com.mitv.tvhome')
    foreach ($own in $known) {
        if ($own -notmatch '^[\w.]+$' -or $off -notcontains $own) { continue }
        Sh "pm enable $own" | Out-Null
        if (OtherHomes) { Write-Host "  The TV's own Home ($own) was switched off: it is on again."; return }
    }
    throw "DisplayX is the only Home switched on, and without it this TV would have none, so nothing was removed. Switch another Home on first: 'adb shell pm list packages -d' lists what is off, 'adb shell pm enable <package>' switches it on. Then run this again."
}

if ($Uninstall) {
    Step 'Removing DisplayX'
    KeepAHome (OldSettings)
    $others = Services   # Android drops our helper from the list by itself; this only makes sure, and keeps the others
    if ($null -ne $others) { Sh "settings put secure enabled_accessibility_services '$($others -join ':')'" }
    $said = & { $ErrorActionPreference = 'Continue'; & $Adb -s $Tv uninstall $Package 2>&1 }
    if ($LASTEXITCODE) { throw "The TV did not remove it (is DisplayX installed?): $(Reason $said)" }
    Write-Host "`nRemoved. The TV has its own Home back; the DisplayX settings and the Home-button helper are gone." -ForegroundColor Green
    Write-Host "Still on the TV, all harmless: the photos in Pictures/TV_Wallpapers; the TV's accessibility switch, left on; the TV's own Home app, left enabled if the installer enabled it; this PC in the TV's list of paired debugging devices."
    Write-Host 'When you are finished, turn debugging off on the TV.'
    return
}

# What a TV that already has DisplayX is set to, so that running this again changes nothing you do not change here.
$old = OldSettings
if ($null -eq $old) { Start-Sleep 2; $old = OldSettings }
if ($null -eq $old) { throw 'The TV did not answer when asked for its settings, and going on would lose them. Nothing was changed: run this again.' }
$onTv = 0
[void][int]::TryParse("$(Sh 'ls /sdcard/Pictures/TV_Wallpapers 2>/dev/null | grep -ciE ''\.(jpe?g|png|webp)$''')".Trim(), [ref]$onTv)

# 3. The app: the newest release, downloaded each run so that running the installer again updates. -Apk installs your own build.
function IsApk([string]$f) { $b = [IO.File]::ReadAllBytes($f); return ($b.Length -ge 102400 -and $b[0] -eq 0x50 -and $b[1] -eq 0x4B) }   # an APK is a zip: it starts with "PK"
function Sha([string]$f) { return (Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash.ToLower() }
$oldCopy = $false   # true when the newest release could not be had and the copy saved by an earlier run is installed instead
$apk = $Apk
if ($apk) {
    if (-not (Test-Path -LiteralPath $apk)) { throw "No APK at $apk." }
} else {
    Step 'Downloading the newest DisplayX'
    $apk = Join-Path $here 'apk\displayx-latest.apk'
    New-Item -ItemType Directory -Force (Split-Path $apk) | Out-Null
    if (Test-Path (Join-Path $here 'apk\displayx.apk')) { Write-Host 'apk\displayx.apk is not used any more: pass -Apk to install your own build.' -ForegroundColor Yellow }
    $why = ''   # why the newest release could not be used, if so
    try {
        Invoke-WebRequest "https://github.com/$Repo/releases/latest/download/displayx.apk" -OutFile "$apk.new"
        if (-not (IsApk "$apk.new")) { $why = "What came back is not the app ($((Get-Item -LiteralPath "$apk.new").Length) bytes, not an APK): a network sign-in page, or a broken release file." }
    } catch {
        $code = [int]$_.Exception.Response.StatusCode   # 0 when no answer came at all
        $why = if ($code -eq 404) { "GitHub answered 404: the newest release of $Repo has no file named displayx.apk. This is not a network problem." }
               elseif ($code) { "GitHub answered with error $code." }
               else { "Could not get the file from GitHub (no network, github.com blocked, or the connection broke): $($_.Exception.Message)" }
    }
    if ($why) {   # the copy saved by an earlier run is kept as it is, and used
        Remove-Item -LiteralPath "$apk.new" -ErrorAction SilentlyContinue
        if (-not (Test-Path $apk)) { throw "Could not download DisplayX. $why" }
        $oldCopy = $true
        Write-Host "$why`nInstalling the copy saved by an earlier run instead: it may be an older DisplayX." -ForegroundColor Yellow
    } else { Move-Item "$apk.new" $apk -Force }
    Write-Host "  SHA-256: $(Sha $apk)"
    Write-Host "  Compare it with the SHA-256 in the release notes: https://github.com/$Repo/releases/latest"
}
$Sha256 = $Sha256.Trim().ToLower()
if ($Sha256 -and (Sha $apk) -ne $Sha256) { throw "SHA-256 does not match: expected $Sha256, but $apk has $(Sha $apk). Nothing was installed." }

# 4. Four optional choices. Each says what it does and what it costs; Enter on the first keeps it off,
#    or as it is on a TV that already has DisplayX.
function Choose([string]$title, [string[]]$options) {
    if ($Quiet) { return 0 }
    Write-Host "`n$title" -ForegroundColor White
    $pick = 0
    $interactive = $true
    try { $null = [Console]::KeyAvailable } catch { $interactive = $false }
    if (-not $interactive) {   # no live console (an editor's terminal): numbers instead of arrows
        for ($i = 0; $i -lt $options.Count; $i++) { Write-Host "  $($i + 1). $($options[$i])" }
        $n = Read-Host "Choose 1-$($options.Count) (Enter = 1)"
        if ($n -match '^\d+$' -and [int]$n -ge 1 -and [int]$n -le $options.Count) { return [int]$n - 1 }
        return 0
    }
    $top = [Console]::CursorTop
    while ($true) {
        [Console]::SetCursorPosition(0, $top)
        for ($i = 0; $i -lt $options.Count; $i++) {
            $line = $(if ($i -eq $pick) { ' > ' } else { '   ' }) + $options[$i]
            Write-Host $line.PadRight([Console]::WindowWidth - 1) -ForegroundColor $(if ($i -eq $pick) { 'Cyan' } else { 'Gray' })
        }
        Write-Host '   (arrow keys, then Enter)'.PadRight([Console]::WindowWidth - 1) -ForegroundColor DarkGray
        $k = [Console]::ReadKey($true).Key
        if ($k -eq 'UpArrow') { $pick = ($pick + $options.Count - 1) % $options.Count }
        elseif ($k -eq 'DownArrow') { $pick = ($pick + 1) % $options.Count }
        elseif ($k -eq 'Enter') { return $pick }
    }
}

$addOurs = $false
if (-not $Wallpapers) {
    $opts = @('DisplayX wallpapers: five dark NASA photos, nothing to set up', 'My own photos: pick a folder on this PC')
    if ($onTv) { $opts = @("Keep the $onTv already on the TV", 'Add the DisplayX wallpapers: five dark NASA photos', 'Add my own photos: pick a folder on this PC') }
    $pick = $opts[(Choose 'Wallpapers' $opts)]
    if ($pick -like '*my own*') { $Wallpapers = Ask 'Folder of photos' '' } elseif ($pick -like '*DisplayX*') { $addOurs = $true }
}
# The folder is checked now, before anything is installed.
$pics = @()
while ($Wallpapers) {
    $Wallpapers = $Wallpapers.Trim().Trim('"', "'")   # "Copy as path" adds quotes
    if ($Wallpapers -like '~*') { $Wallpapers = $HOME + $Wallpapers.Substring(1) }
    $pics = Pictures $Wallpapers
    if ($pics.Count) { break }
    $none = "0 pictures (jpg, png, webp) found in $Wallpapers"
    if ($Quiet) { throw $none }
    Write-Host "  $none" -ForegroundColor Yellow
    $Wallpapers = (Read-Host 'Folder of photos (Enter = no photos of mine)').Trim()
}
if (-not $Wallpapers -and ($addOurs -or -not $onTv)) { $pics = Pictures (Join-Path $here 'wallpapers') }

if (-not $Name) {
    $had = "$($old.greeting_name)"
    $opts = @('No name: "Good evening."', 'Add a name: "Good evening, Sam."  (stays on the TV only)')
    if ($had) { $opts = @("Keep: $had", 'No name: "Good evening."', 'Another name') }
    $pick = $opts[(Choose 'Name in the greeting' $opts)]
    if ($pick -like 'Keep:*') { $Name = $had } elseif ($pick -like 'A*') { $Name = Ask 'Name' '' }
}

if (-not $Weather) {
    $had = "$($old.weather_location)"
    $opts = @(
        'Off: nothing goes online for weather',
        'On, find my city automatically: this PC asks ipwho.is once; the TV then checks open-meteo.com hourly (a few KB)',
        'On, I will type my city: looked up once on open-meteo.com; the TV then checks hourly (a few KB)')
    if ($had) { $opts = @("Keep: on, at $had") + $opts }
    $pick = $opts[(Choose 'Weather in the greeting  (without it, greetings follow the time of day)' $opts)]
    try {
        if ($pick -like 'Keep:*') { $Weather = $had }
        elseif ($pick -like 'On, find*') {
            $at = Invoke-RestMethod 'https://ipwho.is/?fields=success,city,latitude,longitude'
            if ($at.success) { $Weather = [string]::Format([cultureinfo]::InvariantCulture, '{0:0.0},{1:0.0}', $at.latitude, $at.longitude); Write-Host "  Found: $($at.city), rounded to about 10 km." }
        } elseif ($pick -like 'On, I will*') {
            $city = Ask 'City' ''
            $hit = (Invoke-RestMethod "https://geocoding-api.open-meteo.com/v1/search?count=1&name=$([uri]::EscapeDataString($city))").results | Select-Object -First 1
            if ($hit) { $Weather = [string]::Format([cultureinfo]::InvariantCulture, '{0:0.0},{1:0.0}', $hit.latitude, $hit.longitude); Write-Host "  Found: $($hit.name), $($hit.country)." }
        }
    } catch { Write-Host '  Could not look that up; weather stays off. You can run the installer again later.' -ForegroundColor Yellow }
}

$updateRepo = $Repo
if (-not $UpdateNotice) {
    $opts = @('Off: never checks', 'On: once a day the TV asks GitHub if there is a newer DisplayX (about 2 KB) and says so in the greeting. It never installs anything by itself')
    if ($old.update_repo) { $opts = @('Keep: on') + $opts }
    $pick = $opts[(Choose 'Update notes' $opts)]
    $UpdateNotice = if ($pick -like 'Off*') { 'no' } else { 'yes' }
    if ($pick -like 'Keep*') { $updateRepo = "$($old.update_repo)" }
}

# 5. Install.
Step 'Installing'
Write-Host '  Also switched on, so that the Home button opens DisplayX: its Home-button helper (an accessibility service) and notification access for it. -Uninstall removes both.'
$said = & { $ErrorActionPreference = 'Continue'; & $Adb -s $Tv install -r $apk 2>&1 }
if ($LASTEXITCODE -and "$said" -match 'INSTALL_FAILED_UPDATE_INCOMPATIBLE') {
    # Signed with another key than the copy on the TV: Android will not update in place. Its answers were read above; photos stay.
    Write-Host '  This DisplayX is signed with a different key than the one on the TV, so the old copy is removed first. Your photos and answers are kept.' -ForegroundColor Yellow
    KeepAHome $old
    & { $ErrorActionPreference = 'Continue'; & $Adb -s $Tv uninstall $Package 2>&1 | Out-Null }
    $said = & { $ErrorActionPreference = 'Continue'; & $Adb -s $Tv install -r $apk 2>&1 }
    if ($LASTEXITCODE) { throw "The old copy is off the TV, but the TV refused the new one: $(Reason $said). The TV's own Home and your photos are there. Run this again; it will ask for your name, weather and update notes again." }
}
if ($LASTEXITCODE) { throw "The TV refused the install: $(Reason $said)" }
Sh "pm grant $Package android.permission.READ_TV_LISTINGS; pm grant $Package android.permission.READ_MEDIA_IMAGES 2>/dev/null; pm grant $Package android.permission.READ_EXTERNAL_STORAGE 2>/dev/null; true"   # photos: 13+ / 8-12
Sh "am start -W -n $Package/$cls.MainActivity" | Out-Null

# 6. Wallpapers into the TV's Pictures/TV_Wallpapers, which is one flat folder: one picture per file name. A second photo
#    of the same name, or one whose name the TV already has, is left out and said so, never written over. A copy that
#    fails is named and the install goes on.
Step $(if ($pics.Count) { 'Adding wallpapers' } else { "Keeping the $onTv pictures already on the TV" })
Sh 'mkdir -p /sdcard/Pictures/TV_Wallpapers'
$have = @(); if ($pics.Count -and $onTv) { $have = @((ShText 'ls /sdcard/Pictures/TV_Wallpapers 2>/dev/null') -split "`r?`n") }
$sent = @(); $copied = 0; $same = 0; $failed = 0
foreach ($p in $pics) {
    if ($sent -contains $p.Name) { Write-Host "  Left out, same file name as another photo: $($p.FullName)" -ForegroundColor Yellow; continue }
    $sent += $p.Name
    if ($have -contains $p.Name) { $same++; continue }
    try { Push $p.FullName "/sdcard/Pictures/TV_Wallpapers/$($p.Name)" }
    catch { $failed++; Write-Host "  Could not copy: $($p.FullName)" -ForegroundColor Yellow; continue }
    $copied++
    # The name is percent-encoded for the address (a # or % would cut it short), which also keeps an apostrophe out of the TV's shell.
    $inAddress = [uri]::EscapeDataString($p.Name).Replace("'", '%27')
    Sh "am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE -d 'file:///sdcard/Pictures/TV_Wallpapers/$inAddress'" | Out-Null
}
if ($pics.Count) { Write-Host "  Copied $copied of $($pics.Count)." }
if ($same) { Write-Host "  $same already on the TV under the same file name: left as they are. To add yours as well, give it another name." }

# 7. The theme with your answers. Many TVs keep their own home for the Home button even after another is chosen
#    (Google TV, older Android TV, brand launchers): if so, the key helper sends Home on to DisplayX.
$theme = Get-Content -LiteralPath (Join-Path $here 'theme\config.json') -Raw -Encoding UTF8 | ConvertFrom-Json
if ($Name) { $theme | Add-Member greeting_name $Name -Force }
if ($Weather) { $theme | Add-Member weather_location $Weather -Force }
if ($UpdateNotice -eq 'yes') { $theme | Add-Member update_repo $updateRepo -Force }
Sh "cmd package set-home-activity --user 0 $Package/$cls.MainActivity" | Out-Null
$answers = "$((Sh 'cmd package resolve-activity --brief -c android.intent.category.HOME -a android.intent.action.MAIN') | Select-Object -Last 1)".Trim()
$stock = if ($answers -match '^[\w.]+/[\w.$]+$') { ($answers -split '/')[0] } else { '' }   # "No activity found" is not a package
if (-not $theme.stock_home_redirect -and $stock -and $stock -ne $Package -and $stock -ne 'android') {
    $theme | Add-Member stock_home_redirect $stock -Force
} elseif (-not $theme.stock_home_redirect -and "$($old.stock_home_redirect)" -match '^[\w.]+$') {
    $theme | Add-Member stock_home_redirect $old.stock_home_redirect -Force   # DisplayX answers now: the one found before stays
}
$lost = @($old.PSObject.Properties.Name | Where-Object { $_ -and $theme.PSObject.Properties.Name -notcontains $_ -and 'greeting_name', 'weather_location', 'update_repo', 'stock_home_redirect' -notcontains $_ })
if ($lost) { Write-Host "Set on the TV before, not carried over: $($lost -join ', '). To keep one, add it to theme\config.json and run this again." -ForegroundColor Yellow }
$tmp = Join-Path $env:TEMP "displayx-config-$PID.json"   # its own name: two TVs can be set up at once
[IO.File]::WriteAllText($tmp, ($theme | ConvertTo-Json -Depth 8), (New-Object Text.UTF8Encoding $false))   # UTF-8, no byte-order mark
Push $tmp /data/local/tmp/dx.json
Remove-Item $tmp
# Through the app itself, for a TV that keeps adb out of the app's folder; else copied there. Then the app is asked to read it back.
$at = "content://$Package.theme/config.json"; $back = "content read --uri $at 2>/dev/null | cmp -s - /data/local/tmp/dx.json"
$took = "$(Sh "mkdir -p $dir 2>/dev/null; content write --uri $at < /data/local/tmp/dx.json 2>/dev/null; $back || cp /data/local/tmp/dx.json $dir/config.json 2>/dev/null; $back && echo theme-ok")" -match 'theme-ok'
Sh "printf '%s' '$([guid]::NewGuid().ToString('N'))' > $dir/theme_revision 2>/dev/null; rm -f /data/local/tmp/dx.json"
Sh "am force-stop $Package"

# 8. The Home key helper, keeping every other accessibility service (TalkBack and others) as it was.
$others = Services
if ($null -eq $others) { Start-Sleep 2; $others = Services }
if ($null -eq $others) { throw "The TV did not say which accessibility services are on, so that list was left as it is. DisplayX is installed, but its Home-button helper is not on yet: run this again." }
Sh "cmd notification allow_listener $Package/$cls.GuardRevival"
Sh "settings put secure enabled_accessibility_services '$($others -join ':')'; sleep 1; settings put secure enabled_accessibility_services '$((@($others) + $helper) -join ':')'; settings put secure accessibility_enabled 1"
if ($theme.stock_home_redirect) { Sh "pm enable $($theme.stock_home_redirect)" | Out-Null }

# 9. Done: step away and press Home, as you would on the remote.
Sh 'am start -a android.settings.SETTINGS' | Out-Null
Start-Sleep 3
Sh 'input keyevent KEYCODE_HOME'
Start-Sleep 5
$front = "$((Sh 'dumpsys activity activities' | Select-String 'topResumedActivity|mResumedActivity' | Select-Object -First 1).Line)"
if (-not $took) { throw "DisplayX is installed, but this TV did not take its theme, so it shows a plain Home. Run this again; if it stays plain, tell us your TV's model: https://github.com/$Repo/issues" }
if ($front -match [regex]::Escape($Package)) { Write-Host "`nDone. DisplayX is your Home." -ForegroundColor Green }
else { Write-Host "`nInstalled. Press Home on the remote; if your old Home appears, press it once more." -ForegroundColor Yellow }
if ($oldCopy) { Write-Host 'This was NOT the newest DisplayX: the download failed (see above), so the copy saved by an earlier run was installed. Run this again later to update.' -ForegroundColor Yellow }
if ($failed) { Write-Host "$failed of the photos could not be copied (named above). Everything else is set up; run this again to try them again." -ForegroundColor Yellow }
Write-Host 'When you are finished, turn Wireless debugging (or Network debugging) off on the TV.'
