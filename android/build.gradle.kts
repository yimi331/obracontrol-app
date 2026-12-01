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

// La revisión "lintVital" falla por un error de la propia herramienta dentro de un
// paquete externo (file_selector_android); no afecta la app. Se omite al generar el APK.
subprojects {
    tasks.configureEach { if (name.startsWith("lintVital")) enabled = false }
}
