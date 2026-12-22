import java.util.Base64
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// ---------------------------------------------------------------------------
// Flavors dev / staging / prod (BK-037, BK-081, docs/12-architecture.md 7.1).
// The ID suffixes are the same as AppConfig.applicationId in Dart.
// ---------------------------------------------------------------------------

class BinaaFlavor(val idSuffix: String?, val label: String)

val binaaFlavors = mapOf(
    "dev" to BinaaFlavor(".dev", "@string/app_name_dev"),
    "staging" to BinaaFlavor(".staging", "@string/app_name_staging"),
    "prod" to BinaaFlavor(null, "@string/app_name"),
)

// The --dart-define values, as the Flutter tool hands them to Gradle.
val dartDefines: Map<String, String> =
    (findProperty("dart-defines") as String?).orEmpty()
        .split(",")
        .filter { it.isNotEmpty() }
        .map { String(Base64.getDecoder().decode(it)) }
        .associate { it.substringBefore("=") to it.substringAfter("=", "") }

// The flavor the Dart code will run as: same rule as AppConfig.flavorFor.
val dartFlavor: String =
    listOf("BINAA_FLAVOR", "FLUTTER_APP_FLAVOR")
        .map { dartDefines[it].orEmpty().trim() }
        .firstOrNull { it.isNotEmpty() }
        ?.takeIf { it in binaaFlavors }
        ?: "dev"

// A plain `flutter run` or `flutter build apk` (no --flavor) asks for a task
// without a flavor name and then looks for app-debug.apk. For these builds no
// product flavors are declared: the app gets the ID and the name of
// dartFlavor, which is dev when there are no defines.
val plainFlutterBuild: Boolean =
    gradle.startParameter.taskNames.any {
        Regex("^(:?app:)?(assemble|bundle|install)(Debug|Profile|Release)$").matches(it)
    }

// ---------------------------------------------------------------------------
// Release signing (BK-081, docs/release.md). Environment variables win over
// android/key.properties; neither is ever in the repository.
// ---------------------------------------------------------------------------

val keyProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}

val signingValues: Map<String, String?> =
    mapOf(
        "storeFile" to "BINAA_KEYSTORE_FILE",
        "storePassword" to "BINAA_KEYSTORE_PASSWORD",
        "keyAlias" to "BINAA_KEY_ALIAS",
        "keyPassword" to "BINAA_KEY_PASSWORD",
    ).mapValues { (property, variable) ->
        System.getenv(variable)?.takeIf { it.isNotBlank() }
            ?: keyProperties.getProperty(property)?.takeIf { it.isNotBlank() }
    }

val missingSigningValues = signingValues.filterValues { it == null }.keys
val hasReleaseKey = missingSigningValues.isEmpty()

android {
    namespace = "com.binaacenter.mobile"
    // BK-136: flutter_local_notifications needs 37 (Flutter's default is 36).
    compileSdk = maxOf(flutter.compileSdkVersion, 37)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // BK-136: flutter_local_notifications uses newer Java time classes.
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // D21 (user, 2026-12-22). Never change it after the first store upload.
        applicationId = "com.binaacenter.mobile"
        // Fixed (NFR-DEV-06, docs/12-architecture.md 16): Android 7.0. A new
        // Flutter version must not drop older phones without a decision.
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        if (plainFlutterBuild) {
            val flavor = binaaFlavors.getValue(dartFlavor)
            applicationIdSuffix = flavor.idSuffix
            manifestPlaceholders["appLabel"] = flavor.label
        }
    }

    if (!plainFlutterBuild) {
        flavorDimensions += "environment"
        productFlavors {
            binaaFlavors.forEach { (name, flavor) ->
                create(name) {
                    dimension = "environment"
                    applicationIdSuffix = flavor.idSuffix
                    manifestPlaceholders["appLabel"] = flavor.label
                }
            }
        }
    }

    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                // A relative path starts at the android/ folder.
                storeFile = rootProject.file(signingValues.getValue("storeFile")!!)
                storePassword = signingValues.getValue("storePassword")
                keyAlias = signingValues.getValue("keyAlias")
                keyPassword = signingValues.getValue("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Without a release key: debug key, with a warning or a failure below.
            signingConfig = signingConfigs.getByName(if (hasReleaseKey) "release" else "debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

flutter {
    source = "../.."
}

// Checks of the build that was asked for, before anything is compiled.
gradle.taskGraph.whenReady {
    val appTask = Regex("^(assemble|bundle)(Dev|Staging|Prod)?(Debug|Profile|Release)$")
    allTasks.filter { it.project == project }.forEach { task ->
        val (kind, nativeName, buildType) =
            appTask.matchEntire(task.name)?.destructured ?: return@forEach
        val flavor = nativeName.lowercase().ifEmpty { dartFlavor }

        if (flavor != dartFlavor) {
            throw GradleException(
                "The native flavor is '$flavor' but the Dart code would run as '$dartFlavor'. " +
                    "Use both: --flavor $flavor --dart-define-from-file=config/$flavor.json",
            )
        }

        if (buildType != "Release" || hasReleaseKey) return@forEach
        // An app bundle only makes sense for a store. For an APK that will be
        // handed out, set BINAA_STORE_BUILD=true to get the same check.
        val forStore =
            (kind == "bundle" && flavor == "prod") ||
                System.getenv("BINAA_STORE_BUILD") == "true"
        val reason = "No release key: ${missingSigningValues.joinToString()} not set in " +
            "android/key.properties or in the environment (docs/release.md)."
        if (forStore) {
            throw GradleException("$reason A build for a store or for families must be signed with it.")
        }
        // quiet: the Flutter tool runs Gradle with -q, which hides warnings.
        logger.quiet(
            "WARNING: $reason This $flavor release build is signed with the DEBUG key: " +
                "for local tests only, do not hand it out.",
        )
    }
}
