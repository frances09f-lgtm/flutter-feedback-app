plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Firebase is optional until a google-services.json exists, so the project
// builds (and the assignment can be reviewed) before a Firebase project is
// attached. Drop the file in android/app/ and the plugin applies itself.
if (file("google-services.json").exists()) {
    apply(plugin = "com.google.gms.google-services")
}

android {
    namespace = "com.feedbackdemo.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.feedbackdemo.app"
        // Firebase Auth needs 23+, local_auth 23+; 24 keeps every plugin happy.
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        // One committed keystore for debug and release so the APK signature
        // (and therefore the Firebase SHA-1 registration) stays stable across
        // machines and CI runs. See README for the passwords.
        create("shared") {
            storeFile = file("remoteward-keystore.jks")
            storePassword = "feedbackdemo"
            keyAlias = "feedbackdemo"
            keyPassword = "feedbackdemo"
        }
    }

    buildTypes {
        getByName("debug") {
            signingConfig = signingConfigs.getByName("shared")
        }
        getByName("release") {
            signingConfig = signingConfigs.getByName("shared")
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
