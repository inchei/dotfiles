function Link-File {
    param (
        [string]$source,
        [string]$target
    )

    if (Test-Path $target) {
        Remove-Item $target -Force -Recurse
    }

    New-Item -ItemType SymbolicLink -Path $target -Target $source
}

Link-File "$PSScriptRoot\.gitconfig" "$HOME\.gitconfig"
Link-File "$PSScriptRoot\powershell\Microsoft.PowerShell_profile.ps1" "$HOME\Documents\WindowsPowerShell\Microsoft.PowerShell_profile.ps1"
Link-File "$PSScriptRoot\powershell\Microsoft.PowerShell_profile.ps1" "$HOME\Documents\PowerShell\Microsoft.PowerShell_profile.ps1"
Link-File "$PSScriptRoot\autohotkey" "C:\ProgramData\Microsoft\Windows\Start Menu\Programs\StartUp\autohotkey"
Link-File "$PSScriptRoot\Rime" "$HOME\AppData\Roaming\Rime"

$url = "https://raw.githubusercontent.com/yokoffing/Betterfox/main/user.js"
$localPartFile = "$PSScriptRoot\Zen\user.part.js"
$outputFile = "$PSScriptRoot\Zen\user.js"
$userContentCssFile = "$PSScriptRoot\Zen\chrome\userContent.css"
$userChromeCssFile = "$PSScriptRoot\Zen\chrome\userChrome.css"

Write-Host "Downloading Betterfox..."
$downloaded = $false
if (Get-Command curl.exe -ErrorAction SilentlyContinue) {
    curl.exe -fsSL --max-time 60 -o "$outputFile" $url
    $downloaded = ($LASTEXITCODE -eq 0)
}
if (-not $downloaded) {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    try {
        Invoke-WebRequest -Uri $url -OutFile $outputFile -UseBasicParsing -ErrorAction Stop
        $downloaded = $true
    } catch {
        Write-Host "Download failed: $($_.Exception.Message)"
    }
}
if (-not $downloaded -or -not (Test-Path $outputFile) -or (Get-Item $outputFile).Length -lt 1000) {
    Write-Host "Failed to download Betterfox; aborting."
    exit 1
}

$userJsContent = Get-Content $outputFile
$localPartContent = Get-Content $localPartFile
$userJsContent + $localPartContent | Set-Content $outputFile
Write-Host "Generated $outputFile"

function Get-ZenProfileFolder {
    $zenRoot = "$HOME\AppData\Roaming\zen"

    foreach ($ini in @("$zenRoot\installs.ini", "$zenRoot\profiles.ini")) {
        if (-not (Test-Path $ini)) { continue }

        $match = Select-String -Path $ini -Pattern '^\s*Default=(Profiles[/\\].+)$' | Select-Object -Last 1
        if ($match) {
            $relative = $match.Matches[0].Groups[1].Value -replace '[\\/]', '\'
            $candidate = Join-Path $zenRoot $relative
            if (Test-Path $candidate) { return $candidate }
        }
    }

    $profilesDir = "$zenRoot\Profiles"
    if (-not (Test-Path $profilesDir)) { return $null }

    $candidate = Get-ChildItem -Path $profilesDir -Directory |
        Where-Object { Test-Path (Join-Path $_.FullName "prefs.js") } |
        Sort-Object LastWriteTime -Descending |
        Select-Object -First 1

    if ($candidate) { return $candidate.FullName }
    return $null
}

$profileFolder = Get-ZenProfileFolder
if (-not $profileFolder) {
    Write-Host "Failed to find Zen profile dir"
    exit
}
Write-Host "Found Zen profile dir: $profileFolder"

$chromeFolder = "$profileFolder\chrome"
if (-not (Test-Path $chromeFolder)) {
    New-Item -ItemType Directory -Path $chromeFolder | Out-Null
}

Copy-Item -Path $outputFile -Destination "$profileFolder\user.js" -Force
Copy-Item -Path $userContentCssFile -Destination "$chromeFolder\userContent.css" -Force
Copy-Item -Path $userChromeCssFile -Destination "$chromeFolder\userChrome.css" -Force
Write-Host "Installed user.js / userChrome.css / userContent.css into $profileFolder"
