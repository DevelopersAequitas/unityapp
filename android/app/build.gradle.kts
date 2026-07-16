import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
    // END: FlutterFire Configuration
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
    println("DEBUG: Loaded key.properties from ${keystorePropertiesFile.absolutePath}")
} else {
    println("DEBUG: key.properties NOT FOUND at ${keystorePropertiesFile.absolutePath}")
}

android {
    namespace = "com.unity.unity"
    compileSdk = 36
    // Google Play (Nov 2025+): 16 KB memory page size on 64-bit devices.
    // NDK r28+ emits 16 KB–aligned ELF segments by default. Do not use flutter.ndkVersion here
    // if it resolves to an older NDK (would fail Play checks for .so from plugins / tooling).
    ndkVersion = "28.2.13676358"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }

    kotlin {
        compilerOptions {
            jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
        }
    }
    defaultConfig {
        minSdk = 24
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    flavorDimensions += "product"

    productFlavors {
        create("peers") {
            dimension = "product"
            applicationId = "com.peers.peersunity"
            manifestPlaceholders["applicationName"] = "com.unity.unity.MyApplication"
            manifestPlaceholders["mainActivityName"] = "com.unity.unity.MainActivity"
        }
        create("greenpreneur") {
            dimension = "product"
            applicationId = "com.unity.greenpreneur"
            manifestPlaceholders["applicationName"] = "com.unity.greenpreneur.MyApplication"
            manifestPlaceholders["mainActivityName"] = "com.unity.greenpreneur.MainActivity"
        }
    }

    signingConfigs {
        val keyAlias = keystoreProperties.getProperty("keyAlias")
        val keyPassword = keystoreProperties.getProperty("keyPassword")
        val storeFile = keystoreProperties.getProperty("storeFile")
        val storePassword = keystoreProperties.getProperty("storePassword")
        val ksFile = storeFile?.takeIf { it.isNotBlank() }?.let { file(it) }
        val hasValidKeystore = keystorePropertiesFile.exists() &&
            keyAlias != null && keyAlias.isNotBlank() &&
            keyPassword != null && keyPassword.isNotBlank() &&
            storeFile != null && storeFile.isNotBlank() &&
            storePassword != null && storePassword.isNotBlank() &&
            ksFile != null && ksFile.exists()

        if (hasValidKeystore) {
            create("release") {
                this.keyAlias = keyAlias
                this.keyPassword = keyPassword
                this.storeFile = ksFile
                this.storePassword = storePassword
            }
            println("DEBUG: 'release' signing config created successfully.")
        } else {
            println("DEBUG: 'release' signing config NOT created due to missing/invalid properties.")
        }
    }

    buildTypes {
        debug {
            applicationIdSuffix = ".dev"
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
            // R8: Native SDKs may reference optional classes; rules in proguard-rules.pro
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }

    applicationVariants.all {
        val variant = this
        val flavorName = variant.flavorName
        val buildTypeName = variant.buildType.name
        
        val appName = if (flavorName == "greenpreneur") {
            if (buildTypeName == "debug") "Greenpreneur Dev" else "Greenpreneur"
        } else {
            if (buildTypeName == "debug") "Unity Dev" else "Peers Global Unity"
        }
        
        val appScheme = if (flavorName == "greenpreneur") "greenpreneur" else "peersunity"
        val appDomain = if (flavorName == "greenpreneur") {
            if (buildTypeName == "debug") "dev.peersunity.com" else "greenpreneur.in"
        } else {
            if (buildTypeName == "debug") "dev.peersunity.com" else "peersunity.com"
        }
        
        variant.mergedFlavor.manifestPlaceholders["appName"] = appName
        variant.mergedFlavor.manifestPlaceholders["appScheme"] = appScheme
        variant.mergedFlavor.manifestPlaceholders["appDomain"] = appDomain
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



    
    // Glide for image caching and lazy loading
    implementation("com.github.bumptech.glide:glide:4.16.0")
    annotationProcessor("com.github.bumptech.glide:compiler:4.16.0")
    
    // Core Library Desugaring for Java 8+ features (required by flutter_local_notifications)
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

androidComponents {
    onVariants { variant ->
        if (variant.name == "greenpreneurDebug") {
            variant.applicationId.set("com.unity.greenpreneur")
        }
    }
}

