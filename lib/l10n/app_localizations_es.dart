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
      'Las fotos, el texto reconocido, los subrayados y las notas permanecen en este dispositivo. Solo al buscar un libro se envía el término de búsqueda a la base de datos (Open Library y la Biblioteca Nacional de Alemania). Una copia de seguridad solo sale del dispositivo si tú la guardas en algún sitio.';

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

  @override
  String get backupHeading => 'Copia de seguridad';

  @override
  String get backupSave => 'Guardar copia de seguridad…';

  @override
  String get backupSaveHint =>
      'Libros, subrayados, notas, portadas y ajustes en un archivo, p. ej. para Google Drive o iCloud Drive';

  @override
  String backupLast(String date) {
    return 'Última copia: $date';
  }

  @override
  String get backupCreating => 'Creando copia de seguridad…';

  @override
  String get backupCreateFailed => 'No se pudo crear la copia de seguridad.';

  @override
  String get backupRestore => 'Restaurar desde una copia…';

  @override
  String get backupRestoreHint =>
      'Sustituye la biblioteca actual por un archivo de copia';

  @override
  String get backupPassword => 'Protección con contraseña';

  @override
  String get backupPasswordHint =>
      'Las copias solo se pueden abrir con tu contraseña. Una contraseña olvidada no se puede recuperar.';

  @override
  String get backupSetPasswordTitle => 'Contraseña para las copias';

  @override
  String get backupPasswordOffTitle =>
      '¿Desactivar la protección con contraseña?';

  @override
  String get backupPasswordOffBody =>
      'Las copias nuevas se guardarán sin contraseña, así que cualquiera que tenga el archivo podrá abrirlas. Las copias que ya hiciste siguen protegidas y necesitan tu contraseña.';

  @override
  String get backupPasswordOffAction => 'Desactivar';

  @override
  String get backupPasswordField => 'Contraseña';

  @override
  String get backupPasswordRepeat => 'Repite la contraseña';

  @override
  String get backupPasswordTooShort => 'Al menos 4 caracteres';

  @override
  String get backupPasswordMismatch => 'Las contraseñas no coinciden.';

  @override
  String get backupEnterPasswordTitle => 'Copia protegida';

  @override
  String get backupEnterPasswordBody =>
      'Introduce la contraseña que se usó al crear esta copia.';

  @override
  String get backupWrongPassword => 'Contraseña incorrecta.';

  @override
  String get backupRestoreConfirmTitle => '¿Restaurar la copia?';

  @override
  String backupRestoreConfirmBody(
    String date,
    String books,
    String highlights,
  ) {
    return 'Copia del $date: $books, $highlights.\n\nSustituye tu biblioteca actual. Se guarda una copia de la biblioteca actual, así que puedes deshacerlo en Ajustes.';
  }

  @override
  String get backupRestoreAction => 'Restaurar';

  @override
  String get backupRestoring => 'Restaurando…';

  @override
  String get backupRestored => 'Biblioteca restaurada.';

  @override
  String get backupRestoreFailed =>
      'No se pudo restaurar la copia. Tu biblioteca no ha cambiado.';

  @override
  String get backupUndo => 'Deshacer la última restauración';

  @override
  String backupUndoHint(String date) {
    return 'Recupera la biblioteca tal como estaba el $date';
  }

  @override
  String get backupUndoConfirmTitle => '¿Deshacer la restauración?';

  @override
  String backupUndoConfirmBody(String date) {
    return 'Tu biblioteca vuelve al estado del $date. Los cambios hechos desde la restauración se pierden.';
  }

  @override
  String get backupUndoAction => 'Deshacer';

  @override
  String get backupUndone => 'Restauración deshecha.';

  @override
  String get backupErrorNotABackup =>
      'Este archivo no es una copia de Readmem.';

  @override
  String get backupErrorTooNew =>
      'Esta copia se hizo con una versión más reciente de Readmem. Actualiza primero la app.';

  @override
  String get backupErrorDamaged =>
      'El archivo de copia está dañado y no se puede leer.';

  @override
  String bookCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count libros',
      one: '1 libro',
      zero: 'Ningún libro',
    );
    return '$_temp0';
  }

  @override
  String get ok => 'Aceptar';

  @override
  String get obsidianHeading => 'Obsidian';

  @override
  String get obsidianFolder => 'Carpeta del vault';

  @override
  String get obsidianFolderHint =>
      'Elige tu vault de Obsidian. Readmem escribe una nota por libro en su carpeta «Readmem».';

  @override
  String obsidianFolderChosen(String folder) {
    return '$folder/Readmem';
  }

  @override
  String get obsidianExport => 'Exportar a Obsidian';

  @override
  String get obsidianExportHint =>
      'Solo se reemplaza la parte de Readmem de cada nota. Lo que escribas encima o debajo se mantiene.';

  @override
  String obsidianLastExport(String date) {
    return 'Última exportación: $date';
  }

  @override
  String obsidianExportDone(int written) {
    String _temp0 = intl.Intl.pluralLogic(
      written,
      locale: localeName,
      other: '$written notas actualizadas',
      one: '1 nota actualizada',
      zero: 'Nada nuevo que exportar',
    );
    return '$_temp0';
  }

  @override
  String get obsidianExportFailed => 'No se pudo escribir la exportación.';

  @override
  String get obsidianAccessLost =>
      'Readmem ya no puede acceder a la carpeta del vault. Vuelve a elegirla.';

  @override
  String get obsidianSkippedTitle => 'Algunas notas no se modificaron';

  @override
  String obsidianSkippedBody(String titles) {
    return 'A estas notas les faltan las marcas de Readmem, así que Readmem no las tocó:\n\n$titles\n\nBorra una nota para que se vuelva a escribir en la próxima exportación.';
  }

  @override
  String get obsidianNotVaultTitle => 'Esto no es un vault de Obsidian';

  @override
  String obsidianNotVaultBody(String folder) {
    return '«$folder» no es un vault, así que Obsidian no mostrará las notas. Elige la carpeta del vault.';
  }

  @override
  String obsidianVaultsInside(String vaults) {
    return 'Vaults en esta carpeta:\n$vaults';
  }

  @override
  String get obsidianPickAgain => 'Elegir otra carpeta';

  @override
  String get obsidianUseAnyway => 'Usar de todos modos';
}
