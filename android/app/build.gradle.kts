import java.io.FileInputStream
import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

// 与壁纸版共用同一把 release keystore（两版可互相覆盖安装并保留数据）。
// key.properties 不入库；文件不存在时（如 CI/其他机器）自动回退 debug 签名。
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

// 【合并实验】版本开关的安卓侧：主题包和壁纸包共用同一套源码、同一个正式包名（用户覆盖安装后数据保留，ADR-0004）。
// 版本只认一个来源：构建命令的 --dart-define=WALLPAPER_EDITION=true（lib/base/edition.dart 读的就是它）。
// Flutter 工具把这些 define 逐个 Base64 编码、用逗号拼成 Gradle 项目属性 dart-defines；这里解码后判断，
// 包名后缀和桌面名就跟 Dart 侧永远一致，不会出现「代码是壁纸包、包名却是主题包」的错配。不传就是主题包。
// 只有非正式的包（demo、实验包）才给壁纸包多加一段后缀，好让两个版本在同一台设备上并存对比。
val dartDefines: List<String> =
    (findProperty("dart-defines") as String?)
        ?.split(",")
        ?.filter { it.isNotBlank() }
        ?.map { String(Base64.getDecoder().decode(it), Charsets.UTF_8) }
        ?: emptyList()
val isWallpaperEdition = "WALLPAPER_EDITION=true" in dartDefines
val editionLabel = if (isWallpaperEdition) "·壁纸" else ""
// 迁移包开关：-PlegacyDebugSign=true 时 release 用 debug 签名，让装过 debug 签名旧包的用户能覆盖安装。
// 开启方式：环境变量 ORG_GRADLE_PROJECT_legacyDebugSign=true 或 -PlegacyDebugSign=true
val legacyDebugSign =
    (project.findProperty("legacyDebugSign") as String?)?.toBoolean() == true

android {
    namespace = "com.qlapp.qinglong_app"
    // permission_handler_android 要求 compileSdk 37（本机 SDK 已装 android-37）
    compileSdk = 37
    ndkVersion = "28.2.13676358"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    signingConfigs {
        if (keystorePropertiesFile.exists()) {
            create("release") {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    defaultConfig {
        applicationId = "com.qlapp.qinglong_app"
        // 应用名称占位符：渠道里按版本覆盖，release 实验包在 androidComponents 里再加「(实验)」字样
        manifestPlaceholders["appLabel"] = "青龙客户端"
        minSdk = flutter.minSdkVersion
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // ABI 由 Flutter 插件根据 --target-platform 自动配置，
        // 构建命令统一传 android-arm64（见根目录构建脚本/说明）。
        // 不要手动设置 splits/ndk.abiFilters，避免与 Flutter 插件冲突。
    }

    buildTypes {
        release {
            // 【合并实验】实验包在渠道包名后面统一加 .exp：与正式 App 并存、互不覆盖、数据各自独立（版本号不动）。
            // 合并收尾、确认只保留一个 App 时，把这一行、下面 androidComponents 里的包名覆盖和「(实验)」
            // 以及 manifest 的 ${appLabel} 一并移除。
            applicationIdSuffix = ".exp"
            // 启用 R8 代码矮化 + 资源压缩，减小 APK 体积、tree-shaking 优化
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
            signingConfig =
                if (legacyDebugSign) {
                    // 迁移包：保持旧 debug 签名，让旧用户能覆盖安装
                    signingConfigs.getByName("debug")
                } else if (keystorePropertiesFile.exists()) {
                    signingConfigs.getByName("release")
                } else {
                    signingConfigs.getByName("debug")
                }
        }
    }

    // 渠道：prod=正式包（构建脚本必须传 --flavor prod，名字不能叫 main——与 main 源集冲突会炸 assets 合并任务）；
    // demo=并装演示包，包名加后缀、独立桌面名，与正式应用共存互不覆盖。
    // 壁纸包的 demo 和实验包再多加一段 .wallpaper，这样两个版本能在同一台设备上并存对比。
    flavorDimensions += "channel"
    productFlavors {
        create("prod") {
            dimension = "channel"
            manifestPlaceholders["appLabel"] = "青龙客户端$editionLabel"
        }
        create("demo") {
            dimension = "channel"
            applicationIdSuffix = if (isWallpaperEdition) ".demo.wallpaper" else ".demo"
            versionNameSuffix = "-demo"
            manifestPlaceholders["appLabel"] = "青龙Demo$editionLabel"
        }
    }

    lint {
        abortOnError = false
        checkReleaseBuilds = false
    }
}

androidComponents {
    onVariants(selector().all()) { variant ->
        // 【合并实验】release 实验包的桌面名称带「(实验)」，避免和正式 App 同名分不清。合并收尾时移除。
        if (variant.buildType == "release") {
            // 正式渠道的包名平时不带后缀（两个版本的正式包同名，覆盖安装后数据保留），所以壁纸包正式渠道的
            // 实验包在这里单独指定成 .exp.wallpaper：和主题包的实验包并存对比，也不覆盖正式 App。
            // demo 渠道的版本后缀写在 productFlavors 里，这里不再加，免得重复。合并收尾时移除。
            if (isWallpaperEdition && variant.flavorName == "prod") {
                variant.applicationId = "com.qlapp.qinglong_app.exp.wallpaper"
            }
            val channelName = if (variant.flavorName == "demo") "青龙Demo" else "青龙客户端"
            variant.manifestPlaceholders.put("appLabel", "$channelName$editionLabel(实验)")
        }
    }
}

// Kotlin 2.4 起 kotlinOptions.jvmTarget 已废弃并报错，改用 compilerOptions DSL
kotlin {
    compilerOptions {
        jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
    }
}

dependencies {
    implementation("androidx.appcompat:appcompat:1.6.1")
    // 金标联盟公平调度：ProcessLifecycleOwner 用于监听应用前后台切换
    // 当应用进入后台时，Flutter 端可暂停 Timer.periodic 轮询，避免无意义占用 CPU
    implementation("androidx.lifecycle:lifecycle-process:2.6.2")
}

flutter {
    source = "../.."
}
