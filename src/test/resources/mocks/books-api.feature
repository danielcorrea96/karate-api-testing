@ignore
Feature: Mock de la API de libros

  # API REST en memoria que levanta KarateSuiteTest antes de la suite.
  # Sirve para probar CRUD, autenticación y errores de forma determinista y sin red.

  Background:
    * def adminUser = { username: 'admin', password: 'admin123' }
    * def validToken = 'mock-token-admin'
    * def books =
      """
      {
        "1": { "id": 1, "title": "Clean Code", "author": "Robert C. Martin", "isbn": "9780132350884", "year": 2008, "available": true },
        "2": { "id": 2, "title": "The Pragmatic Programmer", "author": "Andrew Hunt", "isbn": "9780135957059", "year": 2019, "available": true },
        "3": { "id": 3, "title": "Refactoring", "author": "Martin Fowler", "isbn": "9780134757599", "year": 2018, "available": false }
      }
      """
    * def sequence = { next: 4 }
    * def validBearer = 'Bearer ' + validToken
    * def validationErrors =
      """
      function(book) {
        var errors = [];
        if (!book || !book.title) errors.push('title es obligatorio');
        if (!book || !book.author) errors.push('author es obligatorio');
        if (!book || !/^\d{13}$/.test(book.isbn + '')) errors.push('isbn debe tener 13 dígitos');
        return errors;
      }
      """

  Scenario: pathMatches('/auth/login') && methodIs('post')
    * def ok = request.username == adminUser.username && request.password == adminUser.password
    * def responseStatus = ok ? 200 : 401
    * def response = ok ? { token: validToken, tokenType: 'Bearer', expiresIn: 3600 } : { error: 'Credenciales inválidas' }

  Scenario: pathMatches('/books') && methodIs('get')
    * def all = karate.valuesOf(books)
    * def author = paramValue('author')
    * def response = author ? karate.filter(all, function(b){ return b.author.toLowerCase().indexOf(author.toLowerCase()) >= 0 }) : all

  Scenario: pathMatches('/books/{id}') && methodIs('get')
    * def book = books[pathParams.id]
    * def responseStatus = book ? 200 : 404
    * def response = book ? book : { error: 'Libro no encontrado' }

  Scenario: pathMatches('/books') && methodIs('post') && headerValue('Authorization') != validBearer
    * def responseStatus = 401
    * def response = { error: 'Token ausente o inválido' }

  Scenario: pathMatches('/books') && methodIs('post')
    * def errors = validationErrors(request)
    * def book = errors.length == 0 ? karate.merge({ available: true }, request, { id: sequence.next }) : null
    * if (book) books[book.id + ''] = book
    * if (book) sequence.next = sequence.next + 1
    * def responseStatus = book ? 201 : 400
    * def response = book ? book : { error: 'Datos inválidos', details: errors }

  Scenario: pathMatches('/books/{id}') && (methodIs('put') || methodIs('delete')) && headerValue('Authorization') != validBearer
    * def responseStatus = 401
    * def response = { error: 'Token ausente o inválido' }

  Scenario: pathMatches('/books/{id}') && methodIs('put')
    * def existing = books[pathParams.id]
    * def errors = existing ? validationErrors(request) : []
    * def updated = existing && errors.length == 0 ? karate.merge(existing, request, { id: existing.id }) : null
    * if (updated) books[pathParams.id] = updated
    * def responseStatus = !existing ? 404 : (errors.length > 0 ? 400 : 200)
    * def response = !existing ? { error: 'Libro no encontrado' } : (errors.length > 0 ? { error: 'Datos inválidos', details: errors } : updated)

  Scenario: pathMatches('/books/{id}') && methodIs('delete')
    * def existing = books[pathParams.id]
    * if (existing) delete books[pathParams.id]
    * def responseStatus = existing ? 204 : 404
    * def response = existing ? '' : { error: 'Libro no encontrado' }

  Scenario:
    * def responseStatus = 404
    * def response = { error: 'Ruta no encontrada' }
