allprojects {
    buildscript {
        repositories {
            maven { url = uri("https://maven.aliyun.com/repository/google") }
            maven { url = uri("https://maven.aliyun.com/repository/central") }
            maven { url = uri("https://maven.aliyun.com/repository/gradle-plugin") }
            google()
            mavenCentral()
        }
    }
    repositories {
        maven { url = uri("https://maven.aliyun.com/repository/google") }
        maven { url = uri("https://maven.aliyun.com/repository/central") }
        maven { url = uri("https://maven.aliyun.com/repository/gradle-plugin") }
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
// 部分老插件（如 fluttertoast 8.2.x）在自身 build.gradle 里写死 compileSdkVersion 33，
// AGP 9 的 AAR metadata 校验（androidx 依赖要求 compileSdk >= 34）会直接构建失败。
// 这里在插件模块评估完成后，统一把图书馆模块的 compileSdk 抬到 37（与 app 一致）。
// 用反射调用，避免根 build 脚本对 AGP 具体类产生编译期依赖。
// 注意：必须注册在 evaluationDependsOn(":app") 之前，否则子工程已评估完无法再挂 hook。
subprojects {
    afterEvaluate {
        val android = extensions.findByName("android") ?: return@afterEvaluate
        val current = runCatching {
            android.javaClass.methods
                .firstOrNull { it.name == "getCompileSdk" && it.parameterCount == 0 }
                ?.invoke(android)
        }.getOrNull() as? Int
        if (current != null && current < 37) {
            runCatching {
                android.javaClass.methods
                    .firstOrNull { it.name == "setCompileSdk" && it.parameterCount == 1 }
                    ?.invoke(android, 37)
            }.onFailure {
                logger.warn("提升 ${project.name} compileSdk 失败: ${it.message}")
            }
        }
    }
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
