# Browser RAM & CPU test - runs everything automatically (~1 hour)
# Results are saved to Desktop\browser_results.csv
# Close all other programs before starting. Do not touch the laptop while it runs.

$Rounds   = 3
$TabLevels = @(1, 5, 10, 20)
$WaitSec  = 60
$Sites = @(
  "https://www.wikipedia.org","https://www.youtube.com","https://www.bbc.com","https://www.cnn.com",
  "https://www.amazon.com","https://www.reddit.com","https://github.com","https://stackoverflow.com",
  "https://www.nytimes.com","https://www.theguardian.com","https://weather.com","https://www.imdb.com",
  "https://www.ebay.com","https://www.booking.com","https://medium.com","https://www.microsoft.com",
  "https://www.apple.com","https://www.onet.pl","https://allegro.pl","https://www.wp.pl"
)

$Browsers = @(
  @{ Name="Chrome";  Exe="chrome";  Proc="chrome"  },
  @{ Name="Edge";    Exe="msedge";  Proc="msedge"  },
  @{ Name="Firefox"; Exe="firefox"; Proc="firefox" }
)

$Cores   = [Environment]::ProcessorCount
$OutFile = Join-Path ([Environment]::GetFolderPath("Desktop")) "browser_results.csv"
$Base    = Join-Path $env:TEMP "browser_test_profiles"
New-Item -ItemType Directory -Force -Path $Base | Out-Null
"Timestamp,Browser,Tabs,Run,Memory_MB,CPU_percent" | Out-File $OutFile -Encoding utf8

# Save system info for Table 1
$InfoFile = Join-Path ([Environment]::GetFolderPath("Desktop")) "system_info.txt"
$cs = Get-CimInstance Win32_ComputerSystem; $os = Get-CimInstance Win32_OperatingSystem
$cpuName = (Get-CimInstance Win32_Processor | Select-Object -First 1).Name
$ver = { param($p) try { (Get-Item $p -ErrorAction Stop).VersionInfo.ProductVersion } catch { "not found" } }
@(
 "Date: $(Get-Date -Format s)",
 "Model: $($cs.Manufacturer) $($cs.Model)",
 "CPU: $cpuName ($Cores logical cores)",
 "RAM: $([math]::Round($cs.TotalPhysicalMemory/1GB,1)) GB",
 "OS: $($os.Caption) $($os.Version)",
 "Chrome: $(& $ver "$env:ProgramFiles\Google\Chrome\Application\chrome.exe")",
 "Edge: $(& $ver "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe")",
 "Firefox: $(& $ver "$env:ProgramFiles\Mozilla Firefox\firefox.exe")"
) | Out-File $InfoFile -Encoding utf8

function Get-ProfileArgs($b) {
  $dir = Join-Path $Base $b.Name
  if ($b.Name -eq "Firefox") {
    if (-not (Test-Path $dir)) {
      New-Item -ItemType Directory -Force -Path $dir | Out-Null
      @'
user_pref("browser.aboutwelcome.enabled", false);
user_pref("datareporting.policy.dataSubmissionPolicyBypassNotification", true);
user_pref("browser.startup.homepage_override.mstone", "ignore");
user_pref("browser.shell.checkDefaultBrowser", false);
user_pref("browser.sessionstore.resume_from_crash", false);
user_pref("media.autoplay.default", 5);
'@ | Out-File (Join-Path $dir "user.js") -Encoding ascii
    }
    return @("-profile", "`"$dir`"", "-no-remote")
  }
  return @("--user-data-dir=`"$dir`"", "--no-first-run", "--no-default-browser-check",
           "--autoplay-policy=user-gesture-required")
}

function Stop-Browser($b) {
  Get-Process -Name $b.Proc -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
  Start-Sleep -Seconds 15
}

function Measure-Browser($b) {
  $pattern = "^" + $b.Proc + "(#\d+)?$"
  $mem = 0; $cpu = @()
  for ($i = 0; $i -lt 3; $i++) {
    $rows = Get-CimInstance Win32_PerfFormattedData_PerfProc_Process | Where-Object { $_.Name -match $pattern }
    $mem += ($rows | Measure-Object WorkingSetPrivate -Sum).Sum
    $cpu += (($rows | Measure-Object PercentProcessorTime -Sum).Sum / $Cores)
    if ($i -lt 2) { Start-Sleep -Seconds 10 }
  }
  $memMB = [math]::Round(($mem / 3) / 1MB, 0)
  $cpuAvg = [math]::Round((($cpu | Measure-Object -Average).Average), 1)
  return @($memMB, $cpuAvg)
}

# Warm-up: first launch of each browser (creates profile, not measured)
foreach ($b in $Browsers) {
  Write-Host "Warm-up: $($b.Name)"
  Start-Process $b.Exe -ArgumentList ((Get-ProfileArgs $b) + "about:blank")
  Start-Sleep -Seconds 20
  Stop-Browser $b
}

for ($run = 1; $run -le $Rounds; $run++) {
  foreach ($b in $Browsers) {
    foreach ($tabs in $TabLevels) {
      Write-Host "Round $run | $($b.Name) | $tabs tab(s) ..."
      if ($tabs -eq 1) { $urls = @("about:blank") } else { $urls = $Sites[0..($tabs-1)] }
      Start-Process $b.Exe -ArgumentList ((Get-ProfileArgs $b) + $urls)
      Start-Sleep -Seconds $WaitSec
      $r = Measure-Browser $b
      "$(Get-Date -Format s),$($b.Name),$tabs,$run,$($r[0]),$($r[1])" | Out-File $OutFile -Append -Encoding utf8
      Write-Host "   Memory: $($r[0]) MB   CPU: $($r[1]) %"
      Stop-Browser $b
    }
  }
}

Write-Host ""
Write-Host "DONE. Results saved to: $OutFile"
Read-Host "Press Enter to close"
