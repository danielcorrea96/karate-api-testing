# karate-api-testing

[![CI](https://github.com/danielcorrea96/karate-api-testing/actions/workflows/ci.yml/badge.svg)](https://github.com/danielcorrea96/karate-api-testing/actions/workflows/ci.yml)

Automatización de pruebas de **APIs REST y SOAP** con **Karate 2**, **Java 21** y **Gradle 9**.
Incluye un **mock propio** de una API de libros (sin red, determinista) y pruebas contra dos APIs públicas:
[DummyJSON](https://dummyjson.com/docs) (REST con JWT) y el servicio SOAP
[CountryInfo](http://webservices.oorsprong.org/websamples.countryinfo/CountryInfoService.wso).

## Qué demuestra

- **CRUD completo** con encadenado de peticiones (crear → consultar → modificar → borrar).
- **Autenticación**: login con token Bearer, JWT con refresh token y casos 401.
- **Validación de contratos** con esquemas JSON reutilizables (`#string`, `#regex`, `##number`, `match each`).
- **Pruebas negativas**: 400 con mensajes de validación, 401, 404 y rutas desconocidas.
- **Data-driven**: `Scenario Outline` con tablas y con un CSV.
- **SOAP**: peticiones XML desde plantillas y aserciones con XPath.
- **Mock server de Karate** arrancado por el runner en un puerto libre: los tests no dependen de Internet.
- Ejecución **en paralelo**, informe HTML de Karate, JUnit XML y Cucumber JSON; **tokens enmascarados** en los informes.
- CI con GitHub Actions: resumen de resultados en cada ejecución, informe como artefacto y ejecución diaria
  para detectar cambios en las APIs públicas.
- Convenciones documentadas en [docs/CONVENTIONS.md](docs/CONVENTIONS.md) y comprobadas en CI (Spotless + tests de convenciones).

## Stack

| Componente | Versión |
|---|---|
| Java | 21 (toolchain de Gradle) |
| Gradle | 9.9 (Kotlin DSL + version catalog) |
| Karate | 2.1 (`io.karatelabs:karate-junit6`) |
| JUnit | 6.1 |

## Estructura

```
src/test/java/io/github/danielcorrea96/api/
├── KarateSuiteTest.java      # Runner único: arranca el mock y ejecuta todo en paralelo
└── conventions/              # Tests que comprueban docs/CONVENTIONS.md
src/test/resources/
├── karate-config.js          # URLs, credenciales de demo y timeouts
├── features/
│   ├── books/                # API de libros (mock): consulta, CRUD, validaciones y seguridad
│   ├── dummyjson/            # DummyJSON: login JWT, refresh, productos, búsqueda, paginación
│   └── countries/            # Servicio SOAP de países
├── common/
│   ├── auth/                 # Login reutilizable (callonce)
│   ├── schemas/              # Esquemas JSON
│   └── soap/                 # Plantillas de peticiones SOAP
├── data/new-books.csv        # Datos para Scenario Outline
└── mocks/books-api.feature   # Mock de la API de libros
```

Un escenario se lee como una especificación:

```gherkin
Scenario: Crear un libro sin token devuelve 401
  Given path 'books'
  And request validBook
  When method post
  Then status 401
  And match response == errorSchema
```

## Cómo ejecutar

Solo necesitas **JDK 21**. Gradle se descarga con el wrapper.

```bash
# Toda la suite (mock + APIs públicas; necesita Internet)
./gradlew test

# Solo el mock local: rápido y sin red
./gradlew test -Dkarate.tags=@mock

# Solo las APIs públicas, o solo los smoke
./gradlew test -Dkarate.tags=@public
./gradlew test -Dkarate.tags=@smoke

# Formato (spotlessApply lo corrige)
./gradlew spotlessCheck
```

Opciones: `-Dkarate.tags` acepta expresiones de Karate (`@mock`, `~@soap`, `@smoke,@regression`; varias
expresiones separadas por `;` se combinan con AND), `-Dkarate.env=ci` y `-Dkarate.threads=4`.

## Configuración

Cada valor se busca en este orden: propiedad `-D` → variable de entorno → valor por defecto en `karate-config.js`.

| Propiedad | Variable de entorno | Por defecto |
|---|---|---|
| `dummyjson.url` | `DUMMYJSON_URL` | `https://dummyjson.com` |
| `dummyjson.username` / `dummyjson.password` | `DUMMYJSON_USERNAME` / `DUMMYJSON_PASSWORD` | usuario de demo `emilys` publicado en la documentación de DummyJSON |
| `countryinfo.url` | `COUNTRYINFO_URL` | servicio de oorsprong.org |
| `mock.url` | `MOCK_URL` | la pone el runner al arrancar el mock |

## Informes

Tras cada ejecución, el informe HTML de Karate queda en `build/karate-reports/karate-summary.html`
(con cada petición y respuesta), además de JUnit XML y Cucumber JSON en el mismo directorio.
En GitHub Actions se publica como artefacto (`karate-report-mock` y `karate-report-public`) y el resumen
por feature aparece en la página de la ejecución.

## Integración continua

| Job | Cuándo | Qué hace |
|---|---|---|
| Formato, convenciones y API mock | push a `main`, PR, manual, diario | `spotlessCheck`, tests de convenciones y escenarios `@mock` |
| APIs públicas | después del anterior | Escenarios `@public` contra DummyJSON y el servicio SOAP |

## Añadir un test nuevo

Las reglas completas están en [docs/CONVENTIONS.md](docs/CONVENTIONS.md).

1. Crea la feature en `features/<dominio>/` con tag `@mock` o `@public`.
2. Cada escenario con `@smoke` o `@regression`.
3. URLs nuevas en `karate-config.js`; esquemas en `common/schemas/`; login con `callonce` de `common/auth/`.
4. `./gradlew spotlessApply test -Dkarate.tags=@mock` antes de subir.
