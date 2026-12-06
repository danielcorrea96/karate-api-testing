@ignore
Feature: Login en DummyJSON (reutilizable)

  # Uso: * def auth = callonce read('classpath:common/auth/dummyjson-login.feature')
  # Devuelve: accessToken, refreshToken y authHeader -> { Authorization: 'Bearer <token>' }

  Scenario: Obtener tokens JWT del usuario de demostración
    Given url dummyJsonUrl
    And path 'auth', 'login'
    And request { username: '#(dummyJsonUser.username)', password: '#(dummyJsonUser.password)', expiresInMins: 30 }
    And retry until responseStatus != 429
    When method post
    Then status 200
    * def accessToken = response.accessToken
    * def refreshToken = response.refreshToken
    * def authHeader = { Authorization: '#("Bearer " + accessToken)' }
