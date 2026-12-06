@ignore
Feature: Login en la API de libros (reutilizable)

  # Uso: * def auth = callonce read('classpath:common/auth/books-login.feature')
  # Devuelve: authHeader -> { Authorization: 'Bearer <token>' }

  Scenario: Obtener token de administrador
    Given url booksUrl
    And path 'auth', 'login'
    And request booksAdmin
    When method post
    Then status 200
    * def authHeader = { Authorization: '#("Bearer " + response.token)' }
