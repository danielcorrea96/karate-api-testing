@mock @books
Feature: Consulta de libros

  Background:
    * url booksUrl
    * def bookSchema = read('classpath:common/schemas/book.json')

  @smoke
  Scenario: Listar todos los libros devuelve el catálogo con el esquema esperado
    Given path 'books'
    When method get
    Then status 200
    And match response == '#[_ > 0]'
    And match each response == bookSchema

  @smoke
  Scenario: Obtener un libro por id
    Given path 'books', 1
    When method get
    Then status 200
    And match response == bookSchema
    And match response contains { id: 1, title: 'Clean Code' }

  @regression
  Scenario: Filtrar libros por autor sin distinguir mayúsculas
    Given path 'books'
    And param author = 'FOWLER'
    When method get
    Then status 200
    And match response == '#[1]'
    And match response[0].author == 'Martin Fowler'

  @regression
  Scenario Outline: Un id inexistente o no válido devuelve 404 (<id>)
    Given path 'books', '<id>'
    When method get
    Then status 404
    And match response == read('classpath:common/schemas/error.json')

    Examples:
      | id    |
      | 999   |
      | 0     |
      | abc   |
