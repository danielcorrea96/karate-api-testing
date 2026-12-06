@mock @books
Feature: Alta, modificación y baja de libros

  Background:
    * url booksUrl
    * def auth = callonce read('classpath:common/auth/books-login.feature')
    * def bookSchema = read('classpath:common/schemas/book.json')

  @smoke
  Scenario: Ciclo de vida completo de un libro: crear, consultar, modificar y borrar
    # Crear
    Given path 'books'
    And headers auth.authHeader
    And request { title: 'Accelerate', author: 'Nicole Forsgren', isbn: '9781942788331', year: 2018 }
    When method post
    Then status 201
    And match response == bookSchema
    And match response contains { title: 'Accelerate', available: true }
    * def bookId = response.id

    # Consultar
    Given path 'books', bookId
    When method get
    Then status 200
    And match response.isbn == '9781942788331'

    # Modificar
    Given path 'books', bookId
    And headers auth.authHeader
    And request { title: 'Accelerate (2nd ed.)', author: 'Nicole Forsgren', isbn: '9781942788331', available: false }
    When method put
    Then status 200
    And match response contains { id: '#(bookId)', title: 'Accelerate (2nd ed.)', available: false }

    # Borrar
    Given path 'books', bookId
    And headers auth.authHeader
    When method delete
    Then status 204

    Given path 'books', bookId
    When method get
    Then status 404

  @regression
  Scenario Outline: Crear libros desde un CSV: <title>
    Given path 'books'
    And headers auth.authHeader
    And request { title: '<title>', author: '<author>', isbn: '<isbn>', year: <year> }
    When method post
    Then status 201
    And match response == bookSchema
    And match response.title == '<title>'

    Examples:
      | read('classpath:data/new-books.csv') |
