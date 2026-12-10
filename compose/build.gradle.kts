plugins {
    id("com.android.library") version "9.3.1"
    // Kotlin itself comes from AGP 9's built-in Kotlin support. Only the Compose
    // compiler plugin has to be applied explicitly.
    id("org.jetbrains.kotlin.plugin.compose") version "2.2.20"
}

android {
    namespace = "ai.nonagentic.a2ui.compose"

    // material3-a2ui:1.0.0-alpha03 declares minCompileSdk=37, minCompileMinorSdk=1.
    compileSdk {
        version = release(37) {
            minorApiLevel = 1
        }
    }

    defaultConfig {
        minSdk {
            version = release(23)
        }
    }

    buildFeatures {
        compose = true
    }

    testOptions {
        unitTests {
            isIncludeAndroidResources = true
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
}

dependencies {
    // The upstream Compose renderer under test.
    implementation("androidx.compose.material3:material3-a2ui:1.0.0-alpha03")
    // Versions the upstream POM pins; stated explicitly so the proof is reproducible.
    implementation("androidx.compose.material3:material3:1.5.0-alpha28")
    implementation("androidx.compose.ui:ui:1.13.0-alpha03")
    implementation("androidx.a2ui.compose:compose-runtime:1.0.0-alpha03")

    testImplementation("junit:junit:4.13.2")
    testImplementation("org.robolectric:robolectric:4.18.1")
    testImplementation("androidx.compose.ui:ui-test-junit4:1.13.0-alpha03")
    debugImplementation("androidx.compose.ui:ui-test-manifest:1.13.0-alpha03")
}
