// Platform-free player logic for the Android app. Mirrored type for type by
// macos/Sources/PlayerCore (Swift); keep the two in step. No UI, no platform APIs.
plugins {
    alias(libs.plugins.kotlinJvm)
}

// Compile with JDK 21 (CI), emit Java 17 bytecode (Android-compatible).
java {
    sourceCompatibility = JavaVersion.VERSION_17
    targetCompatibility = JavaVersion.VERSION_17
}
kotlin {
    compilerOptions { jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17) }
}

dependencies {
    api(libs.kotlinx.coroutines.core)
    testImplementation(libs.junit)
}
