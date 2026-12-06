package io.github.danielcorrea96.api;

import static org.assertj.core.api.Assertions.assertThat;

import io.karatelabs.core.MockServer;
import io.karatelabs.core.Runner;
import io.karatelabs.core.SuiteResult;
import java.util.regex.Pattern;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

/**
 * Punto de entrada único de la suite Karate.
 *
 * <p>Arranca el mock de la API de libros en un puerto libre, ejecuta todas las features en paralelo
 * y falla si algún escenario falla. Los informes quedan en {@code build/karate-reports/}.
 *
 * <p>Filtros desde la línea de comandos: {@code -Dkarate.tags=@mock}, {@code -Dkarate.env=ci},
 * {@code -Dkarate.threads=4}.
 */
class KarateSuiteTest {

    private static final String DEFAULT_TAGS = "~@ignore";
    private static final int DEFAULT_THREADS = 4;

    // Los tokens nunca llegan a los logs ni a los informes.
    private static final Pattern BEARER_TOKEN = Pattern.compile("Bearer [\\w.~+/-]+");
    // Cubre JSON plano y escapado en los informes: "token", \"token\" y &quot;token&quot;.
    private static final Pattern JSON_TOKEN = Pattern.compile(
            "((?:\\\\?\"|&quot;)(?:access|refresh)?[tT]oken(?:\\\\?\"|&quot;)\\s*:\\s*(?:\\\\?\"|&quot;))[\\w.~+/-]+");

    private static MockServer booksMock;

    @BeforeAll
    static void startMock() {
        booksMock = MockServer.feature("classpath:mocks/books-api.feature").port(0).start();
    }

    @AfterAll
    static void stopMock() {
        if (booksMock != null) {
            booksMock.stopAndWait();
        }
    }

    @Test
    @DisplayName("Todas las features de Karate pasan")
    void allFeaturesPass() {
        SuiteResult result = Runner.path("classpath:features")
                .tags(System.getProperty("karate.tags", DEFAULT_TAGS).split("\\s*;\\s*"))
                .karateEnv(System.getProperty("karate.env", "dev"))
                .systemProperty("mock.url", booksMock.getUrl())
                .outputMask(KarateSuiteTest::maskTokens)
                .outputDir("build/karate-reports")
                .outputJunitXml(true)
                .outputCucumberJson(true)
                .parallel(Integer.getInteger("karate.threads", DEFAULT_THREADS));

        assertThat(result.getScenarioCount())
                .as("ningún escenario coincide con los tags indicados")
                .isPositive();
        assertThat(result.getScenarioFailedCount())
                .as("escenarios fallidos; revisa build/karate-reports/karate-summary.html")
                .isZero();
    }

    private static String maskTokens(String text) {
        String masked = BEARER_TOKEN.matcher(text).replaceAll("Bearer ***");
        return JSON_TOKEN.matcher(masked).replaceAll("$1***");
    }
}
