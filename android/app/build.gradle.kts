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

// Use the same resolved ID for the release manifest and its build guard.
//
// A property that is missing, blank or whitespace resolves to null rather than
// to an empty string: an empty placeholder would reach the merged manifest as
// com.google.android.gms.ads.APPLICATION_ID="" and the Google Mobile Ads SDK
// throws on first init, so a release would install and then die on the first ad.
// The refusal below stops the build instead.
val releaseAdmobAppId: String? = providers.gradleProperty("ADMOB_APP_ID_ANDROID")
    .map { it.trim() }
    .orNull
    ?.takeIf { it.isNotEmpty() }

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
        debug {
            manifestPlaceholders["admobApplicationId"] = "ca-app-pub-3940256099942544~3347511713"
        }
        // Profile (AOT, debug signing) is used for emulator evidence
        // recordings; without the placeholder the manifest merger fails.
        getByName("profile") {
            manifestPlaceholders["admobApplicationId"] = "ca-app-pub-3940256099942544~3347511713"
        }
        release {
            if (releaseAdmobAppId == null &&
                gradle.startParameter.taskNames.any { it.contains("Release", true) }) {
                throw GradleException(
                    "ADMOB: a release build needs ADMOB_APP_ID_ANDROID " +
                        "(-PADMOB_APP_ID_ANDROID=<this app's app id>). There is no test-id fallback."
                )
            }
            manifestPlaceholders["admobApplicationId"] = releaseAdmobAppId ?: ""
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

// Refuse an invalid AdMob ID before processing or packaging a release.
val requireAdmobAppIdForRelease by tasks.registering {
    inputs.property("admobAppId", releaseAdmobAppId ?: "")
    doLast {
        val id = inputs.properties.getValue("admobAppId") as String
        if (id.isEmpty() ||
            !id.matches(Regex("ca-app-pub-[0-9]{16}~[0-9]{10}")) ||
            id.startsWith("ca-app-pub-3940256099942544~")
        ) {
            throw GradleException(
                "Release build refused: a real AdMob app ID is required via " +
                    "-PADMOB_APP_ID_ANDROID. An empty, malformed or test id " +
                    "would ship a build whose ads crash on first init."
            )
        }
    }
}

tasks.matching {
    it.name == "preReleaseBuild" || it.name == "assembleRelease" || it.name == "bundleRelease"
}.configureEach { dependsOn(requireAdmobAppIdForRelease) }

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
