import java.util.Properties
import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val clavesLocales = Properties().apply {
    val archivo = rootProject.file("local.properties")
    if (archivo.exists()) archivo.inputStream().use { load(it) }
}

android {
    namespace = "com.agrocom.agroya"
    // permission_handler_android exige compilar contra la API 37 (con AGP 9 el
    // chequeo de metadatos AAR lo hace cumplir). targetSdk no cambia.
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    // AGP 9 apaga resValue por defecto; los flavors lo usan para app_name.
    buildFeatures {
        resValues = true
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        applicationId = "com.agrocom.agroya"
        // Android 10 — el RC del dron DJI Agras (flavor operador) no sube de acá.
        // No bajar sin confirmar hardware; no subir sin confirmar que el RC lo tolera.
        minSdk = 29
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // Clave de Google Maps: sale de android/local.properties
        // (MAPS_API_KEY=..., fuera de git) o de la variable de entorno del
        // mismo nombre. Sin ella el build sigue y el mapa queda gris.
        manifestPlaceholders["mapsApiKey"] = clavesLocales.getProperty("MAPS_API_KEY")
            ?: System.getenv("MAPS_API_KEY")
            ?: ""
    }

    flavorDimensions += "rol"

    productFlavors {
        create("operador") {
            dimension = "rol"
            applicationIdSuffix = ".operador"
            resValue(type = "string", name = "app_name", value = "AgroYa Operador")
        }
        create("cliente") {
            dimension = "rol"
            applicationIdSuffix = ".cliente"
            resValue(type = "string", name = "app_name", value = "AgroYa")
        }
    }

    // Firma de release: todo viene de variables de entorno o propiedades de
    // Gradle (-P / ~/.gradle/gradle.properties). Nunca hay un keystore ni
    // contraseñas en el repo — ver docs/seguridad/firma-release.md. Sin esas
    // variables el release queda sin firmar (no se firma con la clave debug).
    fun secreto(nombre: String): String? =
        System.getenv(nombre) ?: (project.findProperty(nombre) as String?)

    val almacen = secreto("AGROCOM_KEYSTORE_FILE")
    val firmaConfigurada =
        almacen != null &&
            secreto("AGROCOM_KEYSTORE_PASSWORD") != null &&
            secreto("AGROCOM_KEY_ALIAS") != null &&
            secreto("AGROCOM_KEY_PASSWORD") != null

    if (firmaConfigurada) {
        signingConfigs {
            create("release") {
                storeFile = file(almacen!!)
                storePassword = secreto("AGROCOM_KEYSTORE_PASSWORD")
                keyAlias = secreto("AGROCOM_KEY_ALIAS")
                keyPassword = secreto("AGROCOM_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            if (firmaConfigurada) {
                signingConfig = signingConfigs.getByName("release")
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget.set(JvmTarget.JVM_17)
    }
}

flutter {
    source = "../.."
}

dependencies {
    // flutter_local_notifications (HU-62, avisos locales) exige desugaring habilitado.
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    // local_auth (desbloqueo con huella o rostro, ADR 0026): el aviso del sistema
    // exige un tema AppCompat, y sus recursos deben estar en la app.
    implementation("androidx.appcompat:appcompat:1.7.0")
}
