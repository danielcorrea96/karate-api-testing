@mock @books
Feature: Validaciones y seguridad de la API de libros

  Background:
    * url booksUrl
    * def errorSchema = read('classpath:common/schemas/error.json')
    * def validBook = { title: 'Release It!', author: 'Michael Nygard', isbn: '9781680502398' }

  @smoke
  Scenario: Crear un libro sin token devuelve 401
    Given path 'books'
    And request validBook
    When method post
    Then status 401
    And match response == errorSchema

  @regression
  Scenario: Un token inválido devuelve 401
    Given path 'books'
    And header Authorization = 'Bearer token-falso'
    And request validBook
    When method post
    Then status 401

  @regression
  Scenario Outline: Login con credenciales incorrectas devuelve 401 (<username>)
    Given path 'auth', 'login'
    And request { username: '<username>', password: '<password>' }
    When method post
    Then status 401
    And match response == errorSchema
    And match response !contains { token: '#notnull' }

    Examples:
      | username | password   |
      | admin    | incorrecta |
      | nadie    | admin123   |
      |          |            |

  @regression
  Scenario Outline: Crear un libro con datos inválidos devuelve 400: <case>
    * def auth = callonce read('classpath:common/auth/books-login.feature')
    * def body = karate.merge(validBook, override)
    Given path 'books'
    And headers auth.authHeader
    And request body
    When method post
    Then status 400
    And match response == errorSchema
    And match response.details contains '<message>'

    Examples:
      | case             | override!          | message                    |
      | sin título       | { title: null }    | title es obligatorio       |
      | sin autor        | { author: '' }     | author es obligatorio      |
      | ISBN corto       | { isbn: '12345' }  | isbn debe tener 13 dígitos |
      | ISBN con letras  | { isbn: 'abcdefghijklm' } | isbn debe tener 13 dígitos |

  @regression
  Scenario: Una ruta desconocida devuelve 404
    Given path 'authors'
    When method get
    Then status 404
