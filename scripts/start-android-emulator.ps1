param(
    [ValidatePattern('^[A-Za-z0-9_.-]+$')]
    [string]$AvdName = 'Pixel_8_API_36',
    [switch]$ColdBoot,
    [switch]$DesktopWorker
)

$ErrorActionPreference = 'Stop'

trap {
    $failureDirectory = Join-Path $PSScriptRoot '../.backups/emulator-diagnostics'
    [IO.Directory]::CreateDirectory($failureDirectory) | Out-Null
    [IO.File]::AppendAllText(
        (Join-Path $failureDirectory 'launcher-errors.log'),
        ((Get-Date).ToString('o') + ' ' + ($_ | Out-String) + [Environment]::NewLine)
    )
    Write-Host $_.Exception.Message -ForegroundColor Red
    exit 1
}

if ($DesktopWorker) {
    $workerLogDirectory = Join-Path $PSScriptRoot '../.backups/emulator-diagnostics'
    [IO.Directory]::CreateDirectory($workerLogDirectory) | Out-Null
    $workerDetails = Get-CimInstance Win32_Process -Filter "ProcessId = $PID"
    $workerParent = Get-Process -Id $workerDetails.ParentProcessId
    [IO.File]::AppendAllText(
        (Join-Path $workerLogDirectory 'desktop-worker.log'),
        ((Get-Date).ToString('o') + " Worker=$PID Parent=$($workerParent.ProcessName)" + [Environment]::NewLine)
    )
}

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

if (-not $DesktopWorker) {
    # The desktop shell starts the worker outside the editor's process job.
    # Start-Process alone can still be terminated when that job is closed.
    $shellApplication = New-Object -ComObject Shell.Application
    $shellWindows = $shellApplication.Windows()
    $desktopWindowHandle = 0
    $desktopWindow = $shellWindows.FindWindowSW(0, 0, 8, [ref]$desktopWindowHandle, 1)
    if (-not $desktopWindow) {
        throw 'Desktop Windows tidak ditemukan untuk menjalankan emulator.'
    }
    $workerScriptPath = Join-Path $PSScriptRoot 'start-android-emulator.ps1'
    $workerArguments = '-NoProfile -ExecutionPolicy Bypass -File "' +
        $workerScriptPath + '" -DesktopWorker -AvdName ' + $AvdName
    if ($ColdBoot) {
        $workerArguments += ' -ColdBoot'
    }
    $workerLogDirectory = Join-Path $PSScriptRoot '../.backups/emulator-diagnostics'
    [IO.Directory]::CreateDirectory($workerLogDirectory) | Out-Null
    $workerLaunchStamp = (Get-Date).ToUniversalTime().ToString('yyyyMMddTHHmmssfffZ')
    $workerLaunchLog = Join-Path $workerLogDirectory "desktop-$workerLaunchStamp.log"
    # Capture even errors that occur before PowerShell can start the script.
    $desktopArguments = '/d /s /c ""' + (Join-Path $PSHOME 'powershell.exe') +
        '" ' + $workerArguments + ' > "' + $workerLaunchLog + '" 2>&1"'
    $desktopWindow.Document.Application.ShellExecute(
        (Join-Path $env:WINDIR 'System32/cmd.exe'), $desktopArguments, $PSScriptRoot, 'open', 0
    )
    Write-Host "Startup '$AvdName' diminta melalui desktop Windows. Tunggu perangkat selesai boot."
    Write-Host 'Log startup tersedia di .backups/emulator-diagnostics/ pada root repository.'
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

# This worker belongs to the desktop shell, rather than the editor's process job.
$emulatorProcess = Start-Process -FilePath $emulatorExecutable `
    -ArgumentList $emulatorArguments -WorkingDirectory $sdkRoot `
    -WindowStyle Normal -RedirectStandardOutput $stdoutPath `
    -RedirectStandardError $stderrPath -PassThru
Write-Host "Emulator '$AvdName' dijalankan terpisah (PID $($emulatorProcess.Id))."
Write-Host "Log startup: $stdoutPath"
Write-Host "Log error: $stderrPath"
