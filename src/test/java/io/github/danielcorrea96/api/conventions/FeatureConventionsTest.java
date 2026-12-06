package io.github.danielcorrea96.api.conventions;

import static org.assertj.core.api.Assertions.assertThat;

import java.io.IOException;
import java.io.UncheckedIOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;
import java.util.Set;
import java.util.regex.Pattern;
import java.util.stream.Stream;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

/**
 * Reglas de docs/CONVENTIONS.md comprobadas en cada {@code ./gradlew test}, sin red.
 * Si una regla cambia, se cambia aquí y en CONVENTIONS.md a la vez.
 */
class FeatureConventionsTest {

    private static final Path RESOURCES = Path.of("src/test/resources");
    private static final Path FEATURES = RESOURCES.resolve("features");
    private static final Path COMMON = RESOURCES.resolve("common");

    private static final Set<String> TARGET_TAGS = Set.of("@mock", "@public");
    private static final Set<String> LEVEL_TAGS = Set.of("@smoke", "@regression");

    private static final Pattern KEBAB_CASE = Pattern.compile("[a-z0-9]+(-[a-z0-9]+)*\\.[a-z]+");
    private static final Pattern URL = Pattern.compile("https?://");
    private static final Pattern HARDCODED_TOKEN =
            Pattern.compile("Bearer [A-Za-z0-9._~+/-]{20,}|eyJ[\\w-]{10,}\\.[\\w-]{10,}\\.");
    private static final Pattern FORBIDDEN_WAITS = Pattern.compile("karate\\.pause|Thread\\.sleep|java\\.lang\\.Thread");
    private static final Pattern PRINT_STEP = Pattern.compile("^\\s*\\*\\s+print\\b");
    private static final Pattern CALL_OUTSIDE_COMMON =
            Pattern.compile("\\bcall(once)?\\s+read\\(\\s*'(?!classpath:common/)");

    @Test
    @DisplayName("Cada feature indica dónde se ejecuta: exactamente uno de @mock o @public")
    void everyFeatureHasOneTargetTag() {
        List<String> violations = new ArrayList<>();
        for (Path feature : files(FEATURES, ".feature")) {
            long count = featureTags(feature).stream().filter(TARGET_TAGS::contains).count();
            if (count != 1) {
                violations.add(relative(feature));
            }
        }
        assertThat(violations).as("features sin @mock/@public (o con los dos)").isEmpty();
    }

    @Test
    @DisplayName("Cada escenario tiene exactamente un nivel: @smoke o @regression")
    void everyScenarioHasOneLevelTag() {
        List<String> violations = new ArrayList<>();
        for (Path feature : files(FEATURES, ".feature")) {
            List<String> lines = read(feature);
            List<String> inherited = featureTags(feature);
            for (int i = 0; i < lines.size(); i++) {
                if (!lines.get(i).trim().startsWith("Scenario")) {
                    continue;
                }
                List<String> tags = new ArrayList<>(inherited);
                for (int j = i - 1; j >= 0 && lines.get(j).trim().startsWith("@"); j--) {
                    tags.addAll(List.of(lines.get(j).trim().split("\\s+")));
                }
                if (tags.stream().filter(LEVEL_TAGS::contains).count() != 1) {
                    violations.add(relative(feature) + ":" + (i + 1));
                }
            }
        }
        assertThat(violations).as("escenarios sin nivel (o con dos)").isEmpty();
    }

    @Test
    @DisplayName("Las URLs solo se definen en karate-config.js")
    void noHardcodedUrlsInFeatures() {
        assertThat(codeLinesMatching(FEATURES, ".feature", URL))
                .as("URLs escritas en features: usar variables de karate-config.js")
                .isEmpty();
    }

