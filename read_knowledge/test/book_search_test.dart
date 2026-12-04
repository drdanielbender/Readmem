import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:read_knowledge/data/models.dart';
import 'package:read_knowledge/services/book_search.dart';

import 'dnb_fixture.dart';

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

http.Response json(Object body, [int status = 200]) => http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json'},
    );

http.Response xml(String body) => http.Response.bytes(
      utf8.encode(body),
      200,
      headers: {'content-type': 'text/xml;charset=UTF-8'},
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

  test('Suche fragt Open Library und DNB gleichzeitig', () async {
    final requests = <Uri>[];
    final search = BookSearch(
      client: MockClient((request) async {
        requests.add(request.url);
        return switch (request.url.host) {
          'openlibrary.org' => json(openLibraryBody),
          'services.dnb.de' => xml(dnbBody),
          _ => fail('nur Open Library und DNB erwartet'),
        };
      }),
    );
    final hits = await search.search(' zauberberg ', language: 'de');
    expect(requests.map((u) => u.host).toSet(), {'openlibrary.org', 'services.dnb.de'});
    final openLibrary = requests.firstWhere((u) => u.host == 'openlibrary.org');
    expect(openLibrary.queryParameters['q'], 'zauberberg');
    expect(openLibrary.queryParameters['lang'], 'de');
    expect(hits.first.title, 'Der Zauberberg');
    expect(hits.map((h) => h.source).toSet(), {BookSource.openLibrary, BookSource.dnb});
  });

  test('Treffer beider Kataloge: das passende Buch steht oben', () async {
    final search = BookSearch(
      client: MockClient((request) async => request.url.host == 'openlibrary.org'
          ? json({
              'docs': [
                {'title': 'The Labours of Hercules', 'author_name': ['Agatha Christie'], 'cover_i': 1},
                {'title': 'In uns selbst liegen die Gesetze', 'author_name': ['Hans Bahrs']},
              ],
            })
          : xml(dnbBody)),
    );
    final hits = await search.search('die geschichten in uns', language: 'de');
    expect(hits.map((h) => h.title), [
      'Die Geschichten in uns',
      'In uns selbst liegen die Gesetze',
      'De verhalen in ons',
      'The Labours of Hercules',
    ]);
    expect(hits.first.source, BookSource.dnb);
  });

  test('Fällt Open Library aus, liefert die DNB', () async {
    final search = BookSearch(
      client: MockClient((request) async =>
          request.url.host == 'openlibrary.org' ? json({}, 503) : xml(dnbBody)),
    );
    expect(await search.search('wells', language: 'de'), hasLength(2));
  });

  test('Fällt die DNB aus, zählt Open Library', () async {
    final search = BookSearch(
      client: MockClient((request) async =>
          request.url.host == 'openlibrary.org' ? json(openLibraryBody) : json({}, 503)),
    );
    expect(await search.search('zauberberg', language: 'de'), hasLength(2));
  });

  test('Langsame Quelle: nach der ersten Antwort wird nur begrenzt gewartet', () async {
    final search = BookSearch(
      grace: const Duration(milliseconds: 50),
      client: MockClient((request) async {
        if (request.url.host == 'openlibrary.org') return json(openLibraryBody);
        await Future<void>.delayed(const Duration(seconds: 2));
        return xml(dnbBody);
      }),
    );
    final watch = Stopwatch()..start();
    final hits = await search.search('zauberberg', language: 'de');
    expect(watch.elapsed, lessThan(const Duration(seconds: 1)));
    expect(hits.map((h) => h.source).toSet(), {BookSource.openLibrary});
  });

  test('Fallen alle Quellen aus, wird der Ausfall gemeldet', () {
    final search = BookSearch(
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

  test('DNB: Ausgaben zusammengefasst, App-Sprache vorn, Hörbuch entfällt', () {
    final hits = parseDnb(dnbBody, language: 'de');
    expect(hits.map((h) => h.title), ['Die Geschichten in uns', 'De verhalen in ons']);

    final book = hits.first;
    expect(book.authors, 'Benedict Wells');
    expect(book.source, BookSource.dnb);
    // Gedruckte Ausgabe geht vor E-Book; das Jahr ist das der frühesten Ausgabe.
    expect(book.isbn, '9783257248531');
    expect(book.year, 2024);
    expect(book.coverUrl, 'https://portal.dnb.de/opac/mvb/cover?isbn=9783257248531');
    expect(book.thumbUrl, 'https://portal.dnb.de/opac/mvb/cover?isbn=9783257248531&size=m');

    // Übersetzer zählen nicht als Autoren.
    expect(hits.last.authors, 'Benedict Wells');
    expect(hits.last.year, 2025);
  });

  test('DNB: ohne passende Sprache bleibt die Reihenfolge des Katalogs', () {
    final hits = parseDnb(dnbBody, language: 'es');
    expect(hits.map((h) => h.title), ['De verhalen in ons', 'Die Geschichten in uns']);
    expect(parseDnb(dnbEmptyBody, language: 'de'), isEmpty);
  });

  test('DNB-Anfrage: Wörter einzeln, ISBN als Nummer, Sonderzeichen entfernt', () {
    expect(dnbQuery('Kairos  Erpenbeck'), 'WOE="Kairos" and WOE="Erpenbeck"');
    expect(dnbQuery('978-3-257-07314-0'), 'num=9783257073140');
    expect(dnbQuery('325707314x'), 'num=325707314X');
    expect(dnbQuery('"Der Prozess" (Kafka), or='), 'WOE="Der" and WOE="Prozess" and WOE="Kafka" and WOE="or"');
    expect(dnbQuery("handmaid's tale"), 'WOE="handmaid\'s" and WOE="tale"');
    expect(dnbQuery(' "" = '), isNull);

    expect(dnbTitleQuery('Die Geschichten  in uns'), 'tit="Die Geschichten in uns"');
    expect(dnbTitleQuery('978-3-257-07314-0'), isNull);
    expect(dnbTitleQuery(' "" '), isNull);
  });

  test('DNB: uneinheitliche Namen, Beteiligte nur im Titelfeld, doppelte ISBN', () {
    String record(String isbn, String fields) => '''
<record xmlns="http://www.loc.gov/MARC21/slim"><leader>00000nam a2200000 c 4500</leader>
<datafield tag="020"><subfield code="a">$isbn</subfield></datafield>$fields</record>''';
    final hits = parseDnb('''<records>
${record('9781004181452', '<datafield tag="100"><subfield code="a">Erpenbeck, Jenny,, 1967-</subfield><subfield code="4">aut</subfield></datafield><datafield tag="245"><subfield code="a">Kairos</subfield></datafield>')}
${record('9789520482862', '<datafield tag="245"><subfield code="a">Kairos (suomi)</subfield><subfield code="c">Jenny Erpenbeck ; suomentanut Jukka-Pekka Pajunen</subfield></datafield>')}
${record('9781640142435', '<datafield tag="100"><subfield code="a">Shersby, Janice,</subfield><subfield code="4">aut</subfield></datafield><datafield tag="245"><subfield code="a">Islands and insularity</subfield></datafield>')}
${record('9781640142435', '<datafield tag="100"><subfield code="a">Shersby, Janice</subfield><subfield code="4">aut</subfield></datafield><datafield tag="700"><subfield code="a">Muster, Max</subfield><subfield code="4">aut</subfield></datafield><datafield tag="245"><subfield code="a">Islands and insularity</subfield></datafield>')}
</records>''', language: 'de');
    expect(hits.map((h) => '${h.title} | ${h.authors}'), [
      'Kairos | Jenny Erpenbeck',
      'Kairos (suomi) | Jenny Erpenbeck',
      'Islands and insularity | Janice Shersby',
    ]);
  });

  test('DNB: zerlegte Umlaute werden zusammengesetzt', () {
    final hit = parseDnb('''<records><record xmlns="http://www.loc.gov/MARC21/slim">
<leader>00000nam a2200000 c 4500</leader>
<datafield tag="100"><subfield code="a">Zeh, Juli</subfield><subfield code="4">aut</subfield></datafield>
<datafield tag="245"><subfield code="a">Über Menschen. Café España</subfield></datafield>
</record></records>''', language: 'de').single;
    expect(hit.title, 'Über Menschen. Café España');
  });

  test('DNB: bei gleichem Titel zählt die Ausgabe in der App-Sprache', () {
    String record(String isbn, String language) => '''
<record xmlns="http://www.loc.gov/MARC21/slim"><leader>00000nam a2200000 c 4500</leader>
<datafield tag="020"><subfield code="a">$isbn</subfield></datafield>
<datafield tag="041"><subfield code="a">$language</subfield></datafield>
<datafield tag="100"><subfield code="a">Erpenbeck, Jenny</subfield><subfield code="4">aut</subfield></datafield>
<datafield tag="245"><subfield code="a">Kairos</subfield></datafield></record>''';
    final body = '<records>${record('9789949668953', 'est')}${record('9783328600855', 'ger')}</records>';
    expect(parseDnb(body, language: 'de').single.isbn, '9783328600855');
    expect(parseDnb(body, language: 'en').single.isbn, '9789949668953');
  });

  test('DNB-Rangfolge: Titelsuche, Autorensuche, genauer Titel zuerst', () {
    BookHit hit(String title, String authors) =>
        BookHit(title: title, authors: authors, source: BookSource.dnb);
    final wells = hit('Die Geschichten in uns', 'Benedict Wells');
    final other = hit('Als der Tod an meine Tür klopfte', 'Anja Kuhn');
    final guide = hit('Fast genial – Benedict Wells – Lehrerheft', 'Julia Biedermann');
    final hardLand = hit('Hard Land', 'Benedict Wells');
    final anatomy = hit('Anatomie eines Kairos', 'A. Autor');
    final kairos = hit('Kairos', 'Jenny Erpenbeck');

    // Nur der Titel eingegeben: was ihn im Titel trägt, steht vor dem Rest.
    expect(
      rankDnb('die geschichten in uns', titleHits: [wells], wordHits: [other, wells]),
      [wells, other],
    );
    // Autor eingegeben: seine Bücher stehen vor Büchern über ihn.
    expect(
      rankDnb('benedict wells', titleHits: [guide], wordHits: [hardLand, wells]),
      [hardLand, wells, guide],
    );
    // Genau so betitelte Bücher stehen ganz oben.
    expect(rankDnb('KAIROS!', titleHits: [anatomy, kairos], wordHits: []), [kairos, anatomy]);
  });

  group('Gemeinsame Rangfolge', () {
    BookHit hit(
      String title,
      String authors, {
      BookSource source = BookSource.openLibrary,
      String? isbn,
      String? cover,
      int? year,
    }) =>
        BookHit(
          title: title,
          authors: authors,
          source: source,
          isbn: isbn,
          coverUrl: cover,
          thumbUrl: cover,
          year: year,
        );

    List<String> titles(String query, List<List<BookHit>> sources) =>
        rankHits(query, sources).map((h) => h.title).toList();

    test('Autorensuche: Bücher des Autors vor Büchern über ihn', () {
      expect(
        titles('benedict wells', [
          [hit('Fast genial – Benedict Wells – Lehrerheft', 'Julia Biedermann')],
          [hit('Hard Land', 'Benedict Wells')],
        ]),
        ['Hard Land', 'Fast genial – Benedict Wells – Lehrerheft'],
      );
    });

    test('Der Roman steht vor Sekundärliteratur mit längerem Titel', () {
      expect(
        titles("the handmaid's tale", [
          [hit("Margaret Atwood, The handmaid's tale", 'Verena Plomer')],
          [hit('The Handmaid’s Tale', 'Margaret Atwood')],
        ]),
        ['The Handmaid’s Tale', "Margaret Atwood, The handmaid's tale"],
      );
    });

    test('Titel und Autor gemischt, Akzente egal', () {
      expect(
        titles('uber menschen zeh', [
          [hit('Eine kontrafaktische Lektüre von Juli Zehs Roman Über Menschen', 'Alexandra Juster')],
          [hit('Über Menschen', 'Juli Zeh')],
        ]),
        ['Über Menschen', 'Eine kontrafaktische Lektüre von Juli Zehs Roman Über Menschen'],
      );
      // Zerlegter Umlaut (U + Trema) gilt als dasselbe Buch.
      expect(
        rankHits('uber menschen', [
          [hit('Über Menschen', 'Juli Zeh')],
          [hit('U\u0308ber Menschen', 'Zeh, Juli', source: BookSource.dnb)],
        ]),
        hasLength(1),
      );
    });

    test('Dasselbe Buch aus beiden Quellen erscheint einmal, mit Cover', () {
      final hits = rankHits('kairos', [
        [hit('Kairos', 'Jenny Erpenbeck', year: 2021)],
        [
          hit('Kairos', 'Jenny Erpenbeck, Michael Hofmann',
              source: BookSource.dnb, isbn: '9783328600855', cover: 'https://c/1', year: 2023),
          hit('Kairos (Hörspiel)', 'Jemand', source: BookSource.dnb, isbn: '9783328600855'),
        ],
      ]);
      expect(hits, hasLength(1));
      expect(hits.single.source, BookSource.openLibrary);
      expect(hits.single.coverUrl, 'https://c/1');
      expect(hits.single.isbn, '9783328600855');
      expect(hits.single.year, 2021);
    });

    test('Bei Gleichstand wechseln sich die Quellen ab', () {
      expect(
        titles('roman', [
          [hit('Roman A', 'X'), hit('Roman B', 'X')],
          [hit('Roman C', 'Y', source: BookSource.dnb)],
        ]),
        ['Roman A', 'Roman C', 'Roman B'],
      );
    });

    test('ISBN-Suche behält die Reihenfolge der Quellen', () {
      expect(
        titles('978-3-257-07314-0', [
          [hit('Zweitens', 'X', isbn: '9783257073140')],
          [hit('Die Geschichten in uns', 'Benedict Wells', source: BookSource.dnb)],
        ]),
        ['Zweitens', 'Die Geschichten in uns'],
      );
    });
  });

  test('Zusammenführen überspringt bekannte Bücher', () {
    final base = parseOpenLibrary(openLibraryBody);
    const sameIsbn = BookHit(
      title: 'Zauberberg (andere Schreibweise)',
      authors: 'T. Mann',
      source: BookSource.dnb,
      isbn: '9783436007911',
    );
    const sameTitle = BookHit(
      title: 'der zauberberg',
      authors: 'thomas mann',
      source: BookSource.dnb,
    );
    const fresh = BookHit(title: 'Buddenbrooks', authors: 'Thomas Mann', source: BookSource.dnb);
    final merged = mergeHits(base, [sameIsbn, sameTitle, fresh]);
    expect(merged, hasLength(3));
    expect(merged.last.title, 'Buddenbrooks');
  });

  test('Barcode: nur EAN-13 mit 978/979 und richtiger Prüfziffer ist eine ISBN', () {
    expect(isbnFromBarcode('9783257071481'), '9783257071481');
    expect(isbnFromBarcode('9791032305690'), '9791032305690');
    // Falsche Prüfziffer, kein Bookland-Präfix, Preis-Zusatz, nichts gelesen.
    expect(isbnFromBarcode('9783257071482'), isNull);
    expect(isbnFromBarcode('4006381333931'), isNull);
    expect(isbnFromBarcode('51299'), isNull);
    expect(isbnFromBarcode(null), isNull);
  });
}
