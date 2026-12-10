plugins {
    alias(libs.plugins.android.application)
    alias(libs.plugins.kotlin.compose)
}

android {
    namespace = "org.openbot.pilot"
    // AndroidX/Compose from BOM 2026.12 require compileSdk 37 (targetSdk stays 36).
    compileSdk { version = release(37) { minorApiLevel = 2 } }

    defaultConfig {
        applicationId = "org.openbot.pilot"
        minSdk = 24
        targetSdk = 36
        versionCode = 1
        versionName = "0.1"
        // Xiaomi 14T; ExecuTorch ships arm64 only anyway.
        ndk { abiFilters += listOf("arm64-v8a") }
    }

    buildFeatures { compose = true }
}

dependencies {
    implementation(platform(libs.compose.bom))
    implementation(libs.compose.ui)
    implementation(libs.compose.material3)
    implementation(libs.activity.compose)
    implementation(libs.camera.camera2)
    implementation(libs.camera.lifecycle)
    implementation(libs.camera.compose)
    implementation(libs.litert)
    // Without it Accelerator.GPU silently runs on the CPU.
    implementation(libs.litert.gpu)
    implementation(libs.usb.serial)
}
