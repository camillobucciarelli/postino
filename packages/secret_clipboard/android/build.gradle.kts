group = "com.cbucciarelli.secret_clipboard"
version = "1.0"

plugins {
    // Its version is the app's (android/settings.gradle.kts). Java only: no Kotlin plugin to keep in step.
    id("com.android.library")
}

android {
    namespace = "com.cbucciarelli.secret_clipboard"
    compileSdk = 36

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        minSdk = 24
    }
}
