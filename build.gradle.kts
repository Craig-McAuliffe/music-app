plugins {
    alias(libs.plugins.kotlinJvm) apply false
    alias(libs.plugins.composeCompiler) apply false
    alias(libs.plugins.androidApplication) apply false
}

// Lock every resolved dependency version (see .github/workflows/lock-deps.yml).
subprojects {
    dependencyLocking { lockAllConfigurations() }
}
