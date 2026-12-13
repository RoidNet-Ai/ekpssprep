import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Firebase plugins are applied only when google-services.json is present
// (the app builds and runs fully without Firebase; see AppConfig.firebaseEnabled).
val hasGoogleServices = file("google-services.json").exists()
if (hasGoogleServices) {
    apply(plugin = "com.google.gms.google-services")
    apply(plugin = "com.google.firebase.crashlytics")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystorePropertiesFile.inputStream().use { keystoreProperties.load(it) }
}

android {
    namespace = "com.roidnet.ekpssprep"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    lint {
        checkReleaseBuilds = false
    }

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.roidnet.ekpssprep"
        minSdk = 23
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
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

    buildTypes {
        // AdMob app id: Google's public test id unless the pipeline passes
        // -PADMOB_APP_ID_ANDROID=ca-app-pub-xxxx~yyyy (real id, release only).
        val admobTestId = "ca-app-pub-3940256099942544~3347511713"
        // takeIf, not ?:: a property that arrives as an empty string is treated as
        // missing, because "?: " alone only fires on null and let "" through, which
        // made MobileAds throw at start before any app code ran.
        val admobAppId = (project.findProperty("ADMOB_APP_ID_ANDROID") as String?)
            ?.takeIf { it.isNotEmpty() } ?: admobTestId
        debug {
            manifestPlaceholders["admobApplicationId"] = admobTestId
        }
        // Profile (AOT, debug signing) is used for emulator evidence
        // recordings; without the placeholder the manifest merger fails.
        getByName("profile") {
            manifestPlaceholders["admobApplicationId"] = admobTestId
        }
        release {
            manifestPlaceholders["admobApplicationId"] = admobAppId
            // A release build must not ship an empty or Google-test AdMob app id.
            // An empty id throws at MobileAds init before any app code runs, and the
            // test id earns nothing while looking like it works. Fail the build here.
            if (gradle.startParameter.taskNames.any { it.contains("elease") } &&
                (admobAppId.isBlank() || admobAppId == admobTestId)
            ) {
                throw GradleException(
                    "Release build refused: AdMob app id resolves to '" + admobAppId + "'"
                )
            }
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
            // Release key comes from CI secrets only; falls back to debug signing for test builds.
            signingConfig = if (keystorePropertiesFile.exists()) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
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

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
