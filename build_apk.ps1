param(
    [switch]$DebugMode,
    [switch]$NoCopy,
    [switch]$NoInstall,
    # 【合并实验】版本：theme = 主题包（默认，行为与合并前的主题版一致）；
    # wallpaper = 壁纸包（行为与合并前的壁纸版一致）。两个包共用同一套源码和同一个正式包名。
    [ValidateSet("theme", "wallpaper")]
    [string]$Edition = "theme",
    # 渠道：不加 = 正式包（prod）；加 -Demo = 并装演示包（demo，包名带后缀，不承接旧数据）
    [switch]$Demo
)

[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$ErrorActionPreference = "Stop"

$projectRoot = $PSScriptRoot
if (-not $projectRoot) { $projectRoot = Split-Path -Parent $MyInvocation.MyCommand.Path }
Set-Location $projectRoot

# 本项目已升级 Flutter 3.50.3；构建环境已迁移到 F 盘
$flutterExe = "F:\flutter_3.50.3\flutter\bin\flutter.bat"
if (-not (Test-Path $flutterExe)) { $flutterExe = "flutter" }
# 国内镜像（未显式设置时启用）
if (-not $env:FLUTTER_STORAGE_BASE_URL) { $env:FLUTTER_STORAGE_BASE_URL = "https://storage.flutter-io.cn" }
if (-not $env:PUB_HOSTED_URL) { $env:PUB_HOSTED_URL = "https://pub.flutter-io.cn" }

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  qinglong APK build script" -ForegroundColor Cyan
Write-Host "  edition=$Edition  channel=$(if ($Demo) { 'demo' } else { 'prod' })" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

# 1. read version from pubspec.yaml
$pubspecContent = Get-Content (Join-Path $projectRoot "pubspec.yaml") -Raw -Encoding UTF8
$versionName = "unknown"
if ($pubspecContent -match 'version:\s*(\d+\.\d+\.\d+)\+(\d+)') {
    $versionName = $Matches[1]
}
Write-Host "version: $versionName" -ForegroundColor Yellow

# 【合并实验】版本与渠道：产物名里主题包不带标记、壁纸包带 _Wallpaper（ADR-0006）。
# 安卓正式包的名字和合并前完全一样（应用内更新检测靠 Release 附件的文件名找 .apk）。
$flavor = if ($Demo) { "demo" } else { "prod" }
$channelTag = if ($Demo) { "demo" } else { "release" }
$editionTag = if ($Edition -eq "wallpaper") { "_Wallpaper" } else { "" }
$productTag = "qinglong_app_glass${editionTag}_v${versionName}"

# 计算构建序号：release 和 demo 各自走「同版本、同版本标识、同渠道的最大序号+1」；
# debug 用构建时间命名，不占用、也不继承序列号
# （本地新版检测只认 release 的 LOCAL_BUILD_NO）
$apkOutputDir = Join-Path $projectRoot "apk_output"
$buildNo = 1
$debugStamp = Get-Date -Format "yyyyMMdd_HHmm"
if (-not $DebugMode -and (Test-Path $apkOutputDir)) {
    $existing = @(Get-ChildItem -Path $apkOutputDir -Filter "${productTag}_${channelTag}_*.apk" -File -ErrorAction SilentlyContinue)
    foreach ($f in $existing) {
        if ($f.BaseName -match '_(\d+)$') {
            $n = [int]$Matches[1]
            if ($n -ge $buildNo) { $buildNo = $n + 1 }
        }
    }
}
# 本地构建时间戳（epoch 毫秒，供新版检测"本地包比 GitHub 新时不提示"）
$buildMs = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
if ($DebugMode) {
    Write-Host "build name: debug_$debugStamp (debug 独立命名，不占用 release 序号)" -ForegroundColor Yellow
} else {
    Write-Host "build no: $buildNo" -ForegroundColor Yellow
}

# 2. build args
# 【合并实验】版本开关只有一个来源：--dart-define=WALLPAPER_EDITION=true。Dart 侧读它（lib/base/edition.dart），
# 安卓侧的包名后缀和桌面名称也是 Gradle 从同一个 define 解出来的（android/app/build.gradle.kts），不用再传别的参数。
$buildArgs = @("build", "apk")
if ($Edition -eq "wallpaper") {
    $buildArgs += "--dart-define=WALLPAPER_EDITION=true"
}
# 有渠道（prod / demo）后必须显式指定 --flavor
$buildArgs += "--flavor"
$buildArgs += $flavor
if ($DebugMode) {
    $buildArgs += "--debug"
    # 与 release 一致只出 64 位，避免 debug 包塞入 x86/armeabi 体积膨胀
    $buildArgs += "--target-platform"
    $buildArgs += "android-arm64"
    $mode = "debug"
    $filePattern = "app-${flavor}-debug.apk"
} else {
    $buildArgs += "--release"
    $buildArgs += "--no-shrink"
    # 仅安卓64位 + 图标不裁剪（防 tree-shake 导致动态图标变竖条）
    $buildArgs += "--target-platform"
    $buildArgs += "android-arm64"
    $buildArgs += "--no-tree-shake-icons"
    # 注入本地构建时间与安装包序号（新版检测用）
    $buildArgs += "--dart-define=LOCAL_BUILD_TIME=$buildMs"
    $buildArgs += "--dart-define=LOCAL_BUILD_NO=$buildNo"
    $mode = "release"
    $filePattern = "app-${flavor}-release.apk"
}

Write-Host ""
Write-Host "[1/4] clean + build start (mode=$mode, edition=$Edition, flavor=$flavor)..." -ForegroundColor Green
Write-Host "command: $flutterExe $($buildArgs -join ' ')" -ForegroundColor DarkGray

$beforeTime = Get-Date
# PowerShell 5 会把原生命令的 stderr 当成 NativeCommandError，在
# $ErrorActionPreference="Stop" 下直接中断脚本（Gradle 的版本提示警告也会触发）。
# 这里临时放宽，仅以 flutter 退出码判定构建成败。
$prevEA = $ErrorActionPreference
$ErrorActionPreference = "Continue"
# 先 clean：增量构建可能复用旧 libapp.so，导致 --dart-define（构建号/时间）不生效
Write-Host "cleaning previous build output..." -ForegroundColor DarkGray
& $flutterExe clean
$cleanExit = $LASTEXITCODE
if ($cleanExit -ne 0) {
    $ErrorActionPreference = $prevEA
    Write-Host "[ERROR] flutter clean failed (exit code $cleanExit), abort." -ForegroundColor Red
    exit 1
}
& $flutterExe @buildArgs
$buildExit = $LASTEXITCODE
$ErrorActionPreference = $prevEA
# 严禁忽略构建失败：一旦 flutter 编译出错（Gradle 被占用/代码报错），
# 立即中止，绝不能复用 build 目录里上次成功的旧包复制改名（曾导致
# release_32 = release_31 复制品，新改动全部丢失）
if ($buildExit -ne 0) {
    Write-Host "[ERROR] flutter build failed (exit code $buildExit), abort. 不复制旧包!" -ForegroundColor Red
    exit 1
}
Write-Host "flutter build finished (exit code $buildExit)" -ForegroundColor DarkGray

# 3. find APK
$apkDir = Join-Path $projectRoot "build\app\outputs\flutter-apk"
if (-not (Test-Path $apkDir)) {
    Write-Host "[ERROR] APK output dir not found: $apkDir" -ForegroundColor Red
    exit 1
}

$apkFiles = @(Get-ChildItem -Path $apkDir -Filter $filePattern -File | Sort-Object LastWriteTime -Descending)
if ($apkFiles.Count -eq 0) {
    Write-Host "[ERROR] no $mode APK found ($filePattern)" -ForegroundColor Red
    exit 1
}

$apkFile = $apkFiles[0]
$sizeMB = [math]::Round($apkFile.Length / 1MB, 2)
Write-Host ""
Write-Host "[2/4] build success!" -ForegroundColor Green
Write-Host "  file: $($apkFile.Name)" -ForegroundColor Gray
Write-Host "  size: $sizeMB MB" -ForegroundColor Gray
Write-Host "  time: $($apkFile.LastWriteTime)" -ForegroundColor Gray

# 4. copy to apk_output (NOT to desktop - user rule: 严禁动桌面文件)
if ($NoCopy) {
    Write-Host ""
    Write-Host "[3/4] skip copy (-NoCopy)" -ForegroundColor DarkGray
} else {
    if (-not (Test-Path $apkOutputDir)) {
        New-Item -ItemType Directory -Path $apkOutputDir -Force | Out-Null
    }
    $destName = if ($DebugMode) {
        "${productTag}_debug_${debugStamp}.apk"
    } else {
        "${productTag}_${channelTag}_${buildNo}.apk"
    }
    $destPath = Join-Path $apkOutputDir $destName
    Copy-Item $apkFile.FullName -Destination $destPath -Force
    Write-Host ""
    Write-Host "[3/4] copied to apk_output" -ForegroundColor Green
    Write-Host "  file: $destName" -ForegroundColor Gray
    Write-Host "  path: $destPath" -ForegroundColor Gray
}

# 5. install to connected ADB device if available
if ($NoInstall) {
    Write-Host ""
    Write-Host "[4/4] skip install (-NoInstall)" -ForegroundColor DarkGray
} else {
    # find adb in PATH or Android SDK
    $adb = $null
    $adbInPath = Get-Command adb -ErrorAction SilentlyContinue
    if ($adbInPath) {
        $adb = $adbInPath.Source
    } else {
        # try common Android SDK locations
        $androidHome = $env:ANDROID_HOME
        if (-not $androidHome) { $androidHome = $env:ANDROID_SDK_ROOT }
        if ($androidHome) {
            $adbPath = Join-Path $androidHome "platform-tools\adb.exe"
            if (Test-Path $adbPath) { $adb = $adbPath }
        }
        if (-not $adb) {
            $localSdk = Join-Path $env:LOCALAPPDATA "Android\Sdk\platform-tools\adb.exe"
            if (Test-Path $localSdk) { $adb = $localSdk }
        }
    }

    if (-not $adb) {
        Write-Host ""
        Write-Host "[4/4] adb not found, skip install" -ForegroundColor DarkGray
    } else {
        # adb 首次启动会向 stderr 打印 "daemon not running..."，
        # 在 $ErrorActionPreference="Stop" 下会被当成 NativeCommandError 中断脚本，这里临时放宽
        $prevEA = $ErrorActionPreference
        $ErrorActionPreference = "Continue"
        # get connected devices
        $devicesOutput = & $adb devices 2>$null
        $deviceLines = $devicesOutput -split "`n" | Where-Object {
            $_ -match "\sdevice$" -and $_ -notmatch "List of devices"
        }

        if ($deviceLines.Count -eq 0) {
            Write-Host ""
            Write-Host "[4/4] no device connected, skip install" -ForegroundColor DarkGray
        } else {
            $deviceIds = $deviceLines | ForEach-Object { ($_ -split "`t")[0].Trim() }
            Write-Host ""
            Write-Host "[4/4] install to $($deviceIds.Count) device(s)..." -ForegroundColor Green

            foreach ($deviceId in $deviceIds) {
                Write-Host "  -> $deviceId : " -NoNewline -ForegroundColor Gray
                $installResult = & $adb -s $deviceId install -r -d "$($apkFile.FullName)" 2>&1
                $installText = ($installResult | Out-String).Trim()
                if ($installText -match "Success") {
                    Write-Host "Success" -ForegroundColor Green
                } else {
                    Write-Host "Failed" -ForegroundColor Red
                    Write-Host "     $installText" -ForegroundColor DarkGray
                }
            }
        }
        $ErrorActionPreference = $prevEA
    }
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  build done!" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
