import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.omniserv.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Definitivo (D.6): una vez publicado en Google Play ya no se puede cambiar.
        applicationId = "com.omniserv.app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        // flutter_secure_storage 11 (tokens en el Keystore, F2.2) requiere Android 7.0 (API 24).
        minSdk = maxOf(24, flutter.minSdkVersion)
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        // APK por plantilla (D.14): `-Pplantilla=salon` cambia el nombre de la app y agrega
        // un sufijo al applicationId para que varias plantillas convivan en el mismo teléfono.
        // Sin la propiedad se compila la app general (com.omniserv.app, "OmniServ").
        // Va junto con --dart-define=PLANTILLA=<id> (ver scripts/build-plantillas.sh).
        val plantilla = (project.findProperty("plantilla") as String?)?.trim().orEmpty()
        val nombres = mapOf(
            "salon" to "OmniServ Salón",
            "mostrador" to "OmniServ Mostrador",
            "restaurante" to "OmniServ Restaurante",
            "inventario" to "OmniServ Inventario",
        )
        if (plantilla.isNotEmpty() && plantilla != "general") {
            val nombre = nombres[plantilla]
                ?: throw GradleException("Plantilla desconocida: $plantilla (usa: ${nombres.keys.joinToString()})")
            applicationIdSuffix = ".$plantilla"
            manifestPlaceholders["appLabel"] = nombre
            // Ícono propio de cada plantilla (scripts/iconos/generar_iconos.py).
            manifestPlaceholders["appIcon"] = "@mipmap/ic_launcher_$plantilla"
        } else {
            manifestPlaceholders["appLabel"] = "OmniServ"
            manifestPlaceholders["appIcon"] = "@mipmap/ic_launcher"
        }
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
