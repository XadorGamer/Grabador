import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
  ];

  /// No description provided for @appName.
  ///
  /// In es, this message translates to:
  /// **'Notelia AI'**
  String get appName;

  /// No description provided for @navHome.
  ///
  /// In es, this message translates to:
  /// **'Inicio'**
  String get navHome;

  /// No description provided for @navLibrary.
  ///
  /// In es, this message translates to:
  /// **'Biblioteca'**
  String get navLibrary;

  /// No description provided for @navNotes.
  ///
  /// In es, this message translates to:
  /// **'Notas'**
  String get navNotes;

  /// No description provided for @navTasks.
  ///
  /// In es, this message translates to:
  /// **'Tareas'**
  String get navTasks;

  /// No description provided for @navSettings.
  ///
  /// In es, this message translates to:
  /// **'Ajustes'**
  String get navSettings;

  /// No description provided for @navStats.
  ///
  /// In es, this message translates to:
  /// **'Estadísticas'**
  String get navStats;

  /// No description provided for @navAssistant.
  ///
  /// In es, this message translates to:
  /// **'Asistente'**
  String get navAssistant;

  /// No description provided for @greetingMorning.
  ///
  /// In es, this message translates to:
  /// **'Buenos días'**
  String get greetingMorning;

  /// No description provided for @greetingAfternoon.
  ///
  /// In es, this message translates to:
  /// **'Buenas tardes'**
  String get greetingAfternoon;

  /// No description provided for @greetingEvening.
  ///
  /// In es, this message translates to:
  /// **'Buenas noches'**
  String get greetingEvening;

  /// No description provided for @homeSubtitle.
  ///
  /// In es, this message translates to:
  /// **'¿Qué quieres capturar hoy?'**
  String get homeSubtitle;

  /// No description provided for @newMeeting.
  ///
  /// In es, this message translates to:
  /// **'Nueva reunión'**
  String get newMeeting;

  /// No description provided for @startRecording.
  ///
  /// In es, this message translates to:
  /// **'Iniciar grabación'**
  String get startRecording;

  /// No description provided for @recordNow.
  ///
  /// In es, this message translates to:
  /// **'Grabar ahora'**
  String get recordNow;

  /// No description provided for @newNote.
  ///
  /// In es, this message translates to:
  /// **'Nueva nota'**
  String get newNote;

  /// No description provided for @dictateNote.
  ///
  /// In es, this message translates to:
  /// **'Dictar nota'**
  String get dictateNote;

  /// No description provided for @importFile.
  ///
  /// In es, this message translates to:
  /// **'Importar archivo'**
  String get importFile;

  /// No description provided for @aiAssistant.
  ///
  /// In es, this message translates to:
  /// **'Asistente IA'**
  String get aiAssistant;

  /// No description provided for @searchHint.
  ///
  /// In es, this message translates to:
  /// **'Buscar reuniones, notas, transcripciones…'**
  String get searchHint;

  /// No description provided for @recentRecordings.
  ///
  /// In es, this message translates to:
  /// **'Grabaciones recientes'**
  String get recentRecordings;

  /// No description provided for @recentDocuments.
  ///
  /// In es, this message translates to:
  /// **'Documentos recientes'**
  String get recentDocuments;

  /// No description provided for @recentNotes.
  ///
  /// In es, this message translates to:
  /// **'Notas recientes'**
  String get recentNotes;

  /// No description provided for @pendingTasks.
  ///
  /// In es, this message translates to:
  /// **'Tareas pendientes'**
  String get pendingTasks;

  /// No description provided for @projects.
  ///
  /// In es, this message translates to:
  /// **'Proyectos'**
  String get projects;

  /// No description provided for @folders.
  ///
  /// In es, this message translates to:
  /// **'Carpetas'**
  String get folders;

  /// No description provided for @seeAll.
  ///
  /// In es, this message translates to:
  /// **'Ver todo'**
  String get seeAll;

  /// No description provided for @storage.
  ///
  /// In es, this message translates to:
  /// **'Almacenamiento'**
  String get storage;

  /// No description provided for @storageUsed.
  ///
  /// In es, this message translates to:
  /// **'{size} usados por Notelia'**
  String storageUsed(Object size);

  /// No description provided for @emptyRecordings.
  ///
  /// In es, this message translates to:
  /// **'Aún no hay grabaciones. Pulsa «Nueva reunión» para empezar.'**
  String get emptyRecordings;

  /// No description provided for @emptyNotes.
  ///
  /// In es, this message translates to:
  /// **'No hay notas.'**
  String get emptyNotes;

  /// No description provided for @emptyTasks.
  ///
  /// In es, this message translates to:
  /// **'No hay tareas pendientes.'**
  String get emptyTasks;

  /// No description provided for @emptyDocuments.
  ///
  /// In es, this message translates to:
  /// **'Todavía no se han generado documentos.'**
  String get emptyDocuments;

  /// No description provided for @meetingDetails.
  ///
  /// In es, this message translates to:
  /// **'Datos de la reunión (opcional)'**
  String get meetingDetails;

  /// No description provided for @meetingName.
  ///
  /// In es, this message translates to:
  /// **'Nombre de la reunión'**
  String get meetingName;

  /// No description provided for @project.
  ///
  /// In es, this message translates to:
  /// **'Proyecto'**
  String get project;

  /// No description provided for @noProject.
  ///
  /// In es, this message translates to:
  /// **'Sin proyecto'**
  String get noProject;

  /// No description provided for @participants.
  ///
  /// In es, this message translates to:
  /// **'Participantes'**
  String get participants;

  /// No description provided for @participantsHint.
  ///
  /// In es, this message translates to:
  /// **'Nombres separados por comas (Nombre: cargo)'**
  String get participantsHint;

  /// No description provided for @location.
  ///
  /// In es, this message translates to:
  /// **'Lugar o plataforma'**
  String get location;

  /// No description provided for @objective.
  ///
  /// In es, this message translates to:
  /// **'Objetivo'**
  String get objective;

  /// No description provided for @meetingType.
  ///
  /// In es, this message translates to:
  /// **'Tipo de reunión'**
  String get meetingType;

  /// No description provided for @dateTime.
  ///
  /// In es, this message translates to:
  /// **'Fecha y hora'**
  String get dateTime;

  /// No description provided for @processingMode.
  ///
  /// In es, this message translates to:
  /// **'Modo de análisis'**
  String get processingMode;

  /// No description provided for @customInstructions.
  ///
  /// In es, this message translates to:
  /// **'Instrucciones personalizadas'**
  String get customInstructions;

  /// No description provided for @modeBusiness.
  ///
  /// In es, this message translates to:
  /// **'Reunión empresarial'**
  String get modeBusiness;

  /// No description provided for @modeProject.
  ///
  /// In es, this message translates to:
  /// **'Reunión de proyecto'**
  String get modeProject;

  /// No description provided for @modeAcademic.
  ///
  /// In es, this message translates to:
  /// **'Clase académica'**
  String get modeAcademic;

  /// No description provided for @modeConference.
  ///
  /// In es, this message translates to:
  /// **'Conferencia'**
  String get modeConference;

  /// No description provided for @modeInterview.
  ///
  /// In es, this message translates to:
  /// **'Entrevista'**
  String get modeInterview;

  /// No description provided for @modeBrainstorm.
  ///
  /// In es, this message translates to:
  /// **'Lluvia de ideas'**
  String get modeBrainstorm;

  /// No description provided for @modePersonal.
  ///
  /// In es, this message translates to:
  /// **'Notas personales'**
  String get modePersonal;

  /// No description provided for @modeCustom.
  ///
  /// In es, this message translates to:
  /// **'Personalizado'**
  String get modeCustom;

  /// No description provided for @consentTitle.
  ///
  /// In es, this message translates to:
  /// **'Aviso de consentimiento'**
  String get consentTitle;

  /// No description provided for @consentBody.
  ///
  /// In es, this message translates to:
  /// **'Antes de grabar, informa a todos los participantes y obtén su consentimiento. Grabar sin permiso puede ser ilegal según tu país y las normas de la plataforma de reuniones.'**
  String get consentBody;

  /// No description provided for @understood.
  ///
  /// In es, this message translates to:
  /// **'Entendido'**
  String get understood;

  /// No description provided for @recording.
  ///
  /// In es, this message translates to:
  /// **'Grabando'**
  String get recording;

  /// No description provided for @paused.
  ///
  /// In es, this message translates to:
  /// **'En pausa'**
  String get paused;

  /// No description provided for @pause.
  ///
  /// In es, this message translates to:
  /// **'Pausar'**
  String get pause;

  /// No description provided for @resume.
  ///
  /// In es, this message translates to:
  /// **'Reanudar'**
  String get resume;

  /// No description provided for @stopAndSave.
  ///
  /// In es, this message translates to:
  /// **'Finalizar y guardar'**
  String get stopAndSave;

  /// No description provided for @addMarker.
  ///
  /// In es, this message translates to:
  /// **'Marcar momento'**
  String get addMarker;

  /// No description provided for @markerAdded.
  ///
  /// In es, this message translates to:
  /// **'Momento marcado en {time}'**
  String markerAdded(Object time);

  /// No description provided for @quickNoteHint.
  ///
  /// In es, this message translates to:
  /// **'Escribe notas durante la grabación…'**
  String get quickNoteHint;

  /// No description provided for @saveNote.
  ///
  /// In es, this message translates to:
  /// **'Guardar nota'**
  String get saveNote;

  /// No description provided for @discard.
  ///
  /// In es, this message translates to:
  /// **'Descartar'**
  String get discard;

  /// No description provided for @discardRecordingQ.
  ///
  /// In es, this message translates to:
  /// **'¿Descartar la grabación? El audio se eliminará.'**
  String get discardRecordingQ;

  /// No description provided for @micPermissionDenied.
  ///
  /// In es, this message translates to:
  /// **'Se necesita permiso de micrófono para grabar.'**
  String get micPermissionDenied;

  /// No description provided for @recordingError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo iniciar la grabación: {error}'**
  String recordingError(Object error);

  /// No description provided for @interruptedRecordings.
  ///
  /// In es, this message translates to:
  /// **'Se recuperaron {count} grabaciones interrumpidas.'**
  String interruptedRecordings(int count);

  /// No description provided for @continueRecording.
  ///
  /// In es, this message translates to:
  /// **'Continuar grabando'**
  String get continueRecording;

  /// No description provided for @statusRecording.
  ///
  /// In es, this message translates to:
  /// **'Grabando'**
  String get statusRecording;

  /// No description provided for @statusInterrupted.
  ///
  /// In es, this message translates to:
  /// **'Interrumpida'**
  String get statusInterrupted;

  /// No description provided for @statusRecorded.
  ///
  /// In es, this message translates to:
  /// **'Sin transcribir'**
  String get statusRecorded;

  /// No description provided for @statusTranscribing.
  ///
  /// In es, this message translates to:
  /// **'Transcribiendo'**
  String get statusTranscribing;

  /// No description provided for @statusTranscribed.
  ///
  /// In es, this message translates to:
  /// **'Transcrita'**
  String get statusTranscribed;

  /// No description provided for @statusAnalyzed.
  ///
  /// In es, this message translates to:
  /// **'Analizada'**
  String get statusAnalyzed;

  /// No description provided for @tabTranscript.
  ///
  /// In es, this message translates to:
  /// **'Transcripción'**
  String get tabTranscript;

  /// No description provided for @tabSummary.
  ///
  /// In es, this message translates to:
  /// **'Análisis'**
  String get tabSummary;

  /// No description provided for @tabNotes.
  ///
  /// In es, this message translates to:
  /// **'Notas'**
  String get tabNotes;

  /// No description provided for @tabTasks.
  ///
  /// In es, this message translates to:
  /// **'Tareas'**
  String get tabTasks;

  /// No description provided for @tabDocuments.
  ///
  /// In es, this message translates to:
  /// **'Documentos'**
  String get tabDocuments;

  /// No description provided for @transcribe.
  ///
  /// In es, this message translates to:
  /// **'Transcribir'**
  String get transcribe;

  /// No description provided for @retranscribe.
  ///
  /// In es, this message translates to:
  /// **'Volver a transcribir'**
  String get retranscribe;

  /// No description provided for @resumeTranscription.
  ///
  /// In es, this message translates to:
  /// **'Reanudar transcripción'**
  String get resumeTranscription;

  /// No description provided for @cancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get cancel;

  /// No description provided for @transcribingProgress.
  ///
  /// In es, this message translates to:
  /// **'Transcribiendo… {percent}%'**
  String transcribingProgress(int percent);

  /// No description provided for @noModelInstalled.
  ///
  /// In es, this message translates to:
  /// **'No hay un modelo de transcripción descargado. Descárgalo en Ajustes › Modelos.'**
  String get noModelInstalled;

  /// No description provided for @goToModels.
  ///
  /// In es, this message translates to:
  /// **'Ir a modelos'**
  String get goToModels;

  /// No description provided for @noTranscriptYet.
  ///
  /// In es, this message translates to:
  /// **'Esta reunión aún no tiene transcripción.'**
  String get noTranscriptYet;

  /// No description provided for @searchInTranscript.
  ///
  /// In es, this message translates to:
  /// **'Buscar en la transcripción'**
  String get searchInTranscript;

  /// No description provided for @editSegment.
  ///
  /// In es, this message translates to:
  /// **'Editar segmento'**
  String get editSegment;

  /// No description provided for @speaker.
  ///
  /// In es, this message translates to:
  /// **'Interlocutor'**
  String get speaker;

  /// No description provided for @speakerN.
  ///
  /// In es, this message translates to:
  /// **'Interlocutor {n}'**
  String speakerN(int n);

  /// No description provided for @assignSpeaker.
  ///
  /// In es, this message translates to:
  /// **'Asignar interlocutor'**
  String get assignSpeaker;

  /// No description provided for @renameSpeaker.
  ///
  /// In es, this message translates to:
  /// **'Nombre del interlocutor'**
  String get renameSpeaker;

  /// No description provided for @noSpeaker.
  ///
  /// In es, this message translates to:
  /// **'Sin interlocutor'**
  String get noSpeaker;

  /// No description provided for @allSpeakers.
  ///
  /// In es, this message translates to:
  /// **'Todos'**
  String get allSpeakers;

  /// No description provided for @analyze.
  ///
  /// In es, this message translates to:
  /// **'Analizar con IA'**
  String get analyze;

  /// No description provided for @reanalyze.
  ///
  /// In es, this message translates to:
  /// **'Volver a analizar'**
  String get reanalyze;

  /// No description provided for @analyzing.
  ///
  /// In es, this message translates to:
  /// **'Analizando…'**
  String get analyzing;

  /// No description provided for @analysisNeedsTranscript.
  ///
  /// In es, this message translates to:
  /// **'Primero transcribe la reunión.'**
  String get analysisNeedsTranscript;

  /// No description provided for @cloudConsentTitle.
  ///
  /// In es, this message translates to:
  /// **'Envío a un servicio externo'**
  String get cloudConsentTitle;

  /// No description provided for @cloudConsentBody.
  ///
  /// In es, this message translates to:
  /// **'La transcripción se enviará a {provider}. Requiere internet y puede generar costos según tu plan. ¿Continuar?'**
  String cloudConsentBody(Object provider);

  /// No description provided for @continueAction.
  ///
  /// In es, this message translates to:
  /// **'Continuar'**
  String get continueAction;

  /// No description provided for @useLocalInstead.
  ///
  /// In es, this message translates to:
  /// **'Usar análisis local'**
  String get useLocalInstead;

  /// No description provided for @analysisVersion.
  ///
  /// In es, this message translates to:
  /// **'Versión del {date} · {generator}'**
  String analysisVersion(Object date, Object generator);

  /// No description provided for @notVerified.
  ///
  /// In es, this message translates to:
  /// **'No verificado en la transcripción: revisar'**
  String get notVerified;

  /// No description provided for @extractiveNotice.
  ///
  /// In es, this message translates to:
  /// **'Análisis local por reglas: solo frases literales de la transcripción. Configura un modelo de IA para resúmenes redactados.'**
  String get extractiveNotice;

  /// No description provided for @secTitle.
  ///
  /// In es, this message translates to:
  /// **'Título sugerido'**
  String get secTitle;

  /// No description provided for @secObjective.
  ///
  /// In es, this message translates to:
  /// **'Objetivo'**
  String get secObjective;

  /// No description provided for @secExecutive.
  ///
  /// In es, this message translates to:
  /// **'Resumen ejecutivo'**
  String get secExecutive;

  /// No description provided for @secDetailed.
  ///
  /// In es, this message translates to:
  /// **'Resumen detallado'**
  String get secDetailed;

  /// No description provided for @secTopics.
  ///
  /// In es, this message translates to:
  /// **'Temas tratados'**
  String get secTopics;

  /// No description provided for @secKeyPoints.
  ///
  /// In es, this message translates to:
  /// **'Puntos importantes'**
  String get secKeyPoints;

  /// No description provided for @secDecisions.
  ///
  /// In es, this message translates to:
  /// **'Decisiones'**
  String get secDecisions;

  /// No description provided for @secAgreements.
  ///
  /// In es, this message translates to:
  /// **'Acuerdos'**
  String get secAgreements;

  /// No description provided for @secProposals.
  ///
  /// In es, this message translates to:
  /// **'Propuestas'**
  String get secProposals;

  /// No description provided for @secProblems.
  ///
  /// In es, this message translates to:
  /// **'Problemas'**
  String get secProblems;

  /// No description provided for @secSolutions.
  ///
  /// In es, this message translates to:
  /// **'Soluciones'**
  String get secSolutions;

  /// No description provided for @secCommitments.
  ///
  /// In es, this message translates to:
  /// **'Compromisos'**
  String get secCommitments;

  /// No description provided for @secTasks.
  ///
  /// In es, this message translates to:
  /// **'Tareas detectadas'**
  String get secTasks;

  /// No description provided for @secQuestions.
  ///
  /// In es, this message translates to:
  /// **'Preguntas sin responder'**
  String get secQuestions;

  /// No description provided for @secNextSteps.
  ///
  /// In es, this message translates to:
  /// **'Próximos pasos'**
  String get secNextSteps;

  /// No description provided for @secDates.
  ///
  /// In es, this message translates to:
  /// **'Fechas mencionadas'**
  String get secDates;

  /// No description provided for @secConclusions.
  ///
  /// In es, this message translates to:
  /// **'Conclusiones'**
  String get secConclusions;

  /// No description provided for @notSpecified.
  ///
  /// In es, this message translates to:
  /// **'No especificado'**
  String get notSpecified;

  /// No description provided for @generateDocument.
  ///
  /// In es, this message translates to:
  /// **'Generar documento'**
  String get generateDocument;

  /// No description provided for @documentType.
  ///
  /// In es, this message translates to:
  /// **'Tipo de documento'**
  String get documentType;

  /// No description provided for @sections.
  ///
  /// In es, this message translates to:
  /// **'Secciones'**
  String get sections;

  /// No description provided for @options.
  ///
  /// In es, this message translates to:
  /// **'Opciones'**
  String get options;

  /// No description provided for @documentTitle.
  ///
  /// In es, this message translates to:
  /// **'Título del documento'**
  String get documentTitle;

  /// No description provided for @orgName.
  ///
  /// In es, this message translates to:
  /// **'Nombre de la organización'**
  String get orgName;

  /// No description provided for @minutesNumber.
  ///
  /// In es, this message translates to:
  /// **'Número de acta'**
  String get minutesNumber;

  /// No description provided for @includeTimestamps.
  ///
  /// In es, this message translates to:
  /// **'Incluir marcas de tiempo'**
  String get includeTimestamps;

  /// No description provided for @includeQuotes.
  ///
  /// In es, this message translates to:
  /// **'Incluir citas originales'**
  String get includeQuotes;

  /// No description provided for @includeTranscript.
  ///
  /// In es, this message translates to:
  /// **'Incluir transcripción completa'**
  String get includeTranscript;

  /// No description provided for @pageNumbers.
  ///
  /// In es, this message translates to:
  /// **'Numerar páginas'**
  String get pageNumbers;

  /// No description provided for @pageSize.
  ///
  /// In es, this message translates to:
  /// **'Tamaño de página'**
  String get pageSize;

  /// No description provided for @font.
  ///
  /// In es, this message translates to:
  /// **'Tipografía'**
  String get font;

  /// No description provided for @fontSans.
  ///
  /// In es, this message translates to:
  /// **'Sans (Noto Sans)'**
  String get fontSans;

  /// No description provided for @fontSerif.
  ///
  /// In es, this message translates to:
  /// **'Serif (Noto Serif)'**
  String get fontSerif;

  /// No description provided for @documentLanguage.
  ///
  /// In es, this message translates to:
  /// **'Idioma del documento'**
  String get documentLanguage;

  /// No description provided for @color.
  ///
  /// In es, this message translates to:
  /// **'Color'**
  String get color;

  /// No description provided for @headerText.
  ///
  /// In es, this message translates to:
  /// **'Texto del encabezado'**
  String get headerText;

  /// No description provided for @footerText.
  ///
  /// In es, this message translates to:
  /// **'Texto del pie de página'**
  String get footerText;

  /// No description provided for @logo.
  ///
  /// In es, this message translates to:
  /// **'Logotipo'**
  String get logo;

  /// No description provided for @chooseLogo.
  ///
  /// In es, this message translates to:
  /// **'Elegir logotipo'**
  String get chooseLogo;

  /// No description provided for @removeLogo.
  ///
  /// In es, this message translates to:
  /// **'Quitar logotipo'**
  String get removeLogo;

  /// No description provided for @preview.
  ///
  /// In es, this message translates to:
  /// **'Vista previa'**
  String get preview;

  /// No description provided for @editContent.
  ///
  /// In es, this message translates to:
  /// **'Editar contenido'**
  String get editContent;

  /// No description provided for @downloadPdf.
  ///
  /// In es, this message translates to:
  /// **'Descargar PDF'**
  String get downloadPdf;

  /// No description provided for @downloadWord.
  ///
  /// In es, this message translates to:
  /// **'Descargar Word'**
  String get downloadWord;

  /// No description provided for @saveToLibrary.
  ///
  /// In es, this message translates to:
  /// **'Guardar en la biblioteca'**
  String get saveToLibrary;

  /// No description provided for @share.
  ///
  /// In es, this message translates to:
  /// **'Compartir'**
  String get share;

  /// No description provided for @print.
  ///
  /// In es, this message translates to:
  /// **'Imprimir'**
  String get print;

  /// No description provided for @copyContent.
  ///
  /// In es, this message translates to:
  /// **'Copiar contenido'**
  String get copyContent;

  /// No description provided for @regenerate.
  ///
  /// In es, this message translates to:
  /// **'Regenerar'**
  String get regenerate;

  /// No description provided for @moreFormats.
  ///
  /// In es, this message translates to:
  /// **'Más formatos'**
  String get moreFormats;

  /// No description provided for @savedTo.
  ///
  /// In es, this message translates to:
  /// **'Guardado: {path}'**
  String savedTo(Object path);

  /// No description provided for @copied.
  ///
  /// In es, this message translates to:
  /// **'Copiado al portapapeles'**
  String get copied;

  /// No description provided for @exportSubtitles.
  ///
  /// In es, this message translates to:
  /// **'Exportar subtítulos'**
  String get exportSubtitles;

  /// No description provided for @exportCsv.
  ///
  /// In es, this message translates to:
  /// **'Exportar CSV'**
  String get exportCsv;

  /// No description provided for @saveTemplate.
  ///
  /// In es, this message translates to:
  /// **'Guardar como plantilla'**
  String get saveTemplate;

  /// No description provided for @templateName.
  ///
  /// In es, this message translates to:
  /// **'Nombre de la plantilla'**
  String get templateName;

  /// No description provided for @templates.
  ///
  /// In es, this message translates to:
  /// **'Plantillas'**
  String get templates;

  /// No description provided for @templateSaved.
  ///
  /// In es, this message translates to:
  /// **'Plantilla guardada'**
  String get templateSaved;

  /// No description provided for @docMinutes.
  ///
  /// In es, this message translates to:
  /// **'Acta formal de reunión'**
  String get docMinutes;

  /// No description provided for @docExecutive.
  ///
  /// In es, this message translates to:
  /// **'Resumen ejecutivo'**
  String get docExecutive;

  /// No description provided for @docDetailed.
  ///
  /// In es, this message translates to:
  /// **'Informe detallado'**
  String get docDetailed;

  /// No description provided for @docTranscript.
  ///
  /// In es, this message translates to:
  /// **'Transcripción completa'**
  String get docTranscript;

  /// No description provided for @docAgreements.
  ///
  /// In es, this message translates to:
  /// **'Acuerdos y compromisos'**
  String get docAgreements;

  /// No description provided for @docActionPlan.
  ///
  /// In es, this message translates to:
  /// **'Plan de acción'**
  String get docActionPlan;

  /// No description provided for @docFollowUp.
  ///
  /// In es, this message translates to:
  /// **'Informe de seguimiento'**
  String get docFollowUp;

  /// No description provided for @docAcademic.
  ///
  /// In es, this message translates to:
  /// **'Apuntes académicos'**
  String get docAcademic;

  /// No description provided for @docRequirements.
  ///
  /// In es, this message translates to:
  /// **'Documento de requisitos'**
  String get docRequirements;

  /// No description provided for @docCustom.
  ///
  /// In es, this message translates to:
  /// **'Documento personalizado'**
  String get docCustom;

  /// No description provided for @noAnalysisForDoc.
  ///
  /// In es, this message translates to:
  /// **'Esta reunión aún no tiene análisis: el documento solo incluirá datos básicos y transcripción.'**
  String get noAnalysisForDoc;

  /// No description provided for @notes.
  ///
  /// In es, this message translates to:
  /// **'Notas'**
  String get notes;

  /// No description provided for @untitledNote.
  ///
  /// In es, this message translates to:
  /// **'Nota sin título'**
  String get untitledNote;

  /// No description provided for @noteTitle.
  ///
  /// In es, this message translates to:
  /// **'Título'**
  String get noteTitle;

  /// No description provided for @noteBodyHint.
  ///
  /// In es, this message translates to:
  /// **'Escribe aquí… (Markdown: # título, - lista, - [ ] casilla)'**
  String get noteBodyHint;

  /// No description provided for @pin.
  ///
  /// In es, this message translates to:
  /// **'Fijar'**
  String get pin;

  /// No description provided for @unpin.
  ///
  /// In es, this message translates to:
  /// **'Desfijar'**
  String get unpin;

  /// No description provided for @favorite.
  ///
  /// In es, this message translates to:
  /// **'Favorita'**
  String get favorite;

  /// No description provided for @archive.
  ///
  /// In es, this message translates to:
  /// **'Archivar'**
  String get archive;

  /// No description provided for @unarchive.
  ///
  /// In es, this message translates to:
  /// **'Desarchivar'**
  String get unarchive;

  /// No description provided for @archived.
  ///
  /// In es, this message translates to:
  /// **'Archivadas'**
  String get archived;

  /// No description provided for @delete.
  ///
  /// In es, this message translates to:
  /// **'Eliminar'**
  String get delete;

  /// No description provided for @deleteForever.
  ///
  /// In es, this message translates to:
  /// **'Eliminar definitivamente'**
  String get deleteForever;

  /// No description provided for @restore.
  ///
  /// In es, this message translates to:
  /// **'Restaurar'**
  String get restore;

  /// No description provided for @trash.
  ///
  /// In es, this message translates to:
  /// **'Papelera'**
  String get trash;

  /// No description provided for @movedToTrash.
  ///
  /// In es, this message translates to:
  /// **'Movido a la papelera'**
  String get movedToTrash;

  /// No description provided for @undo.
  ///
  /// In es, this message translates to:
  /// **'Deshacer'**
  String get undo;

  /// No description provided for @saved.
  ///
  /// In es, this message translates to:
  /// **'Guardado'**
  String get saved;

  /// No description provided for @edit.
  ///
  /// In es, this message translates to:
  /// **'Editar'**
  String get edit;

  /// No description provided for @preview2.
  ///
  /// In es, this message translates to:
  /// **'Vista'**
  String get preview2;

  /// No description provided for @aiImprove.
  ///
  /// In es, this message translates to:
  /// **'Mejorar redacción'**
  String get aiImprove;

  /// No description provided for @aiFixSpelling.
  ///
  /// In es, this message translates to:
  /// **'Corregir ortografía'**
  String get aiFixSpelling;

  /// No description provided for @aiSummarize.
  ///
  /// In es, this message translates to:
  /// **'Resumir'**
  String get aiSummarize;

  /// No description provided for @aiExpand.
  ///
  /// In es, this message translates to:
  /// **'Ampliar'**
  String get aiExpand;

  /// No description provided for @aiTranslate.
  ///
  /// In es, this message translates to:
  /// **'Traducir'**
  String get aiTranslate;

  /// No description provided for @aiOrganize.
  ///
  /// In es, this message translates to:
  /// **'Organizar ideas'**
  String get aiOrganize;

  /// No description provided for @aiToTasks.
  ///
  /// In es, this message translates to:
  /// **'Convertir en tareas'**
  String get aiToTasks;

  /// No description provided for @aiNeedsModel.
  ///
  /// In es, this message translates to:
  /// **'Esta función necesita un modelo de IA configurado en Ajustes.'**
  String get aiNeedsModel;

  /// No description provided for @aiResult.
  ///
  /// In es, this message translates to:
  /// **'Resultado de la IA'**
  String get aiResult;

  /// No description provided for @replace.
  ///
  /// In es, this message translates to:
  /// **'Reemplazar'**
  String get replace;

  /// No description provided for @insert.
  ///
  /// In es, this message translates to:
  /// **'Insertar'**
  String get insert;

  /// No description provided for @dictation.
  ///
  /// In es, this message translates to:
  /// **'Dictado'**
  String get dictation;

  /// No description provided for @dictationHint.
  ///
  /// In es, this message translates to:
  /// **'Habla y pulsa detener para transcribir.'**
  String get dictationHint;

  /// No description provided for @stop.
  ///
  /// In es, this message translates to:
  /// **'Detener'**
  String get stop;

  /// No description provided for @transcribingShort.
  ///
  /// In es, this message translates to:
  /// **'Transcribiendo…'**
  String get transcribingShort;

  /// No description provided for @linkedMeeting.
  ///
  /// In es, this message translates to:
  /// **'Vinculada a: {title}'**
  String linkedMeeting(Object title);

  /// No description provided for @tasks.
  ///
  /// In es, this message translates to:
  /// **'Tareas'**
  String get tasks;

  /// No description provided for @newTask.
  ///
  /// In es, this message translates to:
  /// **'Nueva tarea'**
  String get newTask;

  /// No description provided for @taskTitle.
  ///
  /// In es, this message translates to:
  /// **'Título'**
  String get taskTitle;

  /// No description provided for @description.
  ///
  /// In es, this message translates to:
  /// **'Descripción'**
  String get description;

  /// No description provided for @assignee.
  ///
  /// In es, this message translates to:
  /// **'Responsable'**
  String get assignee;

  /// No description provided for @dueDate.
  ///
  /// In es, this message translates to:
  /// **'Fecha límite'**
  String get dueDate;

  /// No description provided for @priority.
  ///
  /// In es, this message translates to:
  /// **'Prioridad'**
  String get priority;

  /// No description provided for @status.
  ///
  /// In es, this message translates to:
  /// **'Estado'**
  String get status;

  /// No description provided for @reminder.
  ///
  /// In es, this message translates to:
  /// **'Recordatorio'**
  String get reminder;

  /// No description provided for @priorityLow.
  ///
  /// In es, this message translates to:
  /// **'Baja'**
  String get priorityLow;

  /// No description provided for @priorityMedium.
  ///
  /// In es, this message translates to:
  /// **'Media'**
  String get priorityMedium;

  /// No description provided for @priorityHigh.
  ///
  /// In es, this message translates to:
  /// **'Alta'**
  String get priorityHigh;

  /// No description provided for @priorityUrgent.
  ///
  /// In es, this message translates to:
  /// **'Urgente'**
  String get priorityUrgent;

  /// No description provided for @statusPending.
  ///
  /// In es, this message translates to:
  /// **'Pendiente'**
  String get statusPending;

  /// No description provided for @statusInProgress.
  ///
  /// In es, this message translates to:
  /// **'En progreso'**
  String get statusInProgress;

  /// No description provided for @statusDone.
  ///
  /// In es, this message translates to:
  /// **'Completada'**
  String get statusDone;

  /// No description provided for @statusCancelled.
  ///
  /// In es, this message translates to:
  /// **'Cancelada'**
  String get statusCancelled;

  /// No description provided for @viewList.
  ///
  /// In es, this message translates to:
  /// **'Lista'**
  String get viewList;

  /// No description provided for @viewKanban.
  ///
  /// In es, this message translates to:
  /// **'Tablero'**
  String get viewKanban;

  /// No description provided for @viewCalendar.
  ///
  /// In es, this message translates to:
  /// **'Calendario'**
  String get viewCalendar;

  /// No description provided for @suggestedTasks.
  ///
  /// In es, this message translates to:
  /// **'Tareas sugeridas por IA ({count})'**
  String suggestedTasks(int count);

  /// No description provided for @suggestedTasksHint.
  ///
  /// In es, this message translates to:
  /// **'Revisa y aprueba antes de añadirlas a tu lista.'**
  String get suggestedTasksHint;

  /// No description provided for @approve.
  ///
  /// In es, this message translates to:
  /// **'Aprobar'**
  String get approve;

  /// No description provided for @approveAll.
  ///
  /// In es, this message translates to:
  /// **'Aprobar todas'**
  String get approveAll;

  /// No description provided for @reject.
  ///
  /// In es, this message translates to:
  /// **'Rechazar'**
  String get reject;

  /// No description provided for @fromMeeting.
  ///
  /// In es, this message translates to:
  /// **'De: {title}'**
  String fromMeeting(Object title);

  /// No description provided for @noDate.
  ///
  /// In es, this message translates to:
  /// **'Sin fecha'**
  String get noDate;

  /// No description provided for @overdue.
  ///
  /// In es, this message translates to:
  /// **'Vencida'**
  String get overdue;

  /// No description provided for @library.
  ///
  /// In es, this message translates to:
  /// **'Biblioteca'**
  String get library;

  /// No description provided for @meetings.
  ///
  /// In es, this message translates to:
  /// **'Reuniones'**
  String get meetings;

  /// No description provided for @documents.
  ///
  /// In es, this message translates to:
  /// **'Documentos'**
  String get documents;

  /// No description provided for @sortBy.
  ///
  /// In es, this message translates to:
  /// **'Ordenar'**
  String get sortBy;

  /// No description provided for @sortDate.
  ///
  /// In es, this message translates to:
  /// **'Fecha'**
  String get sortDate;

  /// No description provided for @sortName.
  ///
  /// In es, this message translates to:
  /// **'Nombre'**
  String get sortName;

  /// No description provided for @sortSize.
  ///
  /// In es, this message translates to:
  /// **'Tamaño'**
  String get sortSize;

  /// No description provided for @favorites.
  ///
  /// In es, this message translates to:
  /// **'Favoritos'**
  String get favorites;

  /// No description provided for @all.
  ///
  /// In es, this message translates to:
  /// **'Todo'**
  String get all;

  /// No description provided for @filterProject.
  ///
  /// In es, this message translates to:
  /// **'Filtrar por proyecto'**
  String get filterProject;

  /// No description provided for @newProject.
  ///
  /// In es, this message translates to:
  /// **'Nuevo proyecto'**
  String get newProject;

  /// No description provided for @projectName.
  ///
  /// In es, this message translates to:
  /// **'Nombre del proyecto'**
  String get projectName;

  /// No description provided for @newFolder.
  ///
  /// In es, this message translates to:
  /// **'Nueva carpeta'**
  String get newFolder;

  /// No description provided for @folderName.
  ///
  /// In es, this message translates to:
  /// **'Nombre de la carpeta'**
  String get folderName;

  /// No description provided for @moveTo.
  ///
  /// In es, this message translates to:
  /// **'Mover a…'**
  String get moveTo;

  /// No description provided for @rename.
  ///
  /// In es, this message translates to:
  /// **'Cambiar nombre'**
  String get rename;

  /// No description provided for @tags.
  ///
  /// In es, this message translates to:
  /// **'Etiquetas'**
  String get tags;

  /// No description provided for @open.
  ///
  /// In es, this message translates to:
  /// **'Abrir'**
  String get open;

  /// No description provided for @settings.
  ///
  /// In es, this message translates to:
  /// **'Ajustes'**
  String get settings;

  /// No description provided for @general.
  ///
  /// In es, this message translates to:
  /// **'General'**
  String get general;

  /// No description provided for @yourName.
  ///
  /// In es, this message translates to:
  /// **'Tu nombre'**
  String get yourName;

  /// No description provided for @language.
  ///
  /// In es, this message translates to:
  /// **'Idioma'**
  String get language;

  /// No description provided for @systemLanguage.
  ///
  /// In es, this message translates to:
  /// **'Idioma del sistema'**
  String get systemLanguage;

  /// No description provided for @theme.
  ///
  /// In es, this message translates to:
  /// **'Tema'**
  String get theme;

  /// No description provided for @themeSystem.
  ///
  /// In es, this message translates to:
  /// **'Sistema'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In es, this message translates to:
  /// **'Claro'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In es, this message translates to:
  /// **'Oscuro'**
  String get themeDark;

  /// No description provided for @recordingSettings.
  ///
  /// In es, this message translates to:
  /// **'Grabación'**
  String get recordingSettings;

  /// No description provided for @quality.
  ///
  /// In es, this message translates to:
  /// **'Calidad'**
  String get quality;

  /// No description provided for @quality16.
  ///
  /// In es, this message translates to:
  /// **'Voz 16 kHz (recomendada, ~115 MB/h)'**
  String get quality16;

  /// No description provided for @quality32.
  ///
  /// In es, this message translates to:
  /// **'Alta 32 kHz (~230 MB/h)'**
  String get quality32;

  /// No description provided for @quality48.
  ///
  /// In es, this message translates to:
  /// **'Máxima 48 kHz (~345 MB/h)'**
  String get quality48;

  /// No description provided for @microphone.
  ///
  /// In es, this message translates to:
  /// **'Micrófono'**
  String get microphone;

  /// No description provided for @defaultMic.
  ///
  /// In es, this message translates to:
  /// **'Predeterminado del sistema'**
  String get defaultMic;

  /// No description provided for @transcription.
  ///
  /// In es, this message translates to:
  /// **'Transcripción'**
  String get transcription;

  /// No description provided for @transcriptionModel.
  ///
  /// In es, this message translates to:
  /// **'Modelo de transcripción'**
  String get transcriptionModel;

  /// No description provided for @transcriptionLanguage.
  ///
  /// In es, this message translates to:
  /// **'Idioma de la transcripción'**
  String get transcriptionLanguage;

  /// No description provided for @autoDetect.
  ///
  /// In es, this message translates to:
  /// **'Detección automática'**
  String get autoDetect;

  /// No description provided for @autoTranscribe.
  ///
  /// In es, this message translates to:
  /// **'Transcribir automáticamente al terminar'**
  String get autoTranscribe;

  /// No description provided for @models.
  ///
  /// In es, this message translates to:
  /// **'Modelos'**
  String get models;

  /// No description provided for @manageModels.
  ///
  /// In es, this message translates to:
  /// **'Administrar modelos'**
  String get manageModels;

  /// No description provided for @download.
  ///
  /// In es, this message translates to:
  /// **'Descargar'**
  String get download;

  /// No description provided for @installed.
  ///
  /// In es, this message translates to:
  /// **'Instalado'**
  String get installed;

  /// No description provided for @recommended.
  ///
  /// In es, this message translates to:
  /// **'Recomendado'**
  String get recommended;

  /// No description provided for @use.
  ///
  /// In es, this message translates to:
  /// **'Usar'**
  String get use;

  /// No description provided for @inUse.
  ///
  /// In es, this message translates to:
  /// **'En uso'**
  String get inUse;

  /// No description provided for @modelSize.
  ///
  /// In es, this message translates to:
  /// **'Descarga: {size}'**
  String modelSize(Object size);

  /// No description provided for @modelRam.
  ///
  /// In es, this message translates to:
  /// **'RAM mínima: {ram}'**
  String modelRam(Object ram);

  /// No description provided for @modelSpeed.
  ///
  /// In es, this message translates to:
  /// **'Velocidad'**
  String get modelSpeed;

  /// No description provided for @modelQuality.
  ///
  /// In es, this message translates to:
  /// **'Calidad'**
  String get modelQuality;

  /// No description provided for @desktopOnly.
  ///
  /// In es, this message translates to:
  /// **'Solo escritorio'**
  String get desktopOnly;

  /// No description provided for @deviceRam.
  ///
  /// In es, this message translates to:
  /// **'Memoria del dispositivo: {ram}'**
  String deviceRam(Object ram);

  /// No description provided for @downloadNeedsInternet.
  ///
  /// In es, this message translates to:
  /// **'La descarga requiere internet. Después, la transcripción funciona sin conexión.'**
  String get downloadNeedsInternet;

  /// No description provided for @aiSettings.
  ///
  /// In es, this message translates to:
  /// **'Inteligencia artificial'**
  String get aiSettings;

  /// No description provided for @aiProvider.
  ///
  /// In es, this message translates to:
  /// **'Proveedor de IA'**
  String get aiProvider;

  /// No description provided for @aiModel.
  ///
  /// In es, this message translates to:
  /// **'Modelo'**
  String get aiModel;

  /// No description provided for @aiBaseUrl.
  ///
  /// In es, this message translates to:
  /// **'URL del servidor'**
  String get aiBaseUrl;

  /// No description provided for @apiKey.
  ///
  /// In es, this message translates to:
  /// **'Clave de API'**
  String get apiKey;

  /// No description provided for @apiKeySaved.
  ///
  /// In es, this message translates to:
  /// **'Clave guardada de forma segura'**
  String get apiKeySaved;

  /// No description provided for @testConnection.
  ///
  /// In es, this message translates to:
  /// **'Probar conexión'**
  String get testConnection;

  /// No description provided for @connectionOk.
  ///
  /// In es, this message translates to:
  /// **'Conexión correcta'**
  String get connectionOk;

  /// No description provided for @providerLocal.
  ///
  /// In es, this message translates to:
  /// **'Local: los datos no salen de tu equipo o red'**
  String get providerLocal;

  /// No description provided for @providerCloud.
  ///
  /// In es, this message translates to:
  /// **'Externo: requiere internet, envía datos y puede tener costo'**
  String get providerCloud;

  /// No description provided for @anthropicNote.
  ///
  /// In es, this message translates to:
  /// **'La API de Anthropic usa una clave de la consola de Claude; es un servicio distinto de una suscripción a Claude o Claude Code.'**
  String get anthropicNote;

  /// No description provided for @documentSettings.
  ///
  /// In es, this message translates to:
  /// **'Documentos'**
  String get documentSettings;

  /// No description provided for @defaultFormat.
  ///
  /// In es, this message translates to:
  /// **'Formato predeterminado'**
  String get defaultFormat;

  /// No description provided for @storageSettings.
  ///
  /// In es, this message translates to:
  /// **'Almacenamiento y copias'**
  String get storageSettings;

  /// No description provided for @audio.
  ///
  /// In es, this message translates to:
  /// **'Audio'**
  String get audio;

  /// No description provided for @createBackup.
  ///
  /// In es, this message translates to:
  /// **'Crear copia de seguridad'**
  String get createBackup;

  /// No description provided for @restoreBackup.
  ///
  /// In es, this message translates to:
  /// **'Restaurar copia'**
  String get restoreBackup;

  /// No description provided for @backupCreated.
  ///
  /// In es, this message translates to:
  /// **'Copia creada: {path}'**
  String backupCreated(Object path);

  /// No description provided for @restoreConfirm.
  ///
  /// In es, this message translates to:
  /// **'Restaurar reemplazará los datos actuales. Se creará antes una copia automática. ¿Continuar?'**
  String get restoreConfirm;

  /// No description provided for @restoreDone.
  ///
  /// In es, this message translates to:
  /// **'Copia restaurada. Reinicia la aplicación.'**
  String get restoreDone;

  /// No description provided for @emptyTrash.
  ///
  /// In es, this message translates to:
  /// **'Vaciar papelera'**
  String get emptyTrash;

  /// No description provided for @privacy.
  ///
  /// In es, this message translates to:
  /// **'Privacidad y seguridad'**
  String get privacy;

  /// No description provided for @privacyBody.
  ///
  /// In es, this message translates to:
  /// **'Notelia guarda tus grabaciones, transcripciones y documentos solo en este dispositivo. No hay publicidad ni rastreo. Nada se envía a servicios externos sin tu autorización.'**
  String get privacyBody;

  /// No description provided for @exportAllData.
  ///
  /// In es, this message translates to:
  /// **'Exportar todos mis datos'**
  String get exportAllData;

  /// No description provided for @deleteAllData.
  ///
  /// In es, this message translates to:
  /// **'Eliminar todos mis datos'**
  String get deleteAllData;

  /// No description provided for @deleteAllConfirm.
  ///
  /// In es, this message translates to:
  /// **'Se eliminarán permanentemente todas las grabaciones, notas, tareas y documentos. Esta acción no se puede deshacer. Escribe ELIMINAR para confirmar.'**
  String get deleteAllConfirm;

  /// No description provided for @deleteWord.
  ///
  /// In es, this message translates to:
  /// **'ELIMINAR'**
  String get deleteWord;

  /// No description provided for @about.
  ///
  /// In es, this message translates to:
  /// **'Acerca de'**
  String get about;

  /// No description provided for @version.
  ///
  /// In es, this message translates to:
  /// **'Versión {v}'**
  String version(Object v);

  /// No description provided for @licenses.
  ///
  /// In es, this message translates to:
  /// **'Licencias'**
  String get licenses;

  /// No description provided for @assistantTitle.
  ///
  /// In es, this message translates to:
  /// **'Asistente de reuniones'**
  String get assistantTitle;

  /// No description provided for @assistantHint.
  ///
  /// In es, this message translates to:
  /// **'Pregunta sobre tus reuniones y notas…'**
  String get assistantHint;

  /// No description provided for @assistantScope.
  ///
  /// In es, this message translates to:
  /// **'Ámbito'**
  String get assistantScope;

  /// No description provided for @scopeAll.
  ///
  /// In es, this message translates to:
  /// **'Toda la biblioteca'**
  String get scopeAll;

  /// No description provided for @scopeMeeting.
  ///
  /// In es, this message translates to:
  /// **'Esta reunión'**
  String get scopeMeeting;

  /// No description provided for @scopeProject.
  ///
  /// In es, this message translates to:
  /// **'Proyecto'**
  String get scopeProject;

  /// No description provided for @sources.
  ///
  /// In es, this message translates to:
  /// **'Fuentes'**
  String get sources;

  /// No description provided for @assistantNoModel.
  ///
  /// In es, this message translates to:
  /// **'Sin modelo de IA configurado: se muestran los fragmentos más relevantes encontrados.'**
  String get assistantNoModel;

  /// No description provided for @noResults.
  ///
  /// In es, this message translates to:
  /// **'Sin resultados'**
  String get noResults;

  /// No description provided for @stats.
  ///
  /// In es, this message translates to:
  /// **'Estadísticas'**
  String get stats;

  /// No description provided for @hoursRecorded.
  ///
  /// In es, this message translates to:
  /// **'Horas grabadas'**
  String get hoursRecorded;

  /// No description provided for @meetingsCount.
  ///
  /// In es, this message translates to:
  /// **'Reuniones'**
  String get meetingsCount;

  /// No description provided for @notesCount.
  ///
  /// In es, this message translates to:
  /// **'Notas'**
  String get notesCount;

  /// No description provided for @docsCount.
  ///
  /// In es, this message translates to:
  /// **'Documentos'**
  String get docsCount;

  /// No description provided for @tasksPending.
  ///
  /// In es, this message translates to:
  /// **'Tareas pendientes'**
  String get tasksPending;

  /// No description provided for @tasksDone.
  ///
  /// In es, this message translates to:
  /// **'Tareas completadas'**
  String get tasksDone;

  /// No description provided for @weeklyActivity.
  ///
  /// In es, this message translates to:
  /// **'Actividad semanal (minutos grabados)'**
  String get weeklyActivity;

  /// No description provided for @byProject.
  ///
  /// In es, this message translates to:
  /// **'Tiempo por proyecto'**
  String get byProject;

  /// No description provided for @aiUsage.
  ///
  /// In es, this message translates to:
  /// **'Análisis por proveedor'**
  String get aiUsage;

  /// No description provided for @save.
  ///
  /// In es, this message translates to:
  /// **'Guardar'**
  String get save;

  /// No description provided for @close.
  ///
  /// In es, this message translates to:
  /// **'Cerrar'**
  String get close;

  /// No description provided for @ok.
  ///
  /// In es, this message translates to:
  /// **'Aceptar'**
  String get ok;

  /// No description provided for @error.
  ///
  /// In es, this message translates to:
  /// **'Error: {message}'**
  String error(Object message);

  /// No description provided for @importing.
  ///
  /// In es, this message translates to:
  /// **'Importando…'**
  String get importing;

  /// No description provided for @importDone.
  ///
  /// In es, this message translates to:
  /// **'Archivo importado'**
  String get importDone;

  /// No description provided for @importUnsupported.
  ///
  /// In es, this message translates to:
  /// **'Formato no compatible: {ext}'**
  String importUnsupported(Object ext);

  /// No description provided for @importTooLarge.
  ///
  /// In es, this message translates to:
  /// **'El archivo es demasiado grande (máx. 4 GB).'**
  String get importTooLarge;

  /// No description provided for @importCorrupt.
  ///
  /// In es, this message translates to:
  /// **'No se pudo leer el archivo (dañado o formato no válido).'**
  String get importCorrupt;

  /// No description provided for @importNoDecoder.
  ///
  /// In es, this message translates to:
  /// **'Para importar este formato en escritorio instala ffmpeg (o convierte el archivo a WAV).'**
  String get importNoDecoder;

  /// No description provided for @importEmpty.
  ///
  /// In es, this message translates to:
  /// **'El archivo está vacío.'**
  String get importEmpty;

  /// No description provided for @importAudio.
  ///
  /// In es, this message translates to:
  /// **'Audio o vídeo'**
  String get importAudio;

  /// No description provided for @importDocument.
  ///
  /// In es, this message translates to:
  /// **'Documento (TXT, MD, PDF, DOCX)'**
  String get importDocument;

  /// No description provided for @playbackSpeed.
  ///
  /// In es, this message translates to:
  /// **'Velocidad'**
  String get playbackSpeed;

  /// No description provided for @markers.
  ///
  /// In es, this message translates to:
  /// **'Marcadores'**
  String get markers;

  /// No description provided for @duration.
  ///
  /// In es, this message translates to:
  /// **'Duración'**
  String get duration;

  /// No description provided for @untitledMeeting.
  ///
  /// In es, this message translates to:
  /// **'Reunión sin título'**
  String get untitledMeeting;

  /// No description provided for @meetingInfo.
  ///
  /// In es, this message translates to:
  /// **'Información'**
  String get meetingInfo;

  /// No description provided for @moveToTrashQ.
  ///
  /// In es, this message translates to:
  /// **'¿Mover a la papelera?'**
  String get moveToTrashQ;

  /// No description provided for @liveAssistant.
  ///
  /// In es, this message translates to:
  /// **'Asistente durante la reunión'**
  String get liveAssistant;

  /// No description provided for @liveAssistantHint.
  ///
  /// In es, this message translates to:
  /// **'Detecta decisiones, tareas y fechas mientras grabas (consume más batería).'**
  String get liveAssistantHint;

  /// No description provided for @liveDetected.
  ///
  /// In es, this message translates to:
  /// **'Detectado en vivo'**
  String get liveDetected;

  /// No description provided for @done.
  ///
  /// In es, this message translates to:
  /// **'Listo'**
  String get done;

  /// No description provided for @backups.
  ///
  /// In es, this message translates to:
  /// **'Copias de seguridad'**
  String get backups;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
