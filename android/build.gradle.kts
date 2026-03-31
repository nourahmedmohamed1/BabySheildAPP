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

// Fix for flutter_bluetooth_serial and other plugins:
// Inject namespace early and force compileSdk via deferred configuration
subprojects {
    plugins.withId("com.android.library") {
        val android = extensions.getByType(com.android.build.gradle.LibraryExtension::class.java)
        if (android.namespace.isNullOrEmpty()) {
            val manifest = file("${projectDir}/src/main/AndroidManifest.xml")
            if (manifest.exists()) {
                val pkg = Regex("""package\s*=\s*"([^"]+)"""")
                    .find(manifest.readText())?.groupValues?.get(1)
                if (!pkg.isNullOrEmpty()) {
                    android.namespace = pkg
                }
            }
        }
        android.compileSdk = 36
    }
}

// Fallback: force compileSdk 36 for all library subprojects after evaluation.
// This catches plugins whose android{} block overrides the value set above.
// Skip :app since it's already evaluated due to evaluationDependsOn(":app").
subprojects {
    if (name != "app") {
        afterEvaluate {
            if (plugins.hasPlugin("com.android.library")) {
                val android = extensions.getByType(com.android.build.gradle.LibraryExtension::class.java)
                android.compileSdk = 36
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
