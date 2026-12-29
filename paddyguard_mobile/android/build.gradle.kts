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
// tflite_flutter compiles its Java code for JVM 11 but never sets a Kotlin
// target, so Kotlin falls back to the JDK running Gradle (25) and the build
// fails with "Inconsistent JVM Target Compatibility". Align Kotlin with Java.
// If another plugin fails the same way, add its name to this set.
val pluginsNeedingKotlinJvm11 = setOf("tflite_flutter")
subprojects {
    if (project.name in pluginsNeedingKotlinJvm11) {
        tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinJvmCompile>().configureEach {
            compilerOptions.jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_11)
        }
    }
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
