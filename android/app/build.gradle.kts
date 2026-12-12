import java.io.FileInputStream
import java.util.Properties
import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing config, loaded from android/key.properties (see
// docs/deployment/android-release.md). That file is gitignored and never
// committed. Without it a release build fails rather than silently signing
// with the debug key; pass -PallowDebugSigning=true (or set
// ORG_GRADLE_PROJECT_allowDebugSigning=true) to opt in to that for a quick
// local `flutter run --release`.
//
// -PunsignedRelease=true instead leaves the release APK unsigned, for
// builders that sign it themselves (F-Droid; see docs/deployment/fdroid/).
// It's the only way to get a release build with no key.properties and no
// debug signature, and it wins over key.properties if both are present.
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
val hasKeystoreProperties = keystorePropertiesFile.exists()
if (hasKeystoreProperties) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}
val allowDebugSigning =
    providers.gradleProperty("allowDebugSigning").orNull?.toBoolean() ?: false
val unsignedRelease =
    providers.gradleProperty("unsignedRelease").orNull?.toBoolean() ?: false
if (unsignedRelease && allowDebugSigning) {
    throw GradleException(
        "-PunsignedRelease=true and -PallowDebugSigning=true contradict each " +
            "other: pass one or the other.",
    )
}

// Checked once the task graph is known, not at configuration time: the
// release buildType is configured for debug builds too, and those must keep
// working with no key.properties.
gradle.taskGraph.whenReady {
    val buildsRelease = allTasks.any { it.project == project && it.name.contains("Release") }
    if (buildsRelease && !hasKeystoreProperties && !allowDebugSigning && !unsignedRelease) {
        throw GradleException(
            "Release build without android/key.properties. Refusing to sign " +
                "with the debug key. Create key.properties (see " +
                "docs/deployment/android-release.md), pass " +
                "-PunsignedRelease=true for an unsigned APK that something " +
                "else will sign (F-Droid), or pass -PallowDebugSigning=true " +
                "for a local, never-distributed build.",
        )
    }
}

android {
    namespace = "org.healthflare.app.innerflare"
    // flutter_local_notifications 23.x pulls in androidx.core:core 1.19.0,
    // which requires compiling against API 37+ (Flutter's own default is
    // still 36 as of this SDK). Override just compileSdk, not minSdk/
    // targetSdk: Gradle's own warning says that's independent and safe.
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // flutter_local_notifications uses java.time APIs that need desugaring
        // on API levels below 26.
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        applicationId = "org.healthflare.app.innerflare"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasKeystoreProperties) {
            create("release") {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = keystoreProperties["storeFile"]?.let { file(it) }
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            // Signs with the key in android/key.properties (see
            // docs/deployment/android-release.md). The debug-key branch is only
            // reachable with -PallowDebugSigning=true: see the taskGraph check
            // above. -PunsignedRelease=true leaves it unsigned.
            signingConfig = if (unsignedRelease) {
                null
            } else if (hasKeystoreProperties) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            // proguard-rules.pro keeps the SQLCipher native bindings alive if
            // minification is ever turned on here.
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget.set(JvmTarget.JVM_17)
    }
}

// -PabiFilters=arm64-v8a leaves out every other ABI's native code,
// including plugin AARs (SQLCipher ships ~5 MB per ABI), which
// `flutter build apk --target-platform` alone leaves in. Used for the
// per-ABI APKs attached to GitHub releases (Obtainium picks the one
// matching the phone; IzzyOnDroid caps a file at 30 MB). Unlike
// --split-per-abi it keeps the versionCode, so every per-ABI APK and the
// universal one are the same release and update each other.
// Packaging excludes, not ndk.abiFilters: with abiFilters set in
// defaultConfig the APK still carried every ABI's libsqlcipher.so.
providers.gradleProperty("abiFilters").orNull?.let { keep ->
    val all = listOf("armeabi-v7a", "arm64-v8a", "x86", "x86_64")
    val kept = keep.split(",").map { it.trim() }
    val unknown = kept - all.toSet()
    if (unknown.isNotEmpty()) {
        throw GradleException("-PabiFilters: unknown ABI(s) $unknown, expected some of $all")
    }
    android.packaging.jniLibs.excludes += all.filterNot { it in kept }.map { "lib/$it/**" }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}
