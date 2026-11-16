import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import 'app_localizations.dart';

export 'app_localizations.dart';

extension L10nContext on BuildContext {
  /// Texte der Oberfläche in der aktuellen Sprache.
  AppLocalizations get l10n => AppLocalizations.of(this);

  /// Datum in der Sprache der Oberfläche, z. B. "15. Nov. 2026".
  String formatDate(DateTime date) =>
      DateFormat.yMMMd(Localizations.localeOf(this).toLanguageTag()).format(date);

  /// Zeitraum "Beginn – Ende", so kurz wie möglich: Ein gleicher Tag wird nicht
  /// wiederholt, im selben Jahr steht das Jahr nur am Ende ("20. Okt. – 14. Nov.
  /// 2026"), über Jahresgrenzen entfallen die Tage ("Dez. 2025 – Jan. 2026").
  /// Null, wenn es weder Beginn noch Ende gibt.
  String? formatPeriod(DateTime? start, DateTime? end) {
    if (start == null && end == null) return null;
    if (start == null) return '– ${formatDate(end!)}';
    if (end == null || end == start) return formatDate(start);
    final locale = Localizations.localeOf(this).toLanguageTag();
    if (start.year == end.year) {
      return '${DateFormat.MMMd(locale).format(start)} – ${formatDate(end)}';
    }
    final monthYear = DateFormat.yMMM(locale);
    return '${monthYear.format(start)} – ${monthYear.format(end)}';
  }
}
