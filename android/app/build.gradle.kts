plugins {
    id("com.android.application")
}

// The iPhone app's version comes from scripts/version.sh; the release job passes its own.
val appVersion: String = providers.gradleProperty("appVersion").orNull
    ?: providers.exec { commandLine("bash", rootDir.resolve("../scripts/version.sh").path) }
        .standardOutput.asText.get().trim()
val buildNumber: Int = providers.gradleProperty("buildNumber").getOrElse("1").toInt()

require(Regex("""\d+\.\d+\.\d+""").matches(appVersion)) { "appVersion must be MAJOR.MINOR.PATCH, not $appVersion" }
val (major, minor, patch) = appVersion.split(".").map { it.toInt() }
require(minor <= 99 && patch <= 99) { "MINOR and PATCH must be below 100: $appVersion" }
require(buildNumber in 1..99) { "buildNumber must be 1 to 99: $buildNumber" }

// Set by the release job from repository secrets. Without it a release build is unsigned.
val keystore: String? = System.getenv("ANDROID_KEYSTORE_FILE")

android {
    namespace = "me.zannagh.blocwerk"
    compileSdk = 36

    defaultConfig {
        applicationId = "me.zannagh.blocwerk"
        minSdk = 24
        targetSdk = 36
        versionName = appVersion
        versionCode = major * 1_000_000 + minor * 10_000 + patch * 100 + buildNumber
    }

    signingConfigs {
        if (!keystore.isNullOrEmpty()) {
            create("release") {
                storeFile = file(keystore)
                storePassword = System.getenv("ANDROID_KEYSTORE_PASSWORD")
                keyAlias = System.getenv("ANDROID_KEY_ALIAS")
                keyPassword = System.getenv("ANDROID_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("release")
        }
    }
}

dependencies {
    implementation("com.google.androidbrowserhelper:androidbrowserhelper:2.8.0")
}
