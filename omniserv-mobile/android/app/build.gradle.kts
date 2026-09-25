import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.omniserv.omniserv_mobile"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.omniserv.omniserv_mobile"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        // flutter_secure_storage 11 (tokens en el Keystore, F2.2) requiere Android 7.0 (API 24).
        minSdk = maxOf(24, flutter.minSdkVersion)
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Firma de release con la keystore PROPIA del negocio (hallazgo H7, tarea F2.3).
    // Antes el release se firmaba con la clave de debug (pública y compartida por todos).
    // Datos en android/key.properties (NO versionado) o en variables de entorno para CI:
    //   storeFile=/ruta/omniserv-release.jks  storePassword=...  keyAlias=omniserv  keyPassword=...
    val keyProps = Properties().apply {
        val f = rootProject.file("key.properties")
        if (f.exists()) FileInputStream(f).use { load(it) }
    }
    fun signingValue(prop: String, env: String): String? =
        (keyProps.getProperty(prop) ?: System.getenv(env))?.takeIf { it.isNotBlank() }
    val releaseStoreFile = signingValue("storeFile", "OMNISERV_KEYSTORE")

    signingConfigs {
        if (releaseStoreFile != null) {
            create("release") {
                storeFile = file(releaseStoreFile)
                storePassword = signingValue("storePassword", "OMNISERV_KEYSTORE_PASSWORD")
                keyAlias = signingValue("keyAlias", "OMNISERV_KEY_ALIAS")
                keyPassword = signingValue("keyPassword", "OMNISERV_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            // Sin keystore propia el build de release FALLA (nunca se firma con la de debug).
            signingConfig = signingConfigs.findByName("release")
        }
    }
}

// Falla temprano y con un mensaje claro si se intenta un release sin keystore propia.
gradle.taskGraph.whenReady {
    val wantsRelease = allTasks.any { it.name.contains("Release") && it.project == project }
    if (wantsRelease && android.signingConfigs.findByName("release") == null) {
        throw GradleException(
            "Falta la keystore de release: cree android/key.properties (storeFile, storePassword, " +
                "keyAlias, keyPassword) o defina OMNISERV_KEYSTORE*. Vea omniserv-mobile/RELEASE.md."
        )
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
