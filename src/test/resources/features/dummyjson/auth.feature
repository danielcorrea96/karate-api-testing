@public @dummyjson
Feature: Autenticación JWT en DummyJSON

  Background:
    * url dummyJsonUrl
    * configure retry = { count: 3, interval: 3000 }

  @smoke
  Scenario: Login correcto devuelve tokens JWT y los datos del usuario
    Given path 'auth', 'login'
    And request { username: '#(dummyJsonUser.username)', password: '#(dummyJsonUser.password)', expiresInMins: 5 }
    When method post
    Then status 200
    And match response contains
      """
      {
        id: '#number',
        username: '#(dummyJsonUser.username)',
        email: '#regex .+@.+',
        accessToken: '#regex [\\w-]+\\.[\\w-]+\\.[\\w-]+',
        refreshToken: '#string'
      }
      """

  @smoke
  Scenario: El token permite consultar el usuario autenticado
    * def auth = callonce read('classpath:common/auth/dummyjson-login.feature')
    Given path 'auth', 'me'
    And headers auth.authHeader
    When method get
    Then status 200
    And match response.username == dummyJsonUser.username

  @regression
  Scenario: El refresh token genera un access token nuevo
    * def auth = callonce read('classpath:common/auth/dummyjson-login.feature')
    Given path 'auth', 'refresh'
    And request { refreshToken: '#(auth.refreshToken)', expiresInMins: 5 }
    When method post
    Then status 200
    And match response == { accessToken: '#string', refreshToken: '#string' }

  @regression
  Scenario: Sin token no se puede consultar el usuario autenticado
    Given path 'auth', 'me'
    When method get
    Then status 401
    And match response.message == '#string'

  @regression
  Scenario: Credenciales incorrectas devuelven 400
    Given path 'auth', 'login'
    And request { username: '#(dummyJsonUser.username)', password: 'contraseña-incorrecta' }
    When method post
    Then status 400
    And match response.message == '#string'
    And match response !contains { accessToken: '#notnull' }
