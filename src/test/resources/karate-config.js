// Configuración global de Karate: única fuente de URLs, credenciales y timeouts.
// Prioridad: -Dpropiedad > variable de entorno > valor por defecto.
function fn() {
  var env = karate.env || 'dev';

  function setting(property, envVar, defaultValue) {
    var fromProperty = karate.properties[property];
    if (fromProperty) return fromProperty;
    var fromEnv = Java.type('java.lang.System').getenv(envVar);
    return fromEnv ? fromEnv : defaultValue;
  }

  var config = {
    env: env,
    // Mock local de la API de libros: lo arranca KarateSuiteTest en un puerto libre.
    booksUrl: setting('mock.url', 'MOCK_URL', 'http://localhost:8080'),
    // API REST pública con autenticación JWT: https://dummyjson.com/docs
    dummyJsonUrl: setting('dummyjson.url', 'DUMMYJSON_URL', 'https://dummyjson.com'),
    // Usuario de demostración publicado en la documentación de DummyJSON (no es un secreto).
    dummyJsonUser: {
      username: setting('dummyjson.username', 'DUMMYJSON_USERNAME', 'emilys'),
      password: setting('dummyjson.password', 'DUMMYJSON_PASSWORD', 'emilyspass')
    },
    // Servicio SOAP público de información de países.
    countryInfoUrl: setting('countryinfo.url', 'COUNTRYINFO_URL',
      'http://webservices.oorsprong.org/websamples.countryinfo/CountryInfoService.wso')
  };

  // Credenciales del mock (las define el propio mock, no son secretos reales).
  config.booksAdmin = { username: 'admin', password: 'admin123' };

  karate.configure('connectTimeout', 10000);
  karate.configure('readTimeout', env == 'ci' ? 30000 : 15000);
  karate.configure('retry', { count: 3, interval: 2000 });

  return config;
}
