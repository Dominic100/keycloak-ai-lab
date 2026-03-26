$defaultKcVersion = "26.5.6"

# fetch the latest version tag
Write-Host "Fetching latest Keycloak version..." -ForegroundColor Cyan
try {
    $kcVersion = (Invoke-RestMethod -Uri "https://api.github.com/repos/keycloak/keycloak/releases/latest" -ErrorAction Stop).tag_name
    Write-Host "Discovered latest Keycloak version: $kcVersion" -ForegroundColor Green
} catch {
    Write-Host "WARNING: Failed to fetch the latest Keycloak version. Defaulting to version $defaultKcVersion." -ForegroundColor Yellow
    $kcVersion = $defaultKcVersion
}

# define paths
$url = "https://github.com/keycloak/keycloak/releases/download/$kcVersion/keycloak-$kcVersion.zip"
$zipPath = "$env:TEMP\keycloak.zip"
$extractPath = "C:\Keycloak"
$expectedDir = "$extractPath\keycloak-$kcVersion"
$kcBinPath = "$expectedDir\bin"

# download Keycloak
Write-Host "Downloading Keycloak..." -ForegroundColor Cyan
try {
    Invoke-WebRequest -Uri $url -OutFile $zipPath -ErrorAction Stop
} catch {
    Write-Host "ERROR: Download Failed." -ForegroundColor Red
    exit
}

if (-Not (Test-Path $zipPath) -or (Get-Item $zipPath).Length -eq 0) {
    Write-Host "ERROR: Downlaoded file is empty or missing." -ForegroundColor Red
    exit
}

# extract
Write-Host "Extracting Keycloak to $extractPath..." -ForegroundColor Cyan
try {
    Expand-Archive -Path $zipPath -DestinationPath $extractPath -Force -ErrorAction Stop
} catch {
    Write-Host "ERROR: Extraction Failed. The downloaded file might be corrupted." -ForegroundColor Red
    Remove-Item $zipPath -Force -ErrorAction SilentlyContinue
    exit
}

if (-Not (Test-Path $expectedDir)) {
    Write-Host "ERROR: Extraction finished but the expected '$expectedDir' directory is missing." -ForegroundColor Red
    Remove-Item $zipPath -Force -ErrorAction SilentlyContinue
    exit
}

Write-Host "Extraction Successful." -ForegroundColor Green
Write-Host "Cleaning up the zip file..." -ForegroundColor Cyan
Remove-Item $zipPath -Force

Write-Host "Adding Keycloak to the Environment PATH..." -ForegroundColor Cyan
$userPath = [Environment]::GetEnvironmentVariable("Path", "User")
# .NET syntax because the changes should be permanent

if ($userPath -notmatch [regex]::Escape($kcBinPath)) {
    $newPath = $userPath + ";" + $kcBinPath
    [Environment]::SetEnvironmentVariable("Path", $newPath, "User")
    $env:Path += ";$kcBinPath"
    Write-Host "Successfully added to PATH! You can now run kc.bat from anywhere." -ForegroundColor Green
} else {
    Write-Host "Keycloak is already in your PATH. You can run kc.bat from anywhere." -ForegroundColor Yellow
}
