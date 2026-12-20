import com.google.firebase.crashlytics.buildtools.gradle.CrashlyticsExtension

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    id("com.google.firebase.crashlytics")
    // END: FlutterFire Configuration
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.snmac.studio_chance"
    // flutter_local_notifications 23과 그 의존성 androidx.core 1.19가 compileSdk 37을 요구한다.
    // Flutter 기본값(flutter.compileSdkVersion, 3.50.3 기준 36)이 37 이상이 되면 되돌린다.
    // targetSdk는 바꾸지 않는다 — compileSdk는 빌드에 쓰는 API 수준일 뿐 앱 동작을 바꾸지 않는다
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // flutter_local_notifications가 java.time API를 사용하므로 desugaring 필요
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.snmac.studio_chance"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // AGP 9부터 기본으로 꺼져 있다. 아래 플레이버의 resValue(app_name)에 필요하다
    buildFeatures {
        resValues = true
    }

    flavorDimensions += "env"
    productFlavors {
        create("dev") {
            dimension = "env"
            applicationIdSuffix = ".dev"
            resValue("string", "app_name", "Studio Chance (Dev)")
        }
        create("prod") {
            dimension = "env"
            resValue("string", "app_name", "Studio Chance")
        }
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            signingConfig = signingConfigs.getByName("debug")

            // CI는 가짜 Firebase 설정(.github/scripts/firebase_stubs.sh)으로 빌드해 매핑 파일을 올릴 곳이 없다
            configure<CrashlyticsExtension> {
                mappingFileUploadEnabled = System.getenv("CI") != "true"
            }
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

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}
