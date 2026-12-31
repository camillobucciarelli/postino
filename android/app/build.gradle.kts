import java.util.Base64

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// The value of --dart-define=[name]; null without one.
fun dartDefine(name: String): String? = (project.findProperty("dart-defines") as String? ?: "")
    .split(",")
    .filter { it.isNotEmpty() }
    .map { String(Base64.getDecoder().decode(it)) }
    .firstOrNull { it.startsWith("$name=") }
    ?.substringAfter("=")
    ?.ifEmpty { null }

// The OAuth callback schemes below come from these, never committed: the reversed client ID of Google,
// msal<client ID> of Microsoft, db-<App key> of Dropbox.
val googleClientId = dartDefine("GOOGLE_CLIENT_ID")?.removeSuffix(".apps.googleusercontent.com")
val microsoftClientId = dartDefine("MICROSOFT_CLIENT_ID")
val dropboxAppKey = dartDefine("DROPBOX_APP_KEY")

android {
    namespace = "com.cbucciarelli.postino"
    // flutter_local_notifications 23 e androidx.core 1.19 compilano contro le API 37; il target resta quello di Flutter.
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // flutter_local_notifications (#39) needs core library desugaring.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.cbucciarelli.postino"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["googleAuthScheme"] =
            googleClientId?.let { "com.googleusercontent.apps.$it" } ?: "com.cbucciarelli.postino.oauth"
        manifestPlaceholders["microsoftAuthScheme"] =
            microsoftClientId?.let { "msal$it" } ?: "com.cbucciarelli.postino.microsoft"
        manifestPlaceholders["dropboxAuthScheme"] =
            dropboxAppKey?.let { "db-$it" } ?: "com.cbucciarelli.postino.dropbox"
        // llamadart has no armeabi-v7a runtime (ADR 0015): ship only 64-bit ABIs.
        ndk { abiFilters += listOf("arm64-v8a", "x86_64") }
    }

    // The Flutter plugin re-adds armeabi-v7a to abiFilters (its default targets), so also drop it at packaging.
    packaging { jniLibs { excludes += "lib/armeabi-v7a/**" } }

    buildTypes {
        release {
            // The release pipeline (officina) replaces it with the upload key, which Gradle never sees.
            signingConfig = signingConfigs.getByName("debug")
        }
    }

    // The two distributions (#345, ADR 0023): `site`, the sideloaded APK on R2 (#121), and `store`, Google Play, with
    // the same applicationId. `--flavor store` sets appFlavor (no update notice); src/store drops the permission of
    // the one-tap battery dialog, a Play policy matter. Every Android build names its flavor, `--flavor site` too.
    flavorDimensions += "distribution"
    productFlavors {
        create("site") { dimension = "distribution" }
        create("store") { dimension = "distribution" }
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
    // flutter_local_notifications (#39): the desugaring library its README asks for.
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
