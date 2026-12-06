@public @soap
Feature: Servicio SOAP de información de países

  # Servicio público SOAP 1.1 de oorsprong.org (URL en karate-config.js).

  Background:
    * url countryInfoUrl

  @smoke
  Scenario Outline: El nombre del país coincide con su código ISO (<code>)
    * def code = '<code>'
    * def body = read('classpath:common/soap/country-name-request.xml')
    Given request body
    When soap action ''
    Then status 200
    And match /Envelope/Body/CountryNameResponse/CountryNameResult == '<name>'

    Examples:
      | code | name     |
      | CO   | Colombia |
      | ES   | Spain    |
      | CA   | Canada   |

  @regression
  Scenario Outline: La capital del país es la esperada (<code>)
    * def code = '<code>'
    * def body = read('classpath:common/soap/capital-city-request.xml')
    Given request body
    When soap action ''
    Then status 200
    And match /Envelope/Body/CapitalCityResponse/CapitalCityResult == '<capital>'

    Examples:
      | code | capital |
      | CO   | Bogota  |
      | FR   | Paris   |

  @regression
  Scenario: Un código ISO inexistente no devuelve un país
    * def code = 'XX'
    * def body = read('classpath:common/soap/country-name-request.xml')
    Given request body
    When soap action ''
    Then status 200
    And match /Envelope/Body/CountryNameResponse/CountryNameResult contains 'not found'
