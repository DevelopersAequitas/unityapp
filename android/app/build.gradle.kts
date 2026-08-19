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

val versionProperties = Properties()
val versionPropertiesFile = rootProject.file("version.properties")
if (versionPropertiesFile.exists()) {
    versionProperties.load(FileInputStream(versionPropertiesFile))
    println("DEBUG: Loaded version.properties from ${versionPropertiesFile.absolutePath}")
} else {
    println("DEBUG: version.properties NOT FOUND at ${versionPropertiesFile.absolutePath}")
}

val peersVersionCode = versionProperties.getProperty("peers.versionCode")?.toIntOrNull() ?: flutter.versionCode
val peersVersionName = versionProperties.getProperty("peers.versionName") ?: flutter.versionName

val greenpreneurVersionCode = versionProperties.getProperty("greenpreneur.versionCode")?.toIntOrNull() ?: flutter.versionCode
val greenpreneurVersionName = versionProperties.getProperty("greenpreneur.versionName") ?: flutter.versionName

val fampreneurVersionCode = versionProperties.getProperty("fempreneur.versionCode")?.toIntOrNull() ?: versionProperties.getProperty("fampreneur.versionCode")?.toIntOrNull() ?: flutter.versionCode
val fampreneurVersionName = versionProperties.getProperty("fempreneur.versionName") ?: versionProperties.getProperty("fampreneur.versionName") ?: flutter.versionName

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

        // Load peers keys
        val peersKeyAlias = keystoreProperties.getProperty("peers.keyAlias")
        val peersKeyPassword = keystoreProperties.getProperty("peers.keyPassword")
        val peersStoreFile = keystoreProperties.getProperty("peers.storeFile")
        val peersKsFile = peersStoreFile?.takeIf { it.isNotBlank() }?.let { file(it) }
        val peersStorePassword = keystoreProperties.getProperty("peers.storePassword")
        val hasValidPeers = keystorePropertiesFile.exists() &&
            peersKeyAlias != null && peersKeyAlias.isNotBlank() &&
            peersKeyPassword != null && peersKeyPassword.isNotBlank() &&
            peersStoreFile != null && peersStoreFile.isNotBlank() &&
            peersStorePassword != null && peersStorePassword.isNotBlank() &&
            peersKsFile != null && peersKsFile.exists()

        if (hasValidPeers) {
            create("peersRelease") {
                this.keyAlias = peersKeyAlias
                this.keyPassword = peersKeyPassword
                this.storeFile = peersKsFile
                this.storePassword = peersStorePassword
            }
            println("DEBUG: 'peersRelease' signing config created successfully.")
        }

        // Load greenpreneur keys
        val gpKeyAlias = keystoreProperties.getProperty("greenpreneur.keyAlias")
        val gpKeyPassword = keystoreProperties.getProperty("greenpreneur.keyPassword")
        val gpStoreFile = keystoreProperties.getProperty("greenpreneur.storeFile")
        val gpKsFile = gpStoreFile?.takeIf { it.isNotBlank() }?.let { file(it) }
        val gpStorePassword = keystoreProperties.getProperty("greenpreneur.storePassword")
        val hasValidGp = keystorePropertiesFile.exists() &&
            gpKeyAlias != null && gpKeyAlias.isNotBlank() &&
            gpKeyPassword != null && gpKeyPassword.isNotBlank() &&
            gpStoreFile != null && gpStoreFile.isNotBlank() &&
            gpStorePassword != null && gpStorePassword.isNotBlank() &&
            gpKsFile != null && gpKsFile.exists()

        if (hasValidGp) {
            create("greenpreneurRelease") {
                this.keyAlias = gpKeyAlias
                this.keyPassword = gpKeyPassword
                this.storeFile = gpKsFile
                this.storePassword = gpStorePassword
            }
            println("DEBUG: 'greenpreneurRelease' signing config created successfully.")
        }

        // Load fampreneur / fempreneur keys
        val famKeyAlias = keystoreProperties.getProperty("fempreneur.keyAlias") ?: keystoreProperties.getProperty("fampreneur.keyAlias")
        val famKeyPassword = keystoreProperties.getProperty("fempreneur.keyPassword") ?: keystoreProperties.getProperty("fampreneur.keyPassword")
        val famStoreFile = keystoreProperties.getProperty("fempreneur.storeFile") ?: keystoreProperties.getProperty("fampreneur.storeFile")
        val famKsFile = famStoreFile?.takeIf { it.isNotBlank() }?.let { file(it) }
        val famStorePassword = keystoreProperties.getProperty("fempreneur.storePassword") ?: keystoreProperties.getProperty("fampreneur.storePassword")
        val hasValidFam = keystorePropertiesFile.exists() &&
            famKeyAlias != null && famKeyAlias.isNotBlank() &&
            famKeyPassword != null && famKeyPassword.isNotBlank() &&
            famStoreFile != null && famStoreFile.isNotBlank() &&
            famStorePassword != null && famStorePassword.isNotBlank() &&
            famKsFile != null && famKsFile.exists()

        if (hasValidFam) {
            create("fempreneurRelease") {
                this.keyAlias = famKeyAlias
                this.keyPassword = famKeyPassword
                this.storeFile = famKsFile
                this.storePassword = famStorePassword
            }
            create("fampreneurRelease") {
                this.keyAlias = famKeyAlias
                this.keyPassword = famKeyPassword
                this.storeFile = famKsFile
                this.storePassword = famStorePassword
            }
            println("DEBUG: 'fempreneurRelease' signing config created successfully.")
        }
    }

    productFlavors {
        create("peers") {
            dimension = "product"
            applicationId = "com.peers.peersunity"
            manifestPlaceholders["appName"] = "Peers Global Unity"
            manifestPlaceholders["appScheme"] = "peersunity"
            manifestPlaceholders["appDomain"] = "peersunity.com"
            manifestPlaceholders["applicationName"] = "com.unity.unity.MyApplication"
            manifestPlaceholders["mainActivityName"] = "com.unity.unity.MainActivity"
            versionCode = peersVersionCode
            versionName = peersVersionName
            if (signingConfigs.findByName("peersRelease") != null) {
                signingConfig = signingConfigs.getByName("peersRelease")
            } else if (signingConfigs.findByName("release") != null) {
                signingConfig = signingConfigs.getByName("release")
            }
        }
        create("greenpreneur") {
            dimension = "product"
            applicationId = "com.unity.greenpreneur"
            manifestPlaceholders["appName"] = "Greenpreneur"
            manifestPlaceholders["appScheme"] = "greenpreneur"
            manifestPlaceholders["appDomain"] = "unity.greenpreneur.in"
            manifestPlaceholders["applicationName"] = "com.unity.greenpreneur.MyApplication"
            manifestPlaceholders["mainActivityName"] = "com.unity.greenpreneur.MainActivity"
            versionCode = greenpreneurVersionCode
            versionName = greenpreneurVersionName
            if (signingConfigs.findByName("greenpreneurRelease") != null) {
                signingConfig = signingConfigs.getByName("greenpreneurRelease")
            } else if (signingConfigs.findByName("release") != null) {
                signingConfig = signingConfigs.getByName("release")
            }
        }
        create("fempreneur") {
            dimension = "product"
            applicationId = "com.unity.fempreneur"
            manifestPlaceholders["appName"] = "Fempreneur Unity"
            manifestPlaceholders["appScheme"] = "fampreneur"
            manifestPlaceholders["appDomain"] = "unity.fempreneur.club"
            manifestPlaceholders["applicationName"] = "com.unity.fampreneur.MyApplication"
            manifestPlaceholders["mainActivityName"] = "com.unity.fampreneur.MainActivity"
            versionCode = fampreneurVersionCode
            versionName = fampreneurVersionName
            if (signingConfigs.findByName("fempreneurRelease") != null) {
                signingConfig = signingConfigs.getByName("fempreneurRelease")
            } else if (signingConfigs.findByName("fampreneurRelease") != null) {
                signingConfig = signingConfigs.getByName("fampreneurRelease")
            } else if (signingConfigs.findByName("release") != null) {
                signingConfig = signingConfigs.getByName("release")
            }
        }
    }

    buildTypes {
        debug {
            applicationIdSuffix = ".dev"
            manifestPlaceholders["appName"] = "Unity Dev"
        }
        release {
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
        
        val appName = when (flavorName) {
            "fempreneur", "fampreneur" -> if (buildTypeName == "debug") "Fempreneur Dev" else "Fempreneur Unity"
            "greenpreneur" -> if (buildTypeName == "debug") "Greenpreneur Dev" else "Greenpreneur"
            else -> if (buildTypeName == "debug") "Unity Dev" else "Peers Global Unity"
        }
        
        val appScheme = when (flavorName) {
            "fempreneur", "fampreneur" -> "fempreneur"
            "greenpreneur" -> "greenpreneur"
            else -> "peersunity"
        }

        val appDomain = when (flavorName) {
            "fempreneur", "fampreneur" -> if (buildTypeName == "debug") "dev.fempreneur.club" else "unity.fempreneur.club"
            "greenpreneur" -> "unity.greenpreneur.in"
            else -> if (buildTypeName == "debug") "dev.peersunity.com" else "peersunity.com"

        // Override debug display name and domain for dev builds if needed
        if (buildTypeName == "debug") {
            val debugAppName = when (flavorName) {
                "fampreneur" -> "Fempreneur Dev"
                "greenpreneur" -> "Greenpreneur Dev"
                else -> "Unity Dev"
            }
            val debugAppDomain = when (flavorName) {
                "fampreneur" -> "dev.fempreneur.club"
                "greenpreneur" -> "unity.greenpreneur.in"
                else -> "dev.peersunity.com"
            }
            variant.mergedFlavor.manifestPlaceholders["appName"] = debugAppName
            variant.mergedFlavor.manifestPlaceholders["appDomain"] = debugAppDomain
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
    // Glide for image caching and lazy loading
    implementation("com.github.bumptech.glide:glide:4.16.0")
    annotationProcessor("com.github.bumptech.glide:compiler:4.16.0")
    
    // Core Library Desugaring for Java 8+ features (required by flutter_local_notifications)
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

configurations.all {
    resolutionStrategy {
        force("androidx.annotation:annotation-experimental:1.4.1")
    }
}