    @Test
    @DisplayName("Sin tokens ni JWT escritos en el repositorio")
    void noHardcodedTokens() {
        List<String> violations = new ArrayList<>();
        violations.addAll(codeLinesMatching(RESOURCES, ".feature", HARDCODED_TOKEN));
        violations.addAll(codeLinesMatching(RESOURCES, ".js", HARDCODED_TOKEN));
        violations.addAll(codeLinesMatching(RESOURCES, ".json", HARDCODED_TOKEN));
        assertThat(violations).as("posibles secretos en el código").isEmpty();
    }

    @Test
    @DisplayName("Sin pausas fijas: se usa retry until")
    void noFixedWaits() {
        assertThat(codeLinesMatching(RESOURCES, ".feature", FORBIDDEN_WAITS))
                .as("pausas fijas en features")
                .isEmpty();
    }

    @Test
    @DisplayName("Sin pasos print de depuración en las features")
    void noPrintSteps() {
        assertThat(codeLinesMatching(FEATURES, ".feature", PRINT_STEP))
                .as("pasos print olvidados")
                .isEmpty();
    }

    @Test
    @DisplayName("Las features solo llaman a ayudas de common/")
    void callsOnlyToCommon() {
        assertThat(codeLinesMatching(FEATURES, ".feature", CALL_OUTSIDE_COMMON))
                .as("call/callonce a ficheros fuera de classpath:common/")
                .isEmpty();
    }

    @Test
    @DisplayName("Las features de ayuda y los mocks llevan @ignore")
    void helpersAreIgnored() {
        List<String> violations = new ArrayList<>();
        Stream.concat(files(COMMON, ".feature").stream(), files(RESOURCES.resolve("mocks"), ".feature").stream())
                .filter(feature -> !featureTags(feature).contains("@ignore"))
                .forEach(feature -> violations.add(relative(feature)));
        assertThat(violations).as("ayudas o mocks sin @ignore").isEmpty();
    }

    @Test
    @DisplayName("Ficheros de recursos en kebab-case")
    void resourceFilesAreKebabCase() {
        List<String> violations = new ArrayList<>();
        for (Path file : files(RESOURCES, "")) {
            String name = file.getFileName().toString();
            if (!name.equals("karate-config.js") && !name.equals("logback-test.xml") && !KEBAB_CASE.matcher(name).matches()) {
                violations.add(relative(file));
            }
        }
        assertThat(violations).as("nombres que no están en kebab-case").isEmpty();
    }

    private static List<String> featureTags(Path feature) {
        List<String> tags = new ArrayList<>();
        for (String line : read(feature)) {
            String trimmed = line.trim();
            if (trimmed.startsWith("Feature:")) {
                break;
            }
            if (trimmed.startsWith("@")) {
                tags.addAll(List.of(trimmed.split("\\s+")));
            }
        }
        return tags;
    }

    private static List<String> codeLinesMatching(Path root, String extension, Pattern pattern) {
        List<String> violations = new ArrayList<>();
        for (Path file : files(root, extension)) {
            List<String> lines = read(file);
            for (int i = 0; i < lines.size(); i++) {
                String line = lines.get(i);
                boolean comment = line.trim().startsWith("#") || line.trim().startsWith("//");
                if (!comment && pattern.matcher(line).find()) {
                    violations.add(relative(file) + ":" + (i + 1) + " -> " + line.trim());
                }
            }
        }
        return violations;
    }

    private static List<Path> files(Path root, String extension) {
        if (!Files.isDirectory(root)) {
            return List.of();
        }
        try (Stream<Path> walk = Files.walk(root)) {
            return walk.filter(Files::isRegularFile)
                    .filter(p -> p.toString().endsWith(extension))
                    .sorted()
                    .toList();
        } catch (IOException e) {
            throw new UncheckedIOException(e);
        }
    }

    private static List<String> read(Path file) {
        try {
            return Files.readAllLines(file);
        } catch (IOException e) {
            throw new UncheckedIOException(e);
        }
    }

    private static String relative(Path file) {
        return RESOURCES.relativize(file).toString();
    }
}
