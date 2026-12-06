@public @dummyjson
Feature: Catálogo de productos de DummyJSON

  Background:
    * url dummyJsonUrl
    * def productSchema = read('classpath:common/schemas/product.json')

  @smoke
  Scenario: Consultar un producto por id cumple el esquema
    Given path 'products', 1
    When method get
    Then status 200
    And match response contains productSchema
    And match response.id == 1

  @regression
  Scenario Outline: La paginación respeta limit y skip (limit=<limit>, skip=<skip>)
    Given path 'products'
    And params { limit: <limit>, skip: <skip>, select: 'title,price' }
    When method get
    Then status 200
    And match response.limit == <limit>
    And match response.skip == <skip>
    And match response.products == '#[<limit>]'
    And match each response.products == { id: '#number', title: '#string', price: '#number' }
    And match response.products[0].id == <skip> + 1

    Examples:
      | limit | skip |
      | 5     | 0    |
      | 10    | 20   |

  @regression
  Scenario: La búsqueda solo devuelve productos que contienen el término
    Given path 'products', 'search'
    And param q = 'phone'
    When method get
    Then status 200
    And assert response.total > 0
    * def matches = function(p){ return (p.title + ' ' + p.description + ' ' + p.category).toLowerCase().indexOf('phone') >= 0 }
    And match each response.products == '#? matches(_)'

  @regression
  Scenario: Filtrar por categoría
    Given path 'products', 'category', 'smartphones'
    When method get
    Then status 200
    And match each response.products contains { category: 'smartphones' }

  @regression
  Scenario: Crear un producto (simulado por la API) devuelve el recurso con id
    * def auth = callonce read('classpath:common/auth/dummyjson-login.feature')
    Given path 'products', 'add'
    And headers auth.authHeader
    And request { title: 'Portátil QA', price: 999.99, category: 'laptops' }
    When method post
    Then status 201
    And match response contains { id: '#number', title: 'Portátil QA', price: 999.99 }

  @regression
  Scenario: Un producto inexistente devuelve 404
    Given path 'products', 99999
    When method get
    Then status 404
    And match response.message == '#string'
