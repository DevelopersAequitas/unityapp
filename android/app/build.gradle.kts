import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "com.unity.unity"
    compileSdk = flutter.compileSdkVersion
    // Google Play (Nov 2025+): 16 KB memory page size on 64-bit devices.
    // NDK r28+ emits 16 KB–aligned ELF segments by default. Do not use flutter.ndkVersion here
    // if it resolves to an older NDK (would fail Play checks for .so from plugins / tooling).
    ndkVersion = "28.0.13004108"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        applicationId = "com.peers.peersunity"
        minSdk = flutter.minSdkVersion   // Razorpay requires minimum API 19; we use 21
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        val keyAlias = keystoreProperties.getProperty("keyAlias")
        val keyPassword = keystoreProperties.getProperty("keyPassword")
        val storeFile = keystoreProperties.getProperty("storeFile")
        val storePassword = keystoreProperties.getProperty("storePassword")
        val hasValidKeystore = keystorePropertiesFile.exists() &&
            keyAlias != null && keyAlias.isNotEmpty() &&
            keyPassword != null && keyPassword.isNotEmpty() &&
            storeFile != null && storeFile.isNotEmpty() &&
            storePassword != null && storePassword.isNotEmpty()

        if (hasValidKeystore) {
            create("release") {
                this.keyAlias = keyAlias
                this.keyPassword = keyPassword
                this.storeFile = file(storeFile)
                this.storePassword = storePassword
            }
        }
    }

    buildTypes {
        debug {
            // Use release keystore for debug too - enables update without uninstall (like Play Store apps)
            if (signingConfigs.findByName("release") != null) {
                signingConfig = signingConfigs.getByName("release")
            }
        }
        release {
            if (signingConfigs.findByName("release") != null) {
                signingConfig = signingConfigs.getByName("release")
            } else {
                signingConfig = signingConfigs.getByName("debug")
            }
            // R8: Zoho ASAP + transitive SDKs reference optional classes; rules in proguard-rules.pro
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }

    // AGP 8.5.1+: uncompressed JNI in the bundle + 16 KB zip alignment for Play.
    // Legacy packaging can produce 4 KB–aligned entries and fail the 16 KB requirement.
    packaging {
        jniLibs {
            useLegacyPackaging = false
        }
    }
}

flutter {
    source = "../.."
}

dependencies {
    // Zoho Desk ASAP (Help Widget) SDK
    implementation("com.zoho.desk:asapsdk:3.0_BETA_26")

    // Glide for image caching and lazy loading
    implementation("com.github.bumptech.glide:glide:4.16.0")
    annotationProcessor("com.github.bumptech.glide:compiler:4.16.0")
    // Kotlin variant requires kapt
    // Use kapt("com.github.bumptech.glide:compiler:4.16.0") if kapt is available

    // Fix transitive dependency versions published in Zoho Maven repo.
    constraints {
        implementation("com.zoho.messenger:wmslibrary:6.1.0")
        implementation("com.zoho.zmsf:crypt:1.0.1")
    }
}
