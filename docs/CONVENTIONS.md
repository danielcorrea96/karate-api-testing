# Convenciones — karate-api-testing

> **Fuente única de verdad** de las reglas de este proyecto. `CLAUDE.md` solo apunta aquí.
> Cambiar una regla = editar este archivo (y, si está automatizada, su comprobación).

## 1. Lenguaje y estilo
- Java 21 (toolchain de Gradle). Gradle con Kotlin DSL; **todas las versiones en `gradle/libs.versions.toml`**.
- Features en Gherkin con Karate. Nombres de escenarios, comentarios y documentación en español;
  nombres de variables y de campos JSON en inglés (`camelCase`).
- Ficheros de `src/test/resources/` en `kebab-case` (`books-crud.feature`, `book.json`).
  Excepciones fijadas por Karate/Logback: `karate-config.js` y `logback-test.xml`.
- Formato: UTF-8, LF, sin espacios finales; Java con 4 espacios, features/JSON/JS con 2 (`.editorconfig`).

### Qué verifica cada herramienta
| Regla | Comprobación |
|---|---|
| Formato de Java, features, JSON, JS, CSV y XML | `./gradlew spotlessCheck` (`spotlessApply` lo corrige) |
| Cada feature lleva exactamente un tag de destino: `@mock` o `@public` | `FeatureConventionsTest.everyFeatureHasOneTargetTag` |
| Cada escenario lleva exactamente un nivel: `@smoke` o `@regression` | `FeatureConventionsTest.everyScenarioHasOneLevelTag` |
| Sin URLs escritas en features (solo en `karate-config.js`) | `FeatureConventionsTest.noHardcodedUrlsInFeatures` |
| Sin tokens `Bearer` ni JWT escritos en el código | `FeatureConventionsTest.noHardcodedTokens` |
| Prohibido `karate.pause` / `Thread.sleep`: usar `retry until` | `FeatureConventionsTest.noFixedWaits` |
| Sin pasos `print` de depuración en features | `FeatureConventionsTest.noPrintSteps` |
| `call` / `callonce` solo a ayudas de `classpath:common/` | `FeatureConventionsTest.callsOnlyToCommon` |
| Ayudas (`common/`) y mocks (`mocks/`) llevan `@ignore` | `FeatureConventionsTest.helpersAreIgnored` |
| Nombres de recursos en `kebab-case` | `FeatureConventionsTest.resourceFilesAreKebabCase` |
| Tokens enmascarados (`***`) en logs e informes | `KarateSuiteTest.maskTokens` (`Runner.outputMask`) |
| Sin deprecaciones nuevas en Java | `-Xlint:deprecation` en la compilación |

Todo lo anterior corre con `./gradlew spotlessCheck test -Dkarate.tags=@mock` (sin red) y en el job
"Formato, convenciones y API mock" de CI.

## 2. Estructura
```
src/test/java/io/github/danielcorrea96/api/
├── KarateSuiteTest.java        # Único runner: arranca el mock, ejecuta en paralelo, falla si algo falla
└── conventions/                # Tests que comprueban este documento
src/test/resources/
├── karate-config.js            # URLs, credenciales de demo y timeouts (única fuente)
├── features/<dominio>/         # Tests: un directorio por API o dominio
├── common/auth/                # Features de ayuda reutilizables (login), llamadas con callonce
├── common/schemas/             # Esquemas JSON con marcadores de Karate (#string, #regex, ##number)
├── common/soap/                # Plantillas de peticiones SOAP
├── data/                       # Datos de prueba (CSV/JSON) para Scenario Outline
└── mocks/                      # Mocks de Karate que arranca el runner
```
- Una feature = un aspecto de una API (consulta, CRUD, validaciones). Máx. ~10 escenarios.
- **Reutilizar antes de crear:** buscar en `common/` antes de añadir un login, esquema o plantilla.

## 3. Escenarios
- Un comportamiento por escenario; escenarios independientes entre sí (pueden correr en paralelo
  y en cualquier orden). Si un escenario necesita datos, los crea él mismo.
- Tags obligatorios: destino (`@mock` sin red, `@public` contra Internet) en la feature y nivel
  (`@smoke` o `@regression`) en cada escenario. Tags de dominio opcionales (`@books`, `@dummyjson`, `@soap`).
- Validar la **forma** con esquemas de `common/schemas/` (`match response == schema` o `contains`)
  y los **valores** que importan con `match`. Evitar comparar respuestas completas de APIs públicas.
- Datos variables con `Scenario Outline` + `Examples` (tabla o `read('classpath:data/...csv')`).
- Login y otras preparaciones con `callonce read('classpath:common/...')`; nunca copiar el login en cada feature.
- Sin esperas fijas: `retry until` para condiciones asíncronas o límites de tasa.
- Las APIs públicas cambian: aserciones sobre contratos estables (tipos, códigos de estado, reglas),
  no sobre textos de mensajes de error ni datos que la API puede cambiar.

## 4. Configuración y secretos
- Prioridad: `-Dpropiedad` > variable de entorno > valor por defecto de `karate-config.js`.
- Las únicas credenciales del repositorio son públicas de demostración (usuario `emilys` de DummyJSON
  y el admin del mock). Cualquier credencial real va por variable de entorno o secreto de GitHub.
- Nunca subir `.env`, rutas locales, binarios ni informes (`build/` está en `.gitignore`).

## 5. Git y CI
- Commits con Conventional Commits (`feat:`, `fix:`, `ci:`, `docs:`, `chore:`), en español.
- Ramas cortas y PR a `main`; CI en verde antes del merge.
- CI: job `mock` (formato + convenciones + `@mock`) bloquea; job `public-apis` (`@public`) corre después
  y también cada día a las 06:00 UTC para detectar cambios en las APIs públicas.
