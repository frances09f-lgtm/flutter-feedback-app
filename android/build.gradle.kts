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

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}

// Release builds run Android lint's "vital" checks on every library module.
// The bundled lint crashes on the FlutterFire Kotlin sources
// (NoSuchMethodError in JavaDocParser), which fails an otherwise good release
// build. These checks are not part of the app's own quality gate, so they are
// switched off; `flutter analyze` and the test suite cover the Dart side.
subprojects {
    tasks.configureEach {
        if (name.startsWith("lintVital")) {
            enabled = false
        }
    }
}
