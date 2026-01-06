$ErrorActionPreference = 'Stop'
$installDir = "C:\vcpkg"

Write-Host "Uninstalling vcpkg..." -ForegroundColor Cyan

# Remove Visual Studio integration
if (Test-Path "$installDir\vcpkg.exe") {
    Write-Host "Removing Visual Studio integration..." -ForegroundColor Cyan
    try {
        Push-Location $installDir
        & ".\vcpkg.exe" integrate remove
        Pop-Location
        Write-Host "Visual Studio integration removed" -ForegroundColor Green
    }
    catch {
        Write-Warning "Failed to remove Visual Studio integration: $_"
        Pop-Location
    }
}

# Remove from PATH
Write-Host "Removing vcpkg from system PATH..." -ForegroundColor Cyan
$envPath = [Environment]::GetEnvironmentVariable('Path', 'Machine')
if ($envPath -like "*$installDir*") {
    $newPath = ($envPath -split ';' | Where-Object { $_ -ne $installDir }) -join ';'
    [Environment]::SetEnvironmentVariable('Path', $newPath, 'Machine')
    Write-Host "Removed from system PATH" -ForegroundColor Green
}

# Remove VCPKG_ROOT environment variable
Write-Host "Removing VCPKG_ROOT environment variable..." -ForegroundColor Cyan
[Environment]::SetEnvironmentVariable('VCPKG_ROOT', $null, 'Machine')

# Remove VCPKG_DEFAULT_TRIPLET environment variable
[Environment]::SetEnvironmentVariable('VCPKG_DEFAULT_TRIPLET', $null, 'Machine')

# Remove desktop shortcut
$shortcutPath = "$env:Public\Desktop\vcpkg.lnk"
if (Test-Path $shortcutPath) {
    Remove-Item -Path $shortcutPath -Force
    Write-Host "Removed desktop shortcut" -ForegroundColor Green
}

# Remove vcpkg directory
if (Test-Path $installDir) {
    Write-Host "Removing vcpkg from $installDir..." -ForegroundColor Cyan
    try {
        Remove-Item -Path $installDir -Recurse -Force
        Write-Host "vcpkg directory removed" -ForegroundColor Green
    }
    catch {
        Write-Warning "Failed to remove some files. You may need to manually delete: $installDir"
    }
}

Write-Host ""
Write-Host "vcpkg uninstalled successfully" -ForegroundColor Green