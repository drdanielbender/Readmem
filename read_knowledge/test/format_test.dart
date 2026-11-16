import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:read_knowledge/l10n/l10n.dart';
import 'package:read_knowledge/main.dart';

void main() {
  Future<BuildContext> contextFor(WidgetTester tester, String language) async {
    late BuildContext context;
    await tester.pumpWidget(MaterialApp(
      locale: Locale(language),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: ReadKnowledgeApp.localizationsDelegates,
      home: Builder(builder: (c) {
        context = c;
        return const SizedBox();
      }),
    ));
    await tester.pumpAndSettle();
    return context;
  }

  testWidgets('Zeitraum auf Deutsch', (tester) async {
    final c = await contextFor(tester, 'de');
    final day = DateTime(2026, 10, 20);
    expect(c.formatPeriod(null, null), isNull);
    expect(c.formatPeriod(day, null), '20. Okt. 2026');
    expect(c.formatPeriod(day, day), '20. Okt. 2026');
    expect(c.formatPeriod(day, DateTime(2026, 11, 14)), '20. Okt. – 14. Nov. 2026');
    expect(c.formatPeriod(DateTime(2025, 12, 28), DateTime(2026, 1, 9)), 'Dez. 2025 – Jan. 2026');
    expect(c.formatPeriod(null, day), '– 20. Okt. 2026');
  });

  testWidgets('Zeitraum auf Englisch und Spanisch', (tester) async {
    final start = DateTime(2026, 10, 20);
    final end = DateTime(2026, 11, 14);
    expect((await contextFor(tester, 'en')).formatPeriod(start, end), 'Oct 20 – Nov 14, 2026');
    expect((await contextFor(tester, 'es')).formatPeriod(start, end), '20 oct – 14 nov 2026');
  });

  testWidgets('Mehrzahl der Highlights', (tester) async {
    final l10n = (await contextFor(tester, 'de')).l10n;
    expect(l10n.highlightCount(0), 'Keine Highlights');
    expect(l10n.highlightCount(1), '1 Highlight');
    expect(l10n.highlightCount(12), '12 Highlights');
  });
}
