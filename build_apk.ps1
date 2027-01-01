param(
    [switch]$DebugMode,
    [switch]$NoCopy,
    [switch]$NoInstall,
    # 渠道：不加 = 正式包（prod）；加 -Demo = 并装演示包（demo，包名带后缀，不承接旧数据）
    [switch]$Demo,
    # 正式发布模式（-Release 或显式传 -Version X.Y.Z）：写入 versionName、versionCode 继续单调 +1，
    # 输出正式附件命名 qinglong_app_glass_v<X.Y.Z>.apk + .sha256 并强制核对正式证书。
    # 日常本地开发不加：versionName 保持 pubspec 不变，versionCode 每次构建单调 +1。
    [switch]$Release,
    [string]$Version = ""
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
Write-Host "  channel=$(if ($Demo) { 'demo' } else { 'prod' })" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan

# 1. 读取 pubspec version，并按《发布与版本管理规范》计算单调递增 versionCode
$pubspecPath = Join-Path $projectRoot "pubspec.yaml"
$pubspecContent = Get-Content $pubspecPath -Raw -Encoding UTF8
$pubVersionName = "3.0.0"
$pubVersionCode = 300
if ($pubspecContent -match 'version:\s*(\d+\.\d+\.\d+)\+(\d+)') {
    $pubVersionName = $Matches[1]
    $pubVersionCode = [int]$Matches[2]
}

if ($Version.Trim() -ne "") { $Release = $true }
$isFormalRelease = [bool]$Release -and -not $DebugMode
$versionName = $pubVersionName
if ($isFormalRelease -and $Version.Trim() -ne "") {
    $versionName = $Version.Trim()
}
if ($versionName -notmatch '^\d+\.\d+\.\d+$') {
    Write-Host "[ERROR] versionName 必须是标准 SemVer X.Y.Z：$versionName" -ForegroundColor Red
    exit 1
}

# versionCode 全局单调递增、永不归零（本地测试包与正式发布共用一条序列）：
# 取 max(pubspec 当前 versionCode, 本地计数文件值) + 1；本地计数文件不入 git（位于 apk_output/）。
$apkOutputDir = Join-Path $projectRoot "apk_output"
if (-not (Test-Path $apkOutputDir)) {
    New-Item -ItemType Directory -Path $apkOutputDir -Force | Out-Null
}
$counterFile = Join-Path $apkOutputDir ".version_code_counter"
$counterVal = 0
if (Test-Path $counterFile) {
    $rawCounter = Get-Content $counterFile -Raw -ErrorAction SilentlyContinue
    if ($rawCounter -match '\d+') { $counterVal = [int]$Matches[0] }
}
$versionCode = [Math]::Max($pubVersionCode, $counterVal) + 1

# 正式模式同步写入 pubspec.yaml（供正式发布 commit 记录 X.Y.Z+<单调 versionCode>）；
# 本地模式不改 pubspec.yaml，只通过 --build-number 注入安装包真实 versionCode。
if ($isFormalRelease) {
    if (-not (Test-Path (Join-Path $projectRoot "android\key.properties"))) {
        Write-Host "[ERROR] 正式发布要求 android/key.properties 存在（release 签名），中止。" -ForegroundColor Red
        exit 1
    }
    if ($env:ORG_GRADLE_PROJECT_legacyDebugSign -eq "true") {
        Write-Host "[ERROR] 环境变量开启了 legacyDebugSign，正式发布严禁使用 debug 签名，中止。" -ForegroundColor Red
        exit 1
    }
    $rawPub = [System.IO.File]::ReadAllText($pubspecPath)
    $newRawPub = [System.Text.RegularExpressions.Regex]::Replace(
        $rawPub, '(?m)^version:\s*\d+\.\d+\.\d+\+\d+.*$',
        "version: $versionName+$versionCode", 1
    )
    if ($newRawPub -notmatch [regex]::Escape("version: $versionName+$versionCode")) {
        Write-Host "[ERROR] 写入 pubspec.yaml version 失败，中止。" -ForegroundColor Red
        exit 1
    }
    [System.IO.File]::WriteAllText($pubspecPath, $newRawPub, (New-Object System.Text.UTF8Encoding($false)))
}

Write-Host "version: $versionName ($versionCode)  formal=$isFormalRelease" -ForegroundColor Yellow

# 渠道：产物名里 demo 渠道带 demo、正式包带 release（本地包）或纯版本号（正式版）。
# 一份源码只出一个包：外观（含壁纸模式）在 App 里切换，构建时不选版本。
$flavor = if ($Demo) { "demo" } else { "prod" }
$channelTag = if ($Demo) { "demo" } else { "release" }
$productTag = "qinglong_app_glass_v${versionName}"

# 本地文件命名序号：release 和 demo 各自走「同版本标识、同渠道的最大序号+1」；
# debug 用构建时间命名。仅用于本地测试包文件名区分，不参与 App 内正式版更新判断。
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
$buildMs = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
if ($DebugMode) {
    Write-Host "build name: debug_$debugStamp (debug 独立命名，不占用 release 序号)" -ForegroundColor Yellow
} else {
    Write-Host "local file serial: $buildNo" -ForegroundColor Yellow
}

# 2. build args
$buildArgs = @("build", "apk")
# 有渠道（prod / demo）后必须显式指定 --flavor
$buildArgs += "--flavor"
$buildArgs += $flavor
# 官方 --build-name / --build-number 注入真实 versionName / 单调 versionCode（不改 pubspec 本地构建）
$buildArgs += "--build-name=$versionName"
$buildArgs += "--build-number=$versionCode"
# 关于页显示与版本对比共用的唯一版本来源（替代原硬编码 "3.0.0"/"300"）
$buildArgs += "--dart-define=APP_VERSION_NAME=$versionName"
$buildArgs += "--dart-define=APP_VERSION_CODE=$versionCode"
$isFormalLower = if ($isFormalRelease) { "true" } else { "false" }
$buildArgs += "--dart-define=IS_FORMAL_RELEASE=$isFormalLower"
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
    # 继续保留本地构建追踪（仅供 script_image_preview_page 等本地展示兼容，不再参与正式版更新判断）
    $buildArgs += "--dart-define=LOCAL_BUILD_TIME=$buildMs"
    $buildArgs += "--dart-define=LOCAL_BUILD_NO=$buildNo"
    $mode = "release"
    $filePattern = "app-${flavor}-release.apk"
}

