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

    // The NPU runtime loads its compiler plugin and dispatch library from nativeLibraryDir,
    // which only holds the .so files when they are extracted at install.
    packaging { jniLibs { useLegacyPackaging = true } }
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
    // MediaTek NPU (Dimensity, e.g. the 14T's MT6897): compiles the model for the NPU on device.
    implementation(libs.litert.npu.mediatek)
    implementation(libs.usb.serial)
    testImplementation(libs.junit)
}
