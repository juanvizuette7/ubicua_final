import com.android.build.gradle.LibraryExtension
import org.jetbrains.kotlin.gradle.tasks.KotlinCompile

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}

subprojects {
    plugins.withId("com.android.library") {
        if (name == "flutter_blue") {
            extensions.configure(LibraryExtension::class.java) {
                namespace = "com.pauldemarco.flutterblue"
            }
        } else if (name == "qr_code_scanner") {
            extensions.configure(LibraryExtension::class.java) {
                namespace = "net.touchcapture.qr.flutterqr"
            }
        }
    }

    plugins.withId("kotlin-android") {
        if (name == "qr_code_scanner") {
            tasks.withType(KotlinCompile::class.java).configureEach {
                kotlinOptions.jvmTarget = "1.8"
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
