import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:read_knowledge/data/models.dart';
import 'package:read_knowledge/services/book_search.dart';

const openLibraryBody = {
  'docs': [
    {
      'title': 'The Magic Mountain',
      'author_name': ['Thomas Mann'],
      'cover_i': 2056242,
      'first_publish_year': 1924,
      'isbn': ['3436007919', '9783596103133'],
      'editions': {
        'docs': [
          {
            'title': 'Der Zauberberg',
            'cover_i': 6953661,
            'isbn': ['9783436007911', '3436007919'],
          },
        ],
      },
    },
    {'author_name': ['Ohne Titel']},
    {'title': 'Nur Titel'},
  ],
};

const googleBody = {
  'items': [
    {
      'volumeInfo': {
        'title': 'Der Zauberberg',
        'subtitle': 'Roman',
        'authors': ['Thomas Mann'],
        'publishedDate': '2012-08-01',
        'industryIdentifiers': [
          {'type': 'ISBN_10', 'identifier': '3104000131'},
          {'type': 'ISBN_13', 'identifier': '9783104000138'},
        ],
        'imageLinks': {'thumbnail': 'http://books.google.com/x?id=1&zoom=1'},
      },
    },
  ],
};

http.Response json(Object body, [int status = 200]) => http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json'},
    );

void main() {
  test('Open Library: Ausgabe in der gewünschten Sprache geht vor', () {
    final hits = parseOpenLibrary(openLibraryBody);
    expect(hits, hasLength(2));
    expect(hits[0].title, 'Der Zauberberg');
    expect(hits[0].authors, 'Thomas Mann');
    expect(hits[0].coverUrl, 'https://covers.openlibrary.org/b/id/6953661-L.jpg');
    expect(hits[0].thumbUrl, 'https://covers.openlibrary.org/b/id/6953661-M.jpg');
    expect(hits[0].isbn, '9783436007911');
    expect(hits[0].year, 1924);
    expect(hits[0].source, BookSource.openLibrary);
    expect(hits[1].title, 'Nur Titel');
    expect(hits[1].coverUrl, isNull);
  });

  test('Google Books: Untertitel, https-Cover, ISBN-13, Jahr', () {
    final hit = parseGoogleBooks(googleBody).single;
    expect(hit.title, 'Der Zauberberg: Roman');
    expect(hit.coverUrl, startsWith('https://'));
    expect(hit.isbn, '9783104000138');
    expect(hit.year, 2012);
    expect(hit.source, BookSource.googleBooks);
  });

  test('Suche fragt Open Library mit Sprache und nicht Google', () async {
    final requests = <Uri>[];
    final search = BookSearch(
      googleApiKey: 'key',
      client: MockClient((request) async {
        requests.add(request.url);
        return json(openLibraryBody);
      }),
    );
    final hits = await search.search(' zauberberg ', language: 'de');
    expect(hits, hasLength(2));
    expect(requests.single.host, 'openlibrary.org');
    expect(requests.single.queryParameters['q'], 'zauberberg');
    expect(requests.single.queryParameters['lang'], 'de');
  });

  test('Ohne Treffer bei Open Library ergänzt Google Books', () async {
    final hosts = <String>[];
    final search = BookSearch(
      googleApiKey: 'key',
      client: MockClient((request) async {
        hosts.add(request.url.host);
        return request.url.host == 'openlibrary.org' ? json({'docs': []}) : json(googleBody);
      }),
    );
    final hits = await search.search('zauberberg', language: 'de');
    expect(hosts, ['openlibrary.org', 'www.googleapis.com']);
    expect(hits.single.source, BookSource.googleBooks);
  });

  test('Fällt Open Library aus, springt Google Books ein', () async {
    final search = BookSearch(
      googleApiKey: 'key',
      client: MockClient((request) async =>
          request.url.host == 'openlibrary.org' ? json({}, 503) : json(googleBody)),
    );
    expect(await search.search('zauberberg', language: 'de'), hasLength(1));
  });

  test('Ohne API-Schlüssel wird Google nie angefragt', () async {
    final hosts = <String>[];
    final search = BookSearch(
      googleApiKey: '',
      client: MockClient((request) async {
        hosts.add(request.url.host);
        return json({'docs': []});
      }),
    );
    expect(await search.search('zauberberg', language: 'de'), isEmpty);
    expect(await search.searchGoogle('zauberberg', language: 'de'), isEmpty);
    expect(hosts, ['openlibrary.org']);
  });

  test('Ohne Schlüssel wird ein Ausfall von Open Library gemeldet', () {
    final search = BookSearch(
      googleApiKey: '',
      client: MockClient((request) async => json({}, 503)),
    );
    expect(search.search('zauberberg', language: 'de'), throwsA(isA<http.ClientException>()));
  });

  test('Zu kurze Suche löst keine Anfrage aus', () async {
    final search = BookSearch(
      client: MockClient((request) async => fail('keine Anfrage erwartet')),
    );
    expect(await search.search(' a ', language: 'de'), isEmpty);
  });

  test('ISBN wird bei Google als ISBN gesucht', () async {
    late Uri requested;
    final search = BookSearch(
      googleApiKey: 'key',
      client: MockClient((request) async {
        requested = request.url;
        return json(googleBody);
      }),
    );
    await search.searchGoogle('978-3-10-400013-8', language: 'de');
    expect(requested.queryParameters['q'], 'isbn:9783104000138');
  });

  test('Zusammenführen überspringt bekannte Bücher', () {
    final base = parseOpenLibrary(openLibraryBody);
    const sameIsbn = BookHit(
      title: 'Zauberberg (andere Schreibweise)',
      authors: 'T. Mann',
      source: BookSource.googleBooks,
      isbn: '9783436007911',
    );
    const sameTitle = BookHit(
      title: 'der zauberberg',
      authors: 'thomas mann',
      source: BookSource.googleBooks,
    );
    const fresh = BookHit(title: 'Buddenbrooks', authors: 'Thomas Mann', source: BookSource.googleBooks);
    final merged = mergeHits(base, [sameIsbn, sameTitle, fresh]);
    expect(merged, hasLength(3));
    expect(merged.last.title, 'Buddenbrooks');
  });
}
