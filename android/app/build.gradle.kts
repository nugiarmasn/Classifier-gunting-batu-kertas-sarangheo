plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.asoy"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = "27.0.12077973"  // fixed: pakai versi eksplisit untuk tflite_flutter

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    aaptOptions {
        noCompress += "tflite"  // agar file .tflite tidak dikompresi
    }

    defaultConfig {
        applicationId = "com.example.asoy"
        minSdk = flutter.minSdkVersion  // fixed: minimum SDK 21 untuk kamera & tflite
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}
