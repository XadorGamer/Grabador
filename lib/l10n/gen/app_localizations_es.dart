// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appName => 'Notelia AI';

  @override
  String get navHome => 'Inicio';

  @override
  String get navLibrary => 'Biblioteca';

  @override
  String get navNotes => 'Notas';

  @override
  String get navTasks => 'Tareas';

  @override
  String get navSettings => 'Ajustes';

  @override
  String get navStats => 'Estadísticas';

  @override
  String get navAssistant => 'Asistente';

  @override
  String get greetingMorning => 'Buenos días';

  @override
  String get greetingAfternoon => 'Buenas tardes';

  @override
  String get greetingEvening => 'Buenas noches';

  @override
  String get homeSubtitle => '¿Qué quieres capturar hoy?';

  @override
  String get newMeeting => 'Nueva reunión';

  @override
  String get startRecording => 'Iniciar grabación';

  @override
  String get recordNow => 'Grabar ahora';

  @override
  String get newNote => 'Nueva nota';

  @override
  String get dictateNote => 'Dictar nota';

  @override
  String get importFile => 'Importar archivo';

  @override
  String get aiAssistant => 'Asistente IA';

  @override
  String get searchHint => 'Buscar reuniones, notas, transcripciones…';

  @override
  String get recentRecordings => 'Grabaciones recientes';

  @override
  String get recentDocuments => 'Documentos recientes';

  @override
  String get recentNotes => 'Notas recientes';

  @override
  String get pendingTasks => 'Tareas pendientes';

  @override
  String get projects => 'Proyectos';

  @override
  String get folders => 'Carpetas';

  @override
  String get seeAll => 'Ver todo';

  @override
  String get storage => 'Almacenamiento';

  @override
  String storageUsed(Object size) {
    return '$size usados por Notelia';
  }

  @override
  String get emptyRecordings =>
      'Aún no hay grabaciones. Pulsa «Nueva reunión» para empezar.';

  @override
  String get emptyNotes => 'No hay notas.';

  @override
  String get emptyTasks => 'No hay tareas pendientes.';

  @override
  String get emptyDocuments => 'Todavía no se han generado documentos.';

  @override
  String get meetingDetails => 'Datos de la reunión (opcional)';

  @override
  String get meetingName => 'Nombre de la reunión';

  @override
  String get project => 'Proyecto';

  @override
  String get noProject => 'Sin proyecto';

  @override
  String get participants => 'Participantes';

  @override
  String get participantsHint => 'Nombres separados por comas (Nombre: cargo)';

  @override
  String get location => 'Lugar o plataforma';

  @override
  String get objective => 'Objetivo';

  @override
  String get meetingType => 'Tipo de reunión';

  @override
  String get dateTime => 'Fecha y hora';

  @override
  String get processingMode => 'Modo de análisis';

  @override
  String get customInstructions => 'Instrucciones personalizadas';

  @override
  String get modeBusiness => 'Reunión empresarial';

  @override
  String get modeProject => 'Reunión de proyecto';

  @override
  String get modeAcademic => 'Clase académica';

  @override
  String get modeConference => 'Conferencia';

  @override
  String get modeInterview => 'Entrevista';

  @override
  String get modeBrainstorm => 'Lluvia de ideas';

  @override
  String get modePersonal => 'Notas personales';

  @override
  String get modeCustom => 'Personalizado';

  @override
  String get consentTitle => 'Aviso de consentimiento';

  @override
  String get consentBody =>
      'Antes de grabar, informa a todos los participantes y obtén su consentimiento. Grabar sin permiso puede ser ilegal según tu país y las normas de la plataforma de reuniones.';

  @override
  String get understood => 'Entendido';

  @override
  String get recording => 'Grabando';

  @override
  String get paused => 'En pausa';

  @override
  String get pause => 'Pausar';

  @override
  String get resume => 'Reanudar';

  @override
  String get stopAndSave => 'Finalizar y guardar';

  @override
  String get addMarker => 'Marcar momento';

  @override
  String markerAdded(Object time) {
    return 'Momento marcado en $time';
  }

  @override
  String get quickNoteHint => 'Escribe notas durante la grabación…';

  @override
  String get saveNote => 'Guardar nota';

  @override
  String get discard => 'Descartar';

  @override
  String get discardRecordingQ =>
      '¿Descartar la grabación? El audio se eliminará.';

  @override
  String get micPermissionDenied =>
      'Se necesita permiso de micrófono para grabar.';

  @override
  String recordingError(Object error) {
    return 'No se pudo iniciar la grabación: $error';
  }

  @override
  String interruptedRecordings(int count) {
    return 'Se recuperaron $count grabaciones interrumpidas.';
  }

  @override
  String get continueRecording => 'Continuar grabando';

  @override
  String get statusRecording => 'Grabando';

  @override
  String get statusInterrupted => 'Interrumpida';

  @override
  String get statusRecorded => 'Sin transcribir';

  @override
  String get statusTranscribing => 'Transcribiendo';

  @override
  String get statusTranscribed => 'Transcrita';

  @override
  String get statusAnalyzed => 'Analizada';

  @override
  String get tabTranscript => 'Transcripción';

  @override
  String get tabSummary => 'Análisis';

  @override
  String get tabNotes => 'Notas';

  @override
  String get tabTasks => 'Tareas';

  @override
  String get tabDocuments => 'Documentos';

  @override
  String get transcribe => 'Transcribir';

  @override
  String get retranscribe => 'Volver a transcribir';

  @override
  String get resumeTranscription => 'Reanudar transcripción';

  @override
  String get cancel => 'Cancelar';

  @override
  String transcribingProgress(int percent) {
    return 'Transcribiendo… $percent%';
  }

  @override
  String get noModelInstalled =>
      'No hay un modelo de transcripción descargado. Descárgalo en Ajustes › Modelos.';

  @override
  String get goToModels => 'Ir a modelos';

  @override
  String get noTranscriptYet => 'Esta reunión aún no tiene transcripción.';

  @override
  String get searchInTranscript => 'Buscar en la transcripción';

  @override
  String get editSegment => 'Editar segmento';

  @override
  String get speaker => 'Interlocutor';

  @override
  String speakerN(int n) {
    return 'Interlocutor $n';
  }

  @override
  String get assignSpeaker => 'Asignar interlocutor';

  @override
  String get renameSpeaker => 'Nombre del interlocutor';

  @override
  String get noSpeaker => 'Sin interlocutor';

  @override
  String get allSpeakers => 'Todos';

  @override
  String get analyze => 'Analizar con IA';

  @override
  String get reanalyze => 'Volver a analizar';

  @override
  String get analyzing => 'Analizando…';

  @override
  String get analysisNeedsTranscript => 'Primero transcribe la reunión.';

  @override
  String get cloudConsentTitle => 'Envío a un servicio externo';

  @override
  String cloudConsentBody(Object provider) {
    return 'La transcripción se enviará a $provider. Requiere internet y puede generar costos según tu plan. ¿Continuar?';
  }

  @override
  String get continueAction => 'Continuar';

  @override
  String get useLocalInstead => 'Usar análisis local';

  @override
  String analysisVersion(Object date, Object generator) {
    return 'Versión del $date · $generator';
  }

  @override
  String get notVerified => 'No verificado en la transcripción: revisar';

  @override
  String get extractiveNotice =>
      'Análisis local por reglas: solo frases literales de la transcripción. Configura un modelo de IA para resúmenes redactados.';

  @override
  String get secTitle => 'Título sugerido';

  @override
  String get secObjective => 'Objetivo';

  @override
  String get secExecutive => 'Resumen ejecutivo';

  @override
  String get secDetailed => 'Resumen detallado';

  @override
  String get secTopics => 'Temas tratados';

  @override
  String get secKeyPoints => 'Puntos importantes';

  @override
  String get secDecisions => 'Decisiones';

  @override
  String get secAgreements => 'Acuerdos';

  @override
  String get secProposals => 'Propuestas';

  @override
  String get secProblems => 'Problemas';

  @override
  String get secSolutions => 'Soluciones';

  @override
  String get secCommitments => 'Compromisos';

  @override
  String get secTasks => 'Tareas detectadas';

  @override
  String get secQuestions => 'Preguntas sin responder';

  @override
  String get secNextSteps => 'Próximos pasos';

  @override
  String get secDates => 'Fechas mencionadas';

  @override
  String get secConclusions => 'Conclusiones';

  @override
  String get notSpecified => 'No especificado';

  @override
  String get generateDocument => 'Generar documento';

  @override
  String get documentType => 'Tipo de documento';

  @override
  String get sections => 'Secciones';

  @override
  String get options => 'Opciones';

  @override
  String get documentTitle => 'Título del documento';

  @override
  String get orgName => 'Nombre de la organización';

  @override
  String get minutesNumber => 'Número de acta';

  @override
  String get includeTimestamps => 'Incluir marcas de tiempo';

  @override
  String get includeQuotes => 'Incluir citas originales';

  @override
  String get includeTranscript => 'Incluir transcripción completa';

  @override
  String get pageNumbers => 'Numerar páginas';

  @override
  String get pageSize => 'Tamaño de página';

  @override
  String get font => 'Tipografía';

  @override
  String get fontSans => 'Sans (Noto Sans)';

  @override
  String get fontSerif => 'Serif (Noto Serif)';

  @override
  String get documentLanguage => 'Idioma del documento';

  @override
  String get color => 'Color';

  @override
  String get headerText => 'Texto del encabezado';

  @override
  String get footerText => 'Texto del pie de página';

  @override
  String get logo => 'Logotipo';

  @override
  String get chooseLogo => 'Elegir logotipo';

  @override
  String get removeLogo => 'Quitar logotipo';

  @override
  String get preview => 'Vista previa';

  @override
  String get editContent => 'Editar contenido';

  @override
  String get downloadPdf => 'Descargar PDF';

  @override
  String get downloadWord => 'Descargar Word';

  @override
  String get saveToLibrary => 'Guardar en la biblioteca';

  @override
  String get share => 'Compartir';

  @override
  String get print => 'Imprimir';

  @override
  String get copyContent => 'Copiar contenido';

  @override
  String get regenerate => 'Regenerar';

  @override
  String get moreFormats => 'Más formatos';

  @override
  String savedTo(Object path) {
    return 'Guardado: $path';
  }

  @override
  String get copied => 'Copiado al portapapeles';

  @override
  String get exportSubtitles => 'Exportar subtítulos';

  @override
  String get exportCsv => 'Exportar CSV';

  @override
  String get saveTemplate => 'Guardar como plantilla';

  @override
  String get templateName => 'Nombre de la plantilla';

  @override
  String get templates => 'Plantillas';

  @override
  String get templateSaved => 'Plantilla guardada';

  @override
  String get docMinutes => 'Acta formal de reunión';

  @override
  String get docExecutive => 'Resumen ejecutivo';

  @override
  String get docDetailed => 'Informe detallado';

  @override
  String get docTranscript => 'Transcripción completa';

  @override
  String get docAgreements => 'Acuerdos y compromisos';

  @override
  String get docActionPlan => 'Plan de acción';

  @override
  String get docFollowUp => 'Informe de seguimiento';

  @override
  String get docAcademic => 'Apuntes académicos';

  @override
  String get docRequirements => 'Documento de requisitos';

  @override
  String get docCustom => 'Documento personalizado';

  @override
  String get noAnalysisForDoc =>
      'Esta reunión aún no tiene análisis: el documento solo incluirá datos básicos y transcripción.';

  @override
  String get notes => 'Notas';

  @override
  String get untitledNote => 'Nota sin título';

  @override
  String get noteTitle => 'Título';

  @override
  String get noteBodyHint =>
      'Escribe aquí… (Markdown: # título, - lista, - [ ] casilla)';

  @override
  String get pin => 'Fijar';

  @override
  String get unpin => 'Desfijar';

  @override
  String get favorite => 'Favorita';

  @override
  String get archive => 'Archivar';

  @override
  String get unarchive => 'Desarchivar';

  @override
  String get archived => 'Archivadas';

  @override
  String get delete => 'Eliminar';

  @override
  String get deleteForever => 'Eliminar definitivamente';

  @override
  String get restore => 'Restaurar';

  @override
  String get trash => 'Papelera';

  @override
  String get movedToTrash => 'Movido a la papelera';

  @override
  String get undo => 'Deshacer';

  @override
  String get saved => 'Guardado';

  @override
  String get edit => 'Editar';

  @override
  String get preview2 => 'Vista';

  @override
  String get aiImprove => 'Mejorar redacción';

  @override
  String get aiFixSpelling => 'Corregir ortografía';

  @override
  String get aiSummarize => 'Resumir';

  @override
  String get aiExpand => 'Ampliar';

  @override
  String get aiTranslate => 'Traducir';

  @override
  String get aiOrganize => 'Organizar ideas';

  @override
  String get aiToTasks => 'Convertir en tareas';

  @override
  String get aiNeedsModel =>
      'Esta función necesita un modelo de IA configurado en Ajustes.';

  @override
  String get aiResult => 'Resultado de la IA';

  @override
  String get replace => 'Reemplazar';

  @override
  String get insert => 'Insertar';

  @override
  String get dictation => 'Dictado';

  @override
  String get dictationHint => 'Habla y pulsa detener para transcribir.';

  @override
  String get stop => 'Detener';

  @override
  String get transcribingShort => 'Transcribiendo…';

  @override
  String linkedMeeting(Object title) {
    return 'Vinculada a: $title';
  }

  @override
  String get tasks => 'Tareas';

  @override
  String get newTask => 'Nueva tarea';

  @override
  String get taskTitle => 'Título';

  @override
  String get description => 'Descripción';

  @override
  String get assignee => 'Responsable';

  @override
  String get dueDate => 'Fecha límite';

  @override
  String get priority => 'Prioridad';

  @override
  String get status => 'Estado';

  @override
  String get reminder => 'Recordatorio';

  @override
  String get priorityLow => 'Baja';

  @override
  String get priorityMedium => 'Media';

  @override
  String get priorityHigh => 'Alta';

  @override
  String get priorityUrgent => 'Urgente';

  @override
  String get statusPending => 'Pendiente';

  @override
  String get statusInProgress => 'En progreso';

  @override
  String get statusDone => 'Completada';

  @override
  String get statusCancelled => 'Cancelada';

  @override
  String get viewList => 'Lista';

  @override
  String get viewKanban => 'Tablero';

  @override
  String get viewCalendar => 'Calendario';

  @override
  String suggestedTasks(int count) {
    return 'Tareas sugeridas por IA ($count)';
  }

  @override
  String get suggestedTasksHint =>
      'Revisa y aprueba antes de añadirlas a tu lista.';

  @override
  String get approve => 'Aprobar';

  @override
  String get approveAll => 'Aprobar todas';

  @override
  String get reject => 'Rechazar';

  @override
  String fromMeeting(Object title) {
    return 'De: $title';
  }

  @override
  String get noDate => 'Sin fecha';

  @override
  String get overdue => 'Vencida';

  @override
  String get library => 'Biblioteca';

  @override
  String get meetings => 'Reuniones';

  @override
  String get documents => 'Documentos';

  @override
  String get sortBy => 'Ordenar';

  @override
  String get sortDate => 'Fecha';

  @override
  String get sortName => 'Nombre';

  @override
  String get sortSize => 'Tamaño';

  @override
  String get favorites => 'Favoritos';

  @override
  String get all => 'Todo';

  @override
  String get filterProject => 'Filtrar por proyecto';

  @override
  String get newProject => 'Nuevo proyecto';

  @override
  String get projectName => 'Nombre del proyecto';

  @override
  String get newFolder => 'Nueva carpeta';

  @override
  String get folderName => 'Nombre de la carpeta';

  @override
  String get moveTo => 'Mover a…';

  @override
  String get rename => 'Cambiar nombre';

  @override
  String get tags => 'Etiquetas';

  @override
  String get open => 'Abrir';

  @override
  String get settings => 'Ajustes';

  @override
  String get general => 'General';

  @override
  String get yourName => 'Tu nombre';

  @override
  String get language => 'Idioma';

  @override
  String get systemLanguage => 'Idioma del sistema';

  @override
  String get theme => 'Tema';

  @override
  String get themeSystem => 'Sistema';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeDark => 'Oscuro';

  @override
  String get recordingSettings => 'Grabación';

  @override
  String get quality => 'Calidad';

  @override
  String get quality16 => 'Voz 16 kHz (recomendada, ~115 MB/h)';

  @override
  String get quality32 => 'Alta 32 kHz (~230 MB/h)';

  @override
  String get quality48 => 'Máxima 48 kHz (~345 MB/h)';

  @override
  String get microphone => 'Micrófono';

  @override
  String get defaultMic => 'Predeterminado del sistema';

  @override
  String get transcription => 'Transcripción';

  @override
  String get transcriptionModel => 'Modelo de transcripción';

  @override
  String get transcriptionLanguage => 'Idioma de la transcripción';

  @override
  String get autoDetect => 'Detección automática';

  @override
  String get autoTranscribe => 'Transcribir automáticamente al terminar';

  @override
  String get models => 'Modelos';

  @override
  String get manageModels => 'Administrar modelos';

  @override
  String get download => 'Descargar';

  @override
  String get installed => 'Instalado';

  @override
  String get recommended => 'Recomendado';

  @override
  String get use => 'Usar';

  @override
  String get inUse => 'En uso';

  @override
  String modelSize(Object size) {
    return 'Descarga: $size';
  }

  @override
  String modelRam(Object ram) {
    return 'RAM mínima: $ram';
  }

  @override
  String get modelSpeed => 'Velocidad';

  @override
  String get modelQuality => 'Calidad';

  @override
  String get desktopOnly => 'Solo escritorio';

  @override
  String deviceRam(Object ram) {
    return 'Memoria del dispositivo: $ram';
  }

  @override
  String get downloadNeedsInternet =>
      'La descarga requiere internet. Después, la transcripción funciona sin conexión.';

  @override
  String get aiSettings => 'Inteligencia artificial';

  @override
  String get aiProvider => 'Proveedor de IA';

  @override
  String get aiModel => 'Modelo';

  @override
  String get aiBaseUrl => 'URL del servidor';

  @override
  String get apiKey => 'Clave de API';

  @override
  String get apiKeySaved => 'Clave guardada de forma segura';

  @override
  String get testConnection => 'Probar conexión';

  @override
  String get connectionOk => 'Conexión correcta';

  @override
  String get providerLocal => 'Local: los datos no salen de tu equipo o red';

  @override
  String get providerCloud =>
      'Externo: requiere internet, envía datos y puede tener costo';

  @override
  String get anthropicNote =>
      'La API de Anthropic usa una clave de la consola de Claude; es un servicio distinto de una suscripción a Claude o Claude Code.';

  @override
  String get documentSettings => 'Documentos';

  @override
  String get defaultFormat => 'Formato predeterminado';

  @override
  String get storageSettings => 'Almacenamiento y copias';

  @override
  String get audio => 'Audio';

  @override
  String get createBackup => 'Crear copia de seguridad';

  @override
  String get restoreBackup => 'Restaurar copia';

  @override
  String backupCreated(Object path) {
    return 'Copia creada: $path';
  }

  @override
  String get restoreConfirm =>
      'Restaurar reemplazará los datos actuales. Se creará antes una copia automática. ¿Continuar?';

  @override
  String get restoreDone => 'Copia restaurada. Reinicia la aplicación.';

  @override
  String get emptyTrash => 'Vaciar papelera';

  @override
  String get privacy => 'Privacidad y seguridad';

  @override
  String get privacyBody =>
      'Notelia guarda tus grabaciones, transcripciones y documentos solo en este dispositivo. No hay publicidad ni rastreo. Nada se envía a servicios externos sin tu autorización.';

  @override
  String get exportAllData => 'Exportar todos mis datos';

  @override
  String get deleteAllData => 'Eliminar todos mis datos';

  @override
  String get deleteAllConfirm =>
      'Se eliminarán permanentemente todas las grabaciones, notas, tareas y documentos. Esta acción no se puede deshacer. Escribe ELIMINAR para confirmar.';

  @override
  String get deleteWord => 'ELIMINAR';

  @override
  String get about => 'Acerca de';

  @override
  String version(Object v) {
    return 'Versión $v';
  }

  @override
  String get licenses => 'Licencias';

  @override
  String get assistantTitle => 'Asistente de reuniones';

  @override
  String get assistantHint => 'Pregunta sobre tus reuniones y notas…';

  @override
  String get assistantScope => 'Ámbito';

  @override
  String get scopeAll => 'Toda la biblioteca';

  @override
  String get scopeMeeting => 'Esta reunión';

  @override
  String get scopeProject => 'Proyecto';

  @override
  String get sources => 'Fuentes';

  @override
  String get assistantNoModel =>
      'Sin modelo de IA configurado: se muestran los fragmentos más relevantes encontrados.';

  @override
  String get noResults => 'Sin resultados';

  @override
  String get stats => 'Estadísticas';

  @override
  String get hoursRecorded => 'Horas grabadas';

  @override
  String get meetingsCount => 'Reuniones';

  @override
  String get notesCount => 'Notas';

  @override
  String get docsCount => 'Documentos';

  @override
  String get tasksPending => 'Tareas pendientes';

  @override
  String get tasksDone => 'Tareas completadas';

  @override
  String get weeklyActivity => 'Actividad semanal (minutos grabados)';

  @override
  String get byProject => 'Tiempo por proyecto';

  @override
  String get aiUsage => 'Análisis por proveedor';

  @override
  String get save => 'Guardar';

  @override
  String get close => 'Cerrar';

  @override
  String get ok => 'Aceptar';

  @override
  String error(Object message) {
    return 'Error: $message';
  }

  @override
  String get importing => 'Importando…';

  @override
  String get importDone => 'Archivo importado';

  @override
  String importUnsupported(Object ext) {
    return 'Formato no compatible: $ext';
  }

  @override
  String get importTooLarge => 'El archivo es demasiado grande (máx. 4 GB).';

  @override
  String get importCorrupt =>
      'No se pudo leer el archivo (dañado o formato no válido).';

  @override
  String get importNoDecoder =>
      'Para importar este formato en escritorio instala ffmpeg (o convierte el archivo a WAV).';

  @override
  String get importEmpty => 'El archivo está vacío.';

  @override
  String get importAudio => 'Audio o vídeo';

  @override
  String get importDocument => 'Documento (TXT, MD, PDF, DOCX)';

  @override
  String get playbackSpeed => 'Velocidad';

  @override
  String get markers => 'Marcadores';

  @override
  String get duration => 'Duración';

  @override
  String get untitledMeeting => 'Reunión sin título';

  @override
  String get meetingInfo => 'Información';

  @override
  String get moveToTrashQ => '¿Mover a la papelera?';

  @override
  String get liveAssistant => 'Asistente durante la reunión';

  @override
  String get liveAssistantHint =>
      'Detecta decisiones, tareas y fechas mientras grabas (consume más batería).';

  @override
  String get liveDetected => 'Detectado en vivo';

  @override
  String get done => 'Listo';

  @override
  String get backups => 'Copias de seguridad';
}
