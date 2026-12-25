param(
    [ValidatePattern('^[A-Za-z0-9_.-]+$')]
    [string]$AvdName = 'Pixel_8_API_36',
    [switch]$ColdBoot
)

$ErrorActionPreference = 'Stop'

# An editor that was open during an SDK move still inherits the old paths.
# Refresh only this launcher process; keep the saved Windows settings intact.
$androidEnvironmentNames = @(
    'ANDROID_HOME', 'ANDROID_SDK_ROOT', 'ANDROID_AVD_HOME',
    'ANDROID_USER_HOME', 'JAVA_HOME', 'PUB_CACHE', 'GRADLE_USER_HOME'
)
foreach ($androidEnvironmentName in $androidEnvironmentNames) {
    $savedValue = [Environment]::GetEnvironmentVariable($androidEnvironmentName, 'User')
    if ([string]::IsNullOrWhiteSpace($savedValue)) {
        $savedValue = [Environment]::GetEnvironmentVariable($androidEnvironmentName, 'Machine')
    }
    if (-not [string]::IsNullOrWhiteSpace($savedValue)) {
        [Environment]::SetEnvironmentVariable($androidEnvironmentName, $savedValue, 'Process')
    }
}
$savedPath = @(
    [Environment]::GetEnvironmentVariable('Path', 'Machine')
    [Environment]::GetEnvironmentVariable('Path', 'User')
) | Where-Object { -not [string]::IsNullOrWhiteSpace($_) }
if ($savedPath.Count -gt 0) {
    $env:Path = $savedPath -join ';'
}

$sdkRoot = @($env:ANDROID_HOME, $env:ANDROID_SDK_ROOT) |
    Where-Object { $_ -and (Test-Path -LiteralPath (Join-Path $_ 'emulator/emulator.exe')) } |
    Select-Object -First 1
if (-not $sdkRoot) {
    throw 'Android SDK tidak ditemukan. Perbarui ANDROID_HOME pada environment Windows.'
}
$emulatorExecutable = Join-Path $sdkRoot 'emulator/emulator.exe'
$adbExecutable = Join-Path $sdkRoot 'platform-tools/adb.exe'
$availableAvds = @(& $emulatorExecutable -list-avds)
if ($LASTEXITCODE -ne 0 -or $availableAvds -notcontains $AvdName) {
    throw "AVD '$AvdName' tidak ditemukan. Periksa ANDROID_AVD_HOME dan ANDROID_USER_HOME pada environment Windows."
}

$avdPattern = '-avd\s+"?' + [regex]::Escape($AvdName) + '(?:"|\s|$)'
$runningAvd = Get-CimInstance Win32_Process -Filter "name = 'qemu-system-x86_64.exe' OR name = 'qemu-system-aarch64.exe'" |
    Where-Object { $_.CommandLine -match $avdPattern } |
    Select-Object -First 1
if ($runningAvd) {
    Write-Host "AVD '$AvdName' sudah berjalan. Pilih perangkat yang terhubung di VS Code."
    & $adbExecutable devices -l
    return
}

$logDirectory = Join-Path $PSScriptRoot '../.backups/emulator-diagnostics'
New-Item -ItemType Directory -Path $logDirectory -Force | Out-Null
$logDirectory = (Resolve-Path -LiteralPath $logDirectory).Path
$launchStamp = (Get-Date).ToUniversalTime().ToString('yyyyMMddTHHmmssfffZ')
$stdoutPath = Join-Path $logDirectory "emulator-$launchStamp.stdout.log"
$stderrPath = Join-Path $logDirectory "emulator-$launchStamp.stderr.log"
$emulatorArguments = @('-avd', $AvdName)
if ($ColdBoot) {
    $emulatorArguments += '-no-snapshot-load'
}

# On Windows, Start-Process returns while the interactive emulator keeps running.
$emulatorProcess = Start-Process -FilePath $emulatorExecutable `
    -ArgumentList $emulatorArguments -WorkingDirectory $sdkRoot `
    -WindowStyle Normal -RedirectStandardOutput $stdoutPath `
    -RedirectStandardError $stderrPath -PassThru
Write-Host "Emulator '$AvdName' dijalankan terpisah (PID $($emulatorProcess.Id))."
Write-Host "Log startup: $stdoutPath"
Write-Host "Log error: $stderrPath"
