import java.io.FileInputStream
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
        // 【合并实验】应用名称占位符（写法与壁纸版的 appLabel 一致）；
        // release 实验包在 buildTypes 里覆盖成带「实验」字样，避免和正式 App 同名分不清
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
            // 【合并实验】实验包用独立包名 com.qlapp.qinglong_app.exp：与正式 App 并存、
            // 互不覆盖、数据各自独立（版本号不动）。名称带「实验」以便在桌面上区分。
            // 合并收尾、确认只保留一个 App 时，把这两行和 manifest 的 ${appLabel} 一并移除。
            applicationIdSuffix = ".exp"
            manifestPlaceholders["appLabel"] = "青龙客户端(实验)"
            // 启用 R8 代码矮化 + 资源压缩，减小 APK 体积、tree-shaking 优化
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
            signingConfig =
                if (keystorePropertiesFile.exists()) {
                    signingConfigs.getByName("release")
                } else {
                    signingConfigs.getByName("debug")
                }
        }
    }

    lint {
        abortOnError = false
        checkReleaseBuilds = false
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
