// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Readmem';

  @override
  String get libraryTitle => 'Biblioteca';

  @override
  String get libraryEmptyTitle => 'Tu biblioteca está vacía';

  @override
  String get libraryEmptyBody =>
      'Añade tu primer libro y guarda subrayados fotografiando una página.';

  @override
  String get libraryFilterHint => 'Buscar en tu biblioteca';

  @override
  String get libraryNoMatch => 'Ningún libro coincide con la búsqueda.';

  @override
  String get addBook => 'Añadir libro';

  @override
  String get searchTitle => 'Buscar un libro';

  @override
  String get searchHint => 'Título, autor o ISBN';

  @override
  String get searchPrompt => 'Busca en la base de datos y elige tu libro.';

  @override
  String get searchNoResults =>
      'No se encontró ningún libro. Revisa la ortografía o introdúcelo tú mismo.';

  @override
  String get searchError =>
      'No se pudo conectar con la base de datos. Comprueba tu conexión a internet.';

  @override
  String get searchRetry => 'Reintentar';

  @override
  String get searchInLibrary => 'En tu biblioteca';

  @override
  String get enterManually => 'Introducir a mano';

  @override
  String get manualTitle => 'Introducir libro';

  @override
  String get fieldTitle => 'Título';

  @override
  String get fieldAuthor => 'Autor/a';

  @override
  String get fieldRequired => 'Introduce un título.';

  @override
  String get chooseCover => 'Elegir foto de portada';

  @override
  String get changeCover => 'Cambiar foto de portada';

  @override
  String get save => 'Guardar';

  @override
  String get cancel => 'Cancelar';

  @override
  String get delete => 'Eliminar';

  @override
  String get edit => 'Editar';

  @override
  String get continueLabel => 'Continuar';

  @override
  String get copy => 'Copiar';

  @override
  String get copied => 'Copiado';

  @override
  String get highlightsHeading => 'Subrayados';

  @override
  String get addHighlight => 'Añadir subrayado';

  @override
  String get noHighlights =>
      'Aún no hay subrayados. Fotografía una página del libro o de tu lector para guardar el primero.';

  @override
  String get cameraTitle => 'Fotografiar la página';

  @override
  String get cameraUnavailable =>
      'La cámara no está disponible. Puedes elegir una foto de la fototeca.';

  @override
  String get cameraShutter => 'Hacer foto';

  @override
  String get choosePhoto => 'Elegir de la fototeca';

  @override
  String get selectTitle => 'Marcar el pasaje';

  @override
  String get recognizing => 'Reconociendo el texto en el dispositivo …';

  @override
  String get noTextFound =>
      'No se encontró texto en esta foto. Prueba con más luz o más cerca de la página.';

  @override
  String get ocrFailed => 'No se pudo leer la foto.';

  @override
  String get selectHint =>
      'Toca la primera palabra y luego la última. Arrastra o toca un marcador para moverlo.';

  @override
  String get resetSelection => 'Restablecer';

  @override
  String get nextPage => 'Otra página';

  @override
  String get showWordBoxes => 'Mostrar palabras reconocidas';

  @override
  String get hideWordBoxes => 'Ocultar palabras reconocidas';

  @override
  String get newHighlight => 'Nuevo subrayado';

  @override
  String get editHighlight => 'Editar subrayado';

  @override
  String get fieldHighlightText => 'Subrayado';

  @override
  String get fieldHighlightTextEmpty => 'El subrayado no tiene texto.';

  @override
  String get fieldNote => 'Tu nota (opcional)';

  @override
  String get tagsHeading => 'Etiquetas';

  @override
  String get addTagHint => 'Añadir etiqueta';

  @override
  String get bookNoteHeading => 'Nota';

  @override
  String get bookNoteHint => 'Tus ideas sobre este libro …';

  @override
  String get periodHeading => 'Periodo de lectura';

  @override
  String get dateStarted => 'Inicio';

  @override
  String get dateFinished => 'Fin';

  @override
  String get dateSuggested => 'Sugerido a partir de tus subrayados';

  @override
  String get dateNotSet => 'Sin definir';

  @override
  String get dateUseSuggestion => 'Volver a la sugerencia';

  @override
  String get dateClear => 'Quitar fecha';

  @override
  String get deleteBookTitle => '¿Eliminar este libro?';

  @override
  String get deleteHighlightTitle => '¿Eliminar este subrayado?';

  @override
  String get deleteHighlightBody => 'Se eliminará definitivamente.';

  @override
  String get discardTitle => '¿Descartar este subrayado?';

  @override
  String get discardBody => 'Los cambios no se han guardado.';

  @override
  String get discard => 'Descartar';

  @override
  String get keepEditing => 'Seguir editando';

  @override
  String get settingsTitle => 'Ajustes';

  @override
  String get languageHeading => 'Idioma';

  @override
  String get languageSystem => 'Idioma del sistema';

  @override
  String get privacyHeading => 'Privacidad';

  @override
  String get privacyBody =>
      'Las fotos, el texto reconocido, los subrayados y las notas permanecen en este dispositivo. Solo al buscar un libro se envía el término de búsqueda a la base de datos (Open Library y la Biblioteca Nacional de Alemania).';

  @override
  String highlightCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count subrayados',
      one: '1 subrayado',
      zero: 'Sin subrayados',
    );
    return '$_temp0';
  }

  @override
  String deleteBookBody(String title) {
    return '«$title» y todos sus subrayados se eliminarán definitivamente.';
  }

  @override
  String bookAdded(String title) {
    return '«$title» ya está en tu biblioteca.';
  }

  @override
  String get fieldPage => 'Página (opcional)';

  @override
  String get appearanceHeading => 'Apariencia';

  @override
  String get themeSystem => 'Ajuste del sistema';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeDark => 'Oscuro';

  @override
  String pageShort(int page) {
    return 'pág. $page';
  }

  @override
  String get librarySort => 'Ordenar';

  @override
  String get sortRecent => 'Usados recientemente';

  @override
  String get sortAdded => 'Añadidos recientemente';

  @override
  String get sortTitle => 'Título (A–Z)';

  @override
  String get sortAuthor => 'Autor por apellido (A–Z)';

  @override
  String get sortHighlights => 'Más subrayados';

  @override
  String get scanBarcode => 'Escanear código de barras';

  @override
  String get scanTitle => 'Escanear el código ISBN';

  @override
  String get scanHint =>
      'Coloca el código de barras de la contraportada dentro del marco.';

  @override
  String get scanNotIsbn =>
      'No es un código ISBN. Busca el código que empieza por 978 o 979.';

  @override
  String get scanUnavailable =>
      'La cámara no está disponible. Escribe el ISBN en el campo de búsqueda.';

  @override
  String get scanPermissionDenied =>
      'Para escanear, la app necesita acceso a la cámara. Permítelo en los ajustes del teléfono o escribe el ISBN en el campo de búsqueda.';

  @override
  String get torchOn => 'Encender la luz';

  @override
  String get torchOff => 'Apagar la luz';

  @override
  String librarySearchDatabase(String query) {
    return 'Buscar «$query» en la base de datos';
  }

  @override
  String get share => 'Compartir';

  @override
  String get shareTitle => 'Compartir subrayado';

  @override
  String get shareIncludeNote => 'Incluir mi nota';

  @override
  String get shareIncludeNoteHint =>
      'Si no, solo se comparte el texto marcado.';

  @override
  String shareQuote(String text) {
    return '«$text»';
  }

  @override
  String shareFooter(String app) {
    return 'vía $app';
  }
}