Write-Host ""
Write-Host "[1/4] clean + build start (mode=$mode, flavor=$flavor)..." -ForegroundColor Green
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

# 构建成功：持久化单调 versionCode 计数（即使安装失败/无设备也已占用该号，保证不回退）
[System.IO.File]::WriteAllText($counterFile, "$versionCode`n", (New-Object System.Text.UTF8Encoding($false)))

# 正式发布模式：在复制与装机前强制核对包名、versionName/versionCode 与 release 证书 SHA-256
if ($isFormalRelease) {
    $expectedCertSha = "bd43df0a550bd24e8e3e0b8eeb6f588bd6a1ef3c31ab2afae04dbab52f38c8fa"
    $sdkDir = $env:ANDROID_HOME
    if (-not $sdkDir) { $sdkDir = $env:ANDROID_SDK_ROOT }
    $localProps = Join-Path $projectRoot "android\local.properties"
    if (Test-Path $localProps) {
        foreach ($line in (Get-Content $localProps)) {
            if ($line -match '^sdk\.dir=(.+)$') {
                $sdkDir = ($Matches[1].Trim() -replace '\\', '\')
            }
        }
    }
    if (-not $sdkDir) { $sdkDir = Join-Path $env:LOCALAPPDATA "Android\Sdk" }
    $btRoot = Join-Path $sdkDir "build-tools"
    $aapt = $null
    $apksigner = $null
    if (Test-Path $btRoot) {
        $btDirs = @(Get-ChildItem $btRoot -Directory | Sort-Object Name -Descending)
        foreach ($d in $btDirs) {
            if (-not $aapt -and (Test-Path (Join-Path $d.FullName "aapt.exe"))) { $aapt = Join-Path $d.FullName "aapt.exe" }
            if (-not $apksigner -and (Test-Path (Join-Path $d.FullName "apksigner.bat"))) { $apksigner = Join-Path $d.FullName "apksigner.bat" }
        }
    }
    if (-not $aapt -or -not $apksigner) {
        Write-Host "[ERROR] 正式版校验找不到 aapt / apksigner（$btRoot），中止发布。" -ForegroundColor Red
        exit 1
    }
    $prevEA2 = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    $badging = (& $aapt dump badging $apkFile.FullName 2>$null) -join "`n"
    $certOut = (& $apksigner verify --print-certs $apkFile.FullName 2>$null | Out-String)
    $ErrorActionPreference = $prevEA2

    $expectedPkg = if ($Demo) { "com.qlapp.qinglong_app.demo" } else { "com.qlapp.qinglong_app" }
    $expectedVerName = if ($Demo) { "$versionName-demo" } else { $versionName }
    if ($badging -notmatch "name='$([regex]::Escape($expectedPkg))' versionCode='$versionCode' versionName='$([regex]::Escape($expectedVerName))'") {
        Write-Host "[ERROR] APK manifest 校验失败，期望 $expectedPkg / $expectedVerName ($versionCode)，实际：" -ForegroundColor Red
        Write-Host ($badging -split "`n")[0] -ForegroundColor Red
        exit 1
    }
    $certMatch = [regex]::Match($certOut, 'certificate SHA-256 digest:\s*([0-9a-fA-F]{64})')
    if (-not $certMatch.Success -or $certMatch.Groups[1].Value.ToLowerInvariant() -ne $expectedCertSha) {
        Write-Host "[ERROR] 正式证书 SHA-256 与线上不一致（期望 $expectedCertSha，实际 $certOut），中止发布、不复制不安装！" -ForegroundColor Red
        exit 1
    }
    Write-Host "formal verify ok: $expectedPkg $expectedVerName ($versionCode), cert SHA-256 matched" -ForegroundColor Green
}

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
    } elseif ($isFormalRelease) {
        if ($Demo) { "${productTag}_demo.apk" } else { "${productTag}.apk" }
    } else {
        "${productTag}_${channelTag}_${buildNo}.apk"
    }
    $destPath = Join-Path $apkOutputDir $destName
    Copy-Item $apkFile.FullName -Destination $destPath -Force
    if ($isFormalRelease) {
        $shaHex = (Get-FileHash -Algorithm SHA256 $destPath).Hash.ToLowerInvariant()
        $shaPath = "$destPath.sha256"
        [System.IO.File]::WriteAllText($shaPath, "$shaHex  $destName`n", (New-Object System.Text.UTF8Encoding($false)))
        Write-Host "  sha256: $shaHex ($($shaPath | Split-Path -Leaf))" -ForegroundColor Gray
    }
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
