val dotenvProperties = java.util.Properties()
val dotenvFile = file("../.env")
if (dotenvFile.exists()) {
    dotenvFile.inputStream().use(dotenvProperties::load)
}

// Mapbox's Flutter plugin resolves private Android artifacts from Mapbox's
// Maven repository. Make the secret downloads token available to every Gradle
// project before that plugin is evaluated.
val mapboxDownloadsToken =
    providers.environmentVariable("MAPBOX_DOWNLOADS_TOKEN").orNull
        ?: dotenvProperties.getProperty("MAPBOX_DOWNLOADS_TOKEN")

if (!mapboxDownloadsToken.isNullOrBlank()) {
    gradle.beforeProject {
        extra["MAPBOX_DOWNLOADS_TOKEN"] = mapboxDownloadsToken
    }
}

pluginManagement {
    val flutterSdkPath =
        run {
            val properties = java.util.Properties()
            file("local.properties").inputStream().use { properties.load(it) }
            val flutterSdkPath = properties.getProperty("flutter.sdk")
            require(flutterSdkPath != null) { "flutter.sdk not set in local.properties" }
            flutterSdkPath
        }

    includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")

    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    id("com.android.application") version "8.9.1" apply false
    id("org.jetbrains.kotlin.android") version "2.1.0" apply false
}

include(":app")
