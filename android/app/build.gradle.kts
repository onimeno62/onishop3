import java.io.File

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// ---------------------------------------------------------------------------
// Release signing (issue #31) — fail-closed, environment-only credentials.
//
// The four ONISHOP_RELEASE_* variables come exclusively from GitHub Actions
// Secrets (decoded by the manual release workflow into the runner's temp
// directory) or from the owner's own secure local environment. Nothing is
// ever read from a Git-tracked file, no keystore/password/alias is stored in
// the repository, and the release build type NEVER falls back to the debug
// signing key. While the variables are absent, debug builds keep working
// untouched and any release-artifact build aborts with an explicit message
// naming every missing variable (values are never printed).
// Owner setup guide: docs/release/release-signing.md.
// ---------------------------------------------------------------------------
val releaseKeystorePath: String? = System.getenv("ONISHOP_RELEASE_KEYSTORE_PATH")
val releaseKeystorePassword: String? = System.getenv("ONISHOP_RELEASE_KEYSTORE_PASSWORD")
val releaseKeyAlias: String? = System.getenv("ONISHOP_RELEASE_KEY_ALIAS")
val releaseKeyPassword: String? = System.getenv("ONISHOP_RELEASE_KEY_PASSWORD")

val requiredReleaseSigningVariables: Map<String, String?> = mapOf(
    "ONISHOP_RELEASE_KEYSTORE_PATH" to releaseKeystorePath,
    "ONISHOP_RELEASE_KEYSTORE_PASSWORD" to releaseKeystorePassword,
    "ONISHOP_RELEASE_KEY_ALIAS" to releaseKeyAlias,
    "ONISHOP_RELEASE_KEY_PASSWORD" to releaseKeyPassword,
)
val releaseSigningConfigured =
    requiredReleaseSigningVariables.values.all { !it.isNullOrBlank() }

android {
    namespace = "io.onimeno62.onishop"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "io.onimeno62.onishop"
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
    }

    signingConfigs {
        if (releaseSigningConfigured) {
            create("release") {
                // Credentials only ever come from the secure environment; the
                // keystore file itself lives OUTSIDE the repository (the
                // release workflow decodes the registered Secret into the
                // runner's temp directory and deletes it afterwards).
                storeFile = File(releaseKeystorePath!!)
                storePassword = releaseKeystorePassword
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
            }
        }
    }

    buildTypes {
        release {
            // Issue #31 acceptance: a release build must never use the debug
            // signing key. With the credential set configured, the release
            // signing config signs the artifact; without it, no signing
            // config is attached at all and the task-graph guard below
            // aborts the build BEFORE any (unsigned or debug-signed) file is
            // produced.
            signingConfig = if (releaseSigningConfigured) {
                signingConfigs.getByName("release")
            } else {
                null
            }
        }
    }
}

// Fail fast, with the exact missing-variable names, when a release artifact
// is requested without the full credential set. Debug-only graphs (for
// example the CI android-compile job) contain no Release tasks and keep
// building exactly as before.
if (!releaseSigningConfigured) {
    val missingVariables =
        requiredReleaseSigningVariables.filterValues { it.isNullOrBlank() }.keys
    gradle.taskGraph.whenReady {
        if (allTasks.any { it.name.contains("Release") }) {
            throw GradleException(
                "Release signing is not configured, so no release artifact " +
                    "can be built. Export $missingVariables (GitHub Actions " +
                    "Secrets for the manual release workflow, or your secure " +
                    "local environment). The release build never uses the " +
                    "debug signing key. Setup guide: " +
                    "docs/release/release-signing.md."
            )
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
