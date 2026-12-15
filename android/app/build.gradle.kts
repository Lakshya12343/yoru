plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val yoruReleaseKeystore = System.getenv("YORU_RELEASE_KEYSTORE")
val yoruReleaseStorePassword = System.getenv("YORU_RELEASE_STORE_PASSWORD")
val yoruReleaseKeyAlias = System.getenv("YORU_RELEASE_KEY_ALIAS")
val yoruReleaseKeyPassword = System.getenv("YORU_RELEASE_KEY_PASSWORD")

android {
    namespace = "com.yoru.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    signingConfigs {
        create("yoruRelease") {
            if (!yoruReleaseKeystore.isNullOrBlank()) {
                storeFile = file(yoruReleaseKeystore)
                storePassword = yoruReleaseStorePassword
                keyAlias = yoruReleaseKeyAlias
                keyPassword = yoruReleaseKeyPassword
            }
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.yoru.app"
        minSdk = maxOf(flutter.minSdkVersion, 24)
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            signingConfig = if (yoruReleaseKeystore.isNullOrBlank()) {
                signingConfigs.getByName("debug")
            } else {
                signingConfigs.getByName("yoruRelease")
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
