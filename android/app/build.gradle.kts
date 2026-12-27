import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// ID do app no AdMob: fica no android/local.properties, que não vai para o
// git. Sem ele, usa o ID de teste do Google. Veja docs/anuncios.md.
val localProperties = Properties().apply {
    val file = rootProject.file("local.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}
val admobAppId: String = localProperties.getProperty("admob.appId")
    ?: "ca-app-pub-3940256099942544~3347511713"

// Chave de envio da Play Store: o caminho e a senha ficam no
// android/key.properties, que não vai para o git (modelo em
// android/key.properties.example). Sem ele, o release usa a chave de debug,
// que a Play recusa. Veja docs/assinatura.md.
val keyProperties = Properties().apply {
    val file = rootProject.file("key.properties")
    if (file.exists()) file.inputStream().use { load(it) }
}
val hasUploadKey = keyProperties.getProperty("storeFile") != null

android {
    namespace = "com.thymont.ludo"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.thymont.ludo"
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
        manifestPlaceholders["admobAppId"] = admobAppId
    }

    // Dois apps que convivem no mesmo celular: "V-Ludo Dev", ligado ao
    // servidor de testes, e "V-Ludo", o dos jogadores. Escolha no build:
    // flutter run --flavor dev | flutter build apk --flavor prod
    flavorDimensions += "ambiente"
    productFlavors {
        create("dev") {
            dimension = "ambiente"
            applicationIdSuffix = ".dev"
            versionNameSuffix = "-dev"
            manifestPlaceholders["appName"] = "V-Ludo Dev"
            manifestPlaceholders["inviteHost"] = "dev.vludo.com.br"
        }
        create("prod") {
            dimension = "ambiente"
            manifestPlaceholders["appName"] = "V-Ludo"
            manifestPlaceholders["inviteHost"] = "vludo.com.br"
        }
    }

    signingConfigs {
        if (hasUploadKey) {
            create("upload") {
                storeFile = file(keyProperties.getProperty("storeFile"))
                storePassword = keyProperties.getProperty("storePassword")
                keyAlias = keyProperties.getProperty("keyAlias")
                keyPassword = keyProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName(
                if (hasUploadKey) "upload" else "debug"
            )
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    // O mesmo SDK que o pacote games_services usa; aqui só para iniciá-lo no
    // LudoApplication.
    implementation("com.google.android.gms:play-services-games-v2:21.0.0")
}

flutter {
    source = "../.."
}
