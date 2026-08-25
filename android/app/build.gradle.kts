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
}
val appKeystorePropertiesFile = file("key.properties")
if (appKeystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(appKeystorePropertiesFile))
    println("DEBUG: Loaded app/key.properties from ${appKeystorePropertiesFile.absolutePath}")
}

fun resolveKeystoreFile(fileName: String?): File? {
    if (fileName.isNullOrBlank()) return null
    val f1 = file(fileName)
    if (f1.exists()) return f1
    val f2 = rootProject.file(fileName)
    if (f2.exists()) return f2
    val f3 = rootProject.file("app/$fileName")
    if (f3.exists()) return f3
    return f1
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
        val ksFile = resolveKeystoreFile(storeFile)
        val hasValidKeystore = (keystorePropertiesFile.exists() || appKeystorePropertiesFile.exists()) &&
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
            println("DEBUG: 'release' signing config created successfully with ${ksFile?.name}.")
        } else {
            println("DEBUG: 'release' signing config NOT created due to missing/invalid properties.")
        }

        // Load peers keys
        val peersKeyAlias = keystoreProperties.getProperty("peers.keyAlias") ?: keyAlias
        val peersKeyPassword = keystoreProperties.getProperty("peers.keyPassword") ?: keyPassword
        val peersStoreFile = keystoreProperties.getProperty("peers.storeFile") ?: storeFile
        val peersKsFile = resolveKeystoreFile(peersStoreFile)
        val peersStorePassword = keystoreProperties.getProperty("peers.storePassword") ?: storePassword
        val hasValidPeers = (keystorePropertiesFile.exists() || appKeystorePropertiesFile.exists()) &&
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
            println("DEBUG: 'peersRelease' signing config created successfully with ${peersKsFile?.name}.")
        }

        // Load greenpreneur keys
        val gpKeyAlias = keystoreProperties.getProperty("greenpreneur.keyAlias")
        val gpKeyPassword = keystoreProperties.getProperty("greenpreneur.keyPassword")
        val gpStoreFile = keystoreProperties.getProperty("greenpreneur.storeFile")
        val gpKsFile = resolveKeystoreFile(gpStoreFile)
        val gpStorePassword = keystoreProperties.getProperty("greenpreneur.storePassword")
        val hasValidGp = (keystorePropertiesFile.exists() || appKeystorePropertiesFile.exists()) &&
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
            println("DEBUG: 'greenpreneurRelease' signing config created successfully with ${gpKsFile?.name}.")
        }

        // Load fampreneur / fempreneur keys
        val famKeyAlias = keystoreProperties.getProperty("fempreneur.keyAlias") ?: keystoreProperties.getProperty("fampreneur.keyAlias")
        val famKeyPassword = keystoreProperties.getProperty("fempreneur.keyPassword") ?: keystoreProperties.getProperty("fampreneur.keyPassword")
        val famStoreFile = keystoreProperties.getProperty("fempreneur.storeFile") ?: keystoreProperties.getProperty("fampreneur.storeFile")
        val famKsFile = resolveKeystoreFile(famStoreFile)
        val famStorePassword = keystoreProperties.getProperty("fempreneur.storePassword") ?: keystoreProperties.getProperty("fampreneur.storePassword")
        val hasValidFam = (keystorePropertiesFile.exists() || appKeystorePropertiesFile.exists()) &&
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
            println("DEBUG: 'fempreneurRelease' signing config created successfully with ${famKsFile?.name}.")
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

        // Override debug display name and domain for dev builds if needed
        if (buildTypeName == "debug") {
            val debugAppName = when (flavorName) {
                "fempreneur", "fampreneur" -> "Fempreneur Dev"
                "greenpreneur" -> "Greenpreneur Dev"
                else -> "Unity Dev"
            }
            val debugAppDomain = when (flavorName) {
                "fempreneur", "fampreneur" -> "dev.fempreneur.club"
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

    lint {
        checkReleaseBuilds = false
        abortOnError = false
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

