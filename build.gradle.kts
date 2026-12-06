plugins {
    java
    alias(libs.plugins.spotless)
}

group = "io.github.danielcorrea96"
version = "2.0.0"

java {
    toolchain {
        languageVersion = JavaLanguageVersion.of(21)
    }
}

repositories {
    mavenCentral()
}

// Formato mínimo (ver docs/CONVENTIONS.md): ./gradlew spotlessApply lo corrige, spotlessCheck lo verifica en CI.
spotless {
    java {
        target("src/**/*.java")
        importOrder()
        removeUnusedImports()
        trimTrailingWhitespace()
        leadingTabsToSpaces(4)
        endWithNewline()
    }
    format("karate") {
        target("src/**/*.feature", "src/**/*.js", "src/**/*.json", "src/**/*.csv", "src/**/*.xml")
        trimTrailingWhitespace()
        leadingTabsToSpaces(2)
        endWithNewline()
    }
}

dependencies {
    testImplementation(platform(libs.junit.bom))
    testImplementation(libs.karate.junit6)
    testImplementation(libs.junit.jupiter)
    testImplementation(libs.assertj.core)
    testRuntimeOnly(libs.junit.platform.launcher)
    testRuntimeOnly(libs.logback.classic)
}

tasks.withType<JavaCompile>().configureEach {
    options.encoding = "UTF-8"
    options.compilerArgs.addAll(listOf("-parameters", "-Xlint:deprecation"))
}

// Propiedades que se pueden pasar por línea de comandos: ./gradlew test -Dkarate.env=ci -Dkarate.tags=@mock
val forwardedProperties = listOf("karate.env", "karate.tags", "karate.threads")

tasks.test {
    useJUnitPlatform()
    forwardedProperties.forEach { key ->
        System.getProperty(key)?.let { systemProperty(key, it) }
    }
    // Las APIs externas cambian sin avisar: los tests nunca se dan por UP-TO-DATE.
    outputs.upToDateWhen { false }
    testLogging {
        events("passed", "skipped", "failed")
        showStandardStreams = false
        exceptionFormat = org.gradle.api.tasks.testing.logging.TestExceptionFormat.FULL
    }
}
