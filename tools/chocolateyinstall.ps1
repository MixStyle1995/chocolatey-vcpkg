$ErrorActionPreference = 'Stop'
$toolsDir = "$(Split-Path -parent $MyInvocation.MyCommand.Definition)"
$installDir = "C:\vcpkg"

# Check if git is installed
Write-Host "Checking for Git installation..." -ForegroundColor Cyan
try {
    $gitVersion = git --version 2>&1
    Write-Host "Git found: $gitVersion" -ForegroundColor Green
}
catch {
    throw "Git is not installed or not in PATH. Please install Git first: https://git-scm.com/download/win"
}

Write-Host "Installing vcpkg..." -ForegroundColor Cyan

# Clone vcpkg repository
if (Test-Path $installDir) {
    Write-Host "vcpkg already exists at $installDir. Updating..." -ForegroundColor Yellow
    try {
        Push-Location $installDir
        git pull 2>&1 | Write-Host
        Pop-Location
    }
    catch {
        Write-Warning "Failed to update vcpkg: $_"
        Pop-Location
    }
} else {
    Write-Host "Cloning vcpkg to $installDir..."
    try {
        # Use Start-Process to handle git clone properly
        $process = Start-Process -FilePath "git" -ArgumentList "clone https://github.com/microsoft/vcpkg.git `"$installDir`"" -NoNewWindow -Wait -PassThru
        if ($process.ExitCode -ne 0) {
            throw "Git clone failed with exit code $($process.ExitCode)"
        }
        Write-Host "vcpkg cloned successfully" -ForegroundColor Green
    }
    catch {
        throw "Failed to clone vcpkg: $_"
    }
}

# Bootstrap vcpkg
Write-Host "Running bootstrap-vcpkg.bat..." -ForegroundColor Cyan
Push-Location $installDir

if (Test-Path ".\bootstrap-vcpkg.bat") {
    try {
        $process = Start-Process -FilePath "cmd.exe" -ArgumentList "/c bootstrap-vcpkg.bat" -NoNewWindow -Wait -PassThru
        if ($process.ExitCode -ne 0) {
            throw "bootstrap-vcpkg.bat failed with exit code $($process.ExitCode)"
        }
        Write-Host "vcpkg bootstrapped successfully" -ForegroundColor Green
    }
    catch {
        Write-Error "Failed to bootstrap vcpkg: $_"
        Pop-Location
        throw
    }
} else {
    Write-Error "bootstrap-vcpkg.bat not found in $installDir"
    Pop-Location
    throw
}

Pop-Location

# Verify vcpkg.exe exists
if (-not (Test-Path "$installDir\vcpkg.exe")) {
    throw "vcpkg.exe not found after bootstrap. Installation may have failed."
}

Write-Host "vcpkg.exe created successfully" -ForegroundColor Green

# Add to PATH
Write-Host "Adding vcpkg to system PATH..." -ForegroundColor Cyan
$envPath = [Environment]::GetEnvironmentVariable('Path', 'Machine')
if ($envPath -notlike "*$installDir*") {
    [Environment]::SetEnvironmentVariable('Path', "$envPath;$installDir", 'Machine')
    $env:Path = "$env:Path;$installDir"
    Write-Host "Added vcpkg to system PATH" -ForegroundColor Green
} else {
    Write-Host "vcpkg already in PATH" -ForegroundColor Yellow
}

# Set VCPKG_ROOT environment variable
Write-Host "Setting VCPKG_ROOT environment variable..." -ForegroundColor Cyan
[Environment]::SetEnvironmentVariable('VCPKG_ROOT', $installDir, 'Machine')
$env:VCPKG_ROOT = $installDir
Write-Host "VCPKG_ROOT set to $installDir" -ForegroundColor Green

# Auto integrate with Visual Studio
Write-Host "Integrating vcpkg with Visual Studio..." -ForegroundColor Cyan
try {
    Push-Location $installDir
    $process = Start-Process -FilePath ".\vcpkg.exe" -ArgumentList "integrate install" -NoNewWindow -Wait -PassThru
    if ($process.ExitCode -eq 0) {
        Write-Host "Successfully integrated with Visual Studio" -ForegroundColor Green
    } else {
        Write-Warning "vcpkg integrate install returned exit code $($process.ExitCode)"
    }
    Pop-Location
}
catch {
    Write-Warning "Failed to integrate with Visual Studio: $_"
    Pop-Location
}

# Set default triplet to x64-windows
Write-Host "Configuring default triplet..." -ForegroundColor Cyan
$vcpkgConfigPath = Join-Path $installDir "triplets\community"
if (-not (Test-Path $vcpkgConfigPath)) {
    New-Item -ItemType Directory -Path $vcpkgConfigPath -Force | Out-Null
}

# Create vcpkg configuration file
$vcpkgConfig = @"
set(VCPKG_TARGET_ARCHITECTURE x64)
set(VCPKG_CRT_LINKAGE dynamic)
set(VCPKG_LIBRARY_LINKAGE static)
"@

$configFile = Join-Path $installDir "triplets\x64-windows-static.cmake"
Set-Content -Path $configFile -Value $vcpkgConfig -Encoding UTF8
Write-Host "Created custom triplet: x64-windows-static" -ForegroundColor Green

# Set default triplet environment variable
[Environment]::SetEnvironmentVariable('VCPKG_DEFAULT_TRIPLET', 'x64-windows', 'Machine')
$env:VCPKG_DEFAULT_TRIPLET = 'x64-windows'
Write-Host "Default triplet set to x64-windows" -ForegroundColor Green

# Create desktop shortcut (optional)
try {
    $WshShell = New-Object -comObject WScript.Shell
    $Shortcut = $WshShell.CreateShortcut("$env:Public\Desktop\vcpkg.lnk")
    $Shortcut.TargetPath = "cmd.exe"
    $Shortcut.Arguments = "/k cd /d $installDir && vcpkg"
    $Shortcut.WorkingDirectory = $installDir
    $Shortcut.Description = "vcpkg Package Manager"
    $Shortcut.Save()
    Write-Host "Created desktop shortcut" -ForegroundColor Green
}
catch {
    Write-Warning "Failed to create desktop shortcut: $_"
}

# Display completion message
Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host "vcpkg installed successfully!" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Green
Write-Host ""
Write-Host "Installation directory: $installDir" -ForegroundColor White
Write-Host "vcpkg.exe: $installDir\vcpkg.exe" -ForegroundColor White
Write-Host ""
Write-Host "Quick commands:" -ForegroundColor Yellow
Write-Host "  vcpkg search <package>  - Search for packages" -ForegroundColor White
Write-Host "  vcpkg install <package> - Install a package" -ForegroundColor White
Write-Host "  vcpkg list              - List installed packages" -ForegroundColor White
Write-Host "  vcpkg update            - Update vcpkg" -ForegroundColor White
Write-Host ""
Write-Host "Examples:" -ForegroundColor Yellow
Write-Host "  vcpkg install curl      - Install curl library" -ForegroundColor White
Write-Host "  vcpkg install boost     - Install boost library" -ForegroundColor White
Write-Host "  vcpkg install openssl   - Install OpenSSL" -ForegroundColor White
Write-Host ""
Write-Host "Visual Studio integration: ENABLED" -ForegroundColor Green
Write-Host "Default triplet: x64-windows" -ForegroundColor Green
Write-Host ""