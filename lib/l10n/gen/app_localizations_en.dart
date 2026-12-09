// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Notelia AI';

  @override
  String get navHome => 'Home';

  @override
  String get navLibrary => 'Library';

  @override
  String get navNotes => 'Notes';

  @override
  String get navTasks => 'Tasks';

  @override
  String get navSettings => 'Settings';

  @override
  String get navStats => 'Statistics';

  @override
  String get navAssistant => 'Assistant';

  @override
  String get greetingMorning => 'Good morning';

  @override
  String get greetingAfternoon => 'Good afternoon';

  @override
  String get greetingEvening => 'Good evening';

  @override
  String get homeSubtitle => 'What do you want to capture today?';

  @override
  String get newMeeting => 'New meeting';

  @override
  String get startRecording => 'Start recording';

  @override
  String get recordNow => 'Record now';

  @override
  String get newNote => 'New note';

  @override
  String get dictateNote => 'Dictate note';

  @override
  String get importFile => 'Import file';

  @override
  String get aiAssistant => 'AI assistant';

  @override
  String get searchHint => 'Search meetings, notes, transcripts…';

  @override
  String get recentRecordings => 'Recent recordings';

  @override
  String get recentDocuments => 'Recent documents';

  @override
  String get recentNotes => 'Recent notes';

  @override
  String get pendingTasks => 'Pending tasks';

  @override
  String get projects => 'Projects';

  @override
  String get folders => 'Folders';

  @override
  String get seeAll => 'See all';

  @override
  String get storage => 'Storage';

  @override
  String storageUsed(Object size) {
    return '$size used by Notelia';
  }

  @override
  String get emptyRecordings =>
      'No recordings yet. Tap “New meeting” to start.';

  @override
  String get emptyNotes => 'No notes.';

  @override
  String get emptyTasks => 'No pending tasks.';

  @override
  String get emptyDocuments => 'No documents generated yet.';

  @override
  String get meetingDetails => 'Meeting details (optional)';

  @override
  String get meetingName => 'Meeting name';

  @override
  String get project => 'Project';

  @override
  String get noProject => 'No project';

  @override
  String get participants => 'Participants';

  @override
  String get participantsHint => 'Comma-separated names (Name: role)';

  @override
  String get location => 'Location or platform';

  @override
  String get objective => 'Objective';

  @override
  String get meetingType => 'Meeting type';

  @override
  String get dateTime => 'Date and time';

  @override
  String get processingMode => 'Analysis mode';

  @override
  String get customInstructions => 'Custom instructions';

  @override
  String get modeBusiness => 'Business meeting';

  @override
  String get modeProject => 'Project meeting';

  @override
  String get modeAcademic => 'Academic class';

  @override
  String get modeConference => 'Conference';

  @override
  String get modeInterview => 'Interview';

  @override
  String get modeBrainstorm => 'Brainstorming';

  @override
  String get modePersonal => 'Personal notes';

  @override
  String get modeCustom => 'Custom';

  @override
  String get consentTitle => 'Consent notice';

  @override
  String get consentBody =>
      'Before recording, inform all participants and get their consent. Recording without permission may be illegal in your country and against the meeting platform\'s rules.';

  @override
  String get understood => 'Got it';

  @override
  String get recording => 'Recording';

  @override
  String get paused => 'Paused';

  @override
  String get pause => 'Pause';

  @override
  String get resume => 'Resume';

  @override
  String get stopAndSave => 'Stop and save';

  @override
  String get addMarker => 'Mark moment';

  @override
  String markerAdded(Object time) {
    return 'Moment marked at $time';
  }

  @override
  String get quickNoteHint => 'Write notes during the recording…';

  @override
  String get saveNote => 'Save note';

  @override
  String get discard => 'Discard';

  @override
  String get discardRecordingQ =>
      'Discard the recording? The audio will be deleted.';

  @override
  String get micPermissionDenied =>
      'Microphone permission is required to record.';

  @override
  String recordingError(Object error) {
    return 'Could not start recording: $error';
  }

  @override
  String interruptedRecordings(int count) {
    return 'Recovered $count interrupted recordings.';
  }

  @override
  String get continueRecording => 'Continue recording';

  @override
  String get statusRecording => 'Recording';

  @override
  String get statusInterrupted => 'Interrupted';

  @override
  String get statusRecorded => 'Not transcribed';

  @override
  String get statusTranscribing => 'Transcribing';

  @override
  String get statusTranscribed => 'Transcribed';

  @override
  String get statusAnalyzed => 'Analyzed';

  @override
  String get tabTranscript => 'Transcript';

  @override
  String get tabSummary => 'Analysis';

  @override
  String get tabNotes => 'Notes';

  @override
  String get tabTasks => 'Tasks';

  @override
  String get tabDocuments => 'Documents';

  @override
  String get transcribe => 'Transcribe';

  @override
  String get retranscribe => 'Transcribe again';

  @override
  String get resumeTranscription => 'Resume transcription';

  @override
  String get cancel => 'Cancel';

  @override
  String transcribingProgress(int percent) {
    return 'Transcribing… $percent%';
  }

  @override
  String get noModelInstalled =>
      'No transcription model downloaded. Download one in Settings › Models.';

  @override
  String get goToModels => 'Go to models';

  @override
  String get noTranscriptYet => 'This meeting has no transcript yet.';

  @override
  String get searchInTranscript => 'Search transcript';

  @override
  String get editSegment => 'Edit segment';

  @override
  String get speaker => 'Speaker';

  @override
  String speakerN(int n) {
    return 'Speaker $n';
  }

  @override
  String get assignSpeaker => 'Assign speaker';

  @override
  String get renameSpeaker => 'Speaker name';

  @override
  String get noSpeaker => 'No speaker';

  @override
  String get allSpeakers => 'All';

  @override
  String get analyze => 'Analyze with AI';

  @override
  String get reanalyze => 'Analyze again';

  @override
  String get analyzing => 'Analyzing…';

  @override
  String get analysisNeedsTranscript => 'Transcribe the meeting first.';

  @override
  String get cloudConsentTitle => 'Sending to an external service';

  @override
  String cloudConsentBody(Object provider) {
    return 'The transcript will be sent to $provider. It requires internet and may incur costs depending on your plan. Continue?';
  }

  @override
  String get continueAction => 'Continue';

  @override
  String get useLocalInstead => 'Use local analysis';

  @override
  String analysisVersion(Object date, Object generator) {
    return 'Version from $date · $generator';
  }

  @override
  String get notVerified => 'Not verified in the transcript: review';

  @override
  String get extractiveNotice =>
      'Local rule-based analysis: literal sentences from the transcript only. Configure an AI model for written summaries.';

  @override
  String get secTitle => 'Suggested title';

  @override
  String get secObjective => 'Objective';

  @override
  String get secExecutive => 'Executive summary';

  @override
  String get secDetailed => 'Detailed summary';

  @override
  String get secTopics => 'Topics';

  @override
  String get secKeyPoints => 'Key points';

  @override
  String get secDecisions => 'Decisions';

  @override
  String get secAgreements => 'Agreements';

  @override
  String get secProposals => 'Proposals';

  @override
  String get secProblems => 'Problems';

  @override
  String get secSolutions => 'Solutions';

  @override
  String get secCommitments => 'Commitments';

  @override
  String get secTasks => 'Detected tasks';

  @override
  String get secQuestions => 'Open questions';

  @override
  String get secNextSteps => 'Next steps';

  @override
  String get secDates => 'Dates mentioned';

  @override
  String get secConclusions => 'Conclusions';

  @override
  String get notSpecified => 'Not specified';

  @override
  String get generateDocument => 'Generate document';

  @override
  String get documentType => 'Document type';

  @override
  String get sections => 'Sections';

  @override
  String get options => 'Options';

  @override
  String get documentTitle => 'Document title';

  @override
  String get orgName => 'Organization name';

  @override
  String get minutesNumber => 'Minutes number';

  @override
  String get includeTimestamps => 'Include timestamps';

  @override
  String get includeQuotes => 'Include original quotes';

  @override
  String get includeTranscript => 'Include full transcript';

  @override
  String get pageNumbers => 'Page numbers';

  @override
  String get pageSize => 'Page size';

  @override
  String get font => 'Typeface';

  @override
  String get fontSans => 'Sans (Noto Sans)';

  @override
  String get fontSerif => 'Serif (Noto Serif)';

  @override
  String get documentLanguage => 'Document language';

  @override
  String get color => 'Color';

  @override
  String get headerText => 'Header text';

  @override
  String get footerText => 'Footer text';

  @override
  String get logo => 'Logo';

  @override
  String get chooseLogo => 'Choose logo';

  @override
  String get removeLogo => 'Remove logo';

  @override
  String get preview => 'Preview';

  @override
  String get editContent => 'Edit content';

  @override
  String get downloadPdf => 'Download PDF';

  @override
  String get downloadWord => 'Download Word';

  @override
  String get saveToLibrary => 'Save to library';

  @override
  String get share => 'Share';

  @override
  String get print => 'Print';

  @override
  String get copyContent => 'Copy content';

  @override
  String get regenerate => 'Regenerate';

  @override
  String get moreFormats => 'More formats';

  @override
  String savedTo(Object path) {
    return 'Saved: $path';
  }

  @override
  String get copied => 'Copied to clipboard';

  @override
  String get exportSubtitles => 'Export subtitles';

  @override
  String get exportCsv => 'Export CSV';

  @override
  String get saveTemplate => 'Save as template';

  @override
  String get templateName => 'Template name';

  @override
  String get templates => 'Templates';

  @override
  String get templateSaved => 'Template saved';

  @override
  String get docMinutes => 'Formal meeting minutes';

  @override
  String get docExecutive => 'Executive summary';

  @override
  String get docDetailed => 'Detailed report';

  @override
  String get docTranscript => 'Full transcript';

  @override
  String get docAgreements => 'Agreements and commitments';

  @override
  String get docActionPlan => 'Action plan';

  @override
  String get docFollowUp => 'Follow-up report';

  @override
  String get docAcademic => 'Study notes';

  @override
  String get docRequirements => 'Requirements document';

  @override
  String get docCustom => 'Custom document';

  @override
  String get noAnalysisForDoc =>
      'This meeting has no analysis yet: the document will only include basic data and the transcript.';

  @override
  String get notes => 'Notes';

  @override
  String get untitledNote => 'Untitled note';

  @override
  String get noteTitle => 'Title';

  @override
  String get noteBodyHint =>
      'Write here… (Markdown: # heading, - list, - [ ] checkbox)';

  @override
  String get pin => 'Pin';

  @override
  String get unpin => 'Unpin';

  @override
  String get favorite => 'Favorite';

  @override
  String get archive => 'Archive';

  @override
  String get unarchive => 'Unarchive';

  @override
  String get archived => 'Archived';

  @override
  String get delete => 'Delete';

  @override
  String get deleteForever => 'Delete forever';

  @override
  String get restore => 'Restore';

  @override
  String get trash => 'Trash';

  @override
  String get movedToTrash => 'Moved to trash';

  @override
  String get undo => 'Undo';

  @override
  String get saved => 'Saved';

  @override
  String get edit => 'Edit';

  @override
  String get preview2 => 'View';

  @override
  String get aiImprove => 'Improve writing';

  @override
  String get aiFixSpelling => 'Fix spelling';

  @override
  String get aiSummarize => 'Summarize';

  @override
  String get aiExpand => 'Expand';

  @override
  String get aiTranslate => 'Translate';

  @override
  String get aiOrganize => 'Organize ideas';

  @override
  String get aiToTasks => 'Convert to tasks';

  @override
  String get aiNeedsModel =>
      'This feature needs an AI model configured in Settings.';

  @override
  String get aiResult => 'AI result';

  @override
  String get replace => 'Replace';

  @override
  String get insert => 'Insert';

  @override
  String get dictation => 'Dictation';

  @override
  String get dictationHint => 'Speak and press stop to transcribe.';

  @override
  String get stop => 'Stop';

  @override
  String get transcribingShort => 'Transcribing…';

  @override
  String linkedMeeting(Object title) {
    return 'Linked to: $title';
  }

  @override
  String get tasks => 'Tasks';

  @override
  String get newTask => 'New task';

  @override
  String get taskTitle => 'Title';

  @override
  String get description => 'Description';

  @override
  String get assignee => 'Owner';

  @override
  String get dueDate => 'Due date';

  @override
  String get priority => 'Priority';

  @override
  String get status => 'Status';

  @override
  String get reminder => 'Reminder';

  @override
  String get priorityLow => 'Low';

  @override
  String get priorityMedium => 'Medium';

  @override
  String get priorityHigh => 'High';

  @override
  String get priorityUrgent => 'Urgent';

  @override
  String get statusPending => 'Pending';

  @override
  String get statusInProgress => 'In progress';

  @override
  String get statusDone => 'Completed';

  @override
  String get statusCancelled => 'Cancelled';

  @override
  String get viewList => 'List';

  @override
  String get viewKanban => 'Board';

  @override
  String get viewCalendar => 'Calendar';

  @override
  String suggestedTasks(int count) {
    return 'AI-suggested tasks ($count)';
  }

  @override
  String get suggestedTasksHint =>
      'Review and approve before adding them to your list.';

  @override
  String get approve => 'Approve';

  @override
  String get approveAll => 'Approve all';

  @override
  String get reject => 'Reject';

  @override
  String fromMeeting(Object title) {
    return 'From: $title';
  }

  @override
  String get noDate => 'No date';

  @override
  String get overdue => 'Overdue';

  @override
  String get library => 'Library';

  @override
  String get meetings => 'Meetings';

  @override
  String get documents => 'Documents';

  @override
  String get sortBy => 'Sort';

  @override
  String get sortDate => 'Date';

  @override
  String get sortName => 'Name';

  @override
  String get sortSize => 'Size';

  @override
  String get favorites => 'Favorites';

  @override
  String get all => 'All';

  @override
  String get filterProject => 'Filter by project';

  @override
  String get newProject => 'New project';

  @override
  String get projectName => 'Project name';

  @override
  String get newFolder => 'New folder';

  @override
  String get folderName => 'Folder name';

  @override
  String get moveTo => 'Move to…';

  @override
  String get rename => 'Rename';

  @override
  String get tags => 'Tags';

  @override
  String get open => 'Open';

  @override
  String get settings => 'Settings';

  @override
  String get general => 'General';

  @override
  String get yourName => 'Your name';

  @override
  String get language => 'Language';

  @override
  String get systemLanguage => 'System language';

  @override
  String get theme => 'Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get recordingSettings => 'Recording';

  @override
  String get quality => 'Quality';

  @override
  String get quality16 => 'Voice 16 kHz (recommended, ~115 MB/h)';

  @override
  String get quality32 => 'High 32 kHz (~230 MB/h)';

  @override
  String get quality48 => 'Max 48 kHz (~345 MB/h)';

  @override
  String get microphone => 'Microphone';

  @override
  String get defaultMic => 'System default';

  @override
  String get transcription => 'Transcription';

  @override
  String get transcriptionModel => 'Transcription model';

  @override
  String get transcriptionLanguage => 'Transcription language';

  @override
  String get autoDetect => 'Auto-detect';

  @override
  String get autoTranscribe => 'Transcribe automatically when finished';

  @override
  String get models => 'Models';

  @override
  String get manageModels => 'Manage models';

  @override
  String get download => 'Download';

  @override
  String get installed => 'Installed';

  @override
  String get recommended => 'Recommended';

  @override
  String get use => 'Use';

  @override
  String get inUse => 'In use';

  @override
  String modelSize(Object size) {
    return 'Download: $size';
  }

  @override
  String modelRam(Object ram) {
    return 'Min. RAM: $ram';
  }

  @override
  String get modelSpeed => 'Speed';

  @override
  String get modelQuality => 'Quality';

  @override
  String get desktopOnly => 'Desktop only';

  @override
  String deviceRam(Object ram) {
    return 'Device memory: $ram';
  }

  @override
  String get downloadNeedsInternet =>
      'Downloading requires internet. Afterwards, transcription works offline.';

  @override
  String get aiSettings => 'Artificial intelligence';

  @override
  String get aiProvider => 'AI provider';

  @override
  String get aiModel => 'Model';

  @override
  String get aiBaseUrl => 'Server URL';

  @override
  String get apiKey => 'API key';

  @override
  String get apiKeySaved => 'Key stored securely';

  @override
  String get testConnection => 'Test connection';

  @override
  String get connectionOk => 'Connection OK';

  @override
  String get providerLocal => 'Local: data stays on your device or network';

  @override
  String get providerCloud =>
      'External: requires internet, sends data and may have a cost';

  @override
  String get anthropicNote =>
      'The Anthropic API uses a key from the Claude Console; it is a different service from a Claude or Claude Code subscription.';

  @override
  String get documentSettings => 'Documents';

  @override
  String get defaultFormat => 'Default format';

  @override
  String get storageSettings => 'Storage and backups';

  @override
  String get audio => 'Audio';

  @override
  String get createBackup => 'Create backup';

  @override
  String get restoreBackup => 'Restore backup';

  @override
  String backupCreated(Object path) {
    return 'Backup created: $path';
  }

  @override
  String get restoreConfirm =>
      'Restoring will replace current data. An automatic backup will be made first. Continue?';

  @override
  String get restoreDone => 'Backup restored. Restart the app.';

  @override
  String get emptyTrash => 'Empty trash';

  @override
  String get privacy => 'Privacy and security';

  @override
  String get privacyBody =>
      'Notelia stores your recordings, transcripts and documents only on this device. No ads or tracking. Nothing is sent to external services without your permission.';

  @override
  String get exportAllData => 'Export all my data';

  @override
  String get deleteAllData => 'Delete all my data';

  @override
  String get deleteAllConfirm =>
      'All recordings, notes, tasks and documents will be permanently deleted. This cannot be undone. Type DELETE to confirm.';

  @override
  String get deleteWord => 'DELETE';

  @override
  String get about => 'About';

  @override
  String version(Object v) {
    return 'Version $v';
  }

  @override
  String get licenses => 'Licenses';

  @override
  String get assistantTitle => 'Meeting assistant';

  @override
  String get assistantHint => 'Ask about your meetings and notes…';

  @override
  String get assistantScope => 'Scope';

  @override
  String get scopeAll => 'Whole library';

  @override
  String get scopeMeeting => 'This meeting';

  @override
  String get scopeProject => 'Project';

  @override
  String get sources => 'Sources';

  @override
  String get assistantNoModel =>
      'No AI model configured: showing the most relevant passages found.';

  @override
  String get noResults => 'No results';

  @override
  String get stats => 'Statistics';

  @override
  String get hoursRecorded => 'Hours recorded';

  @override
  String get meetingsCount => 'Meetings';

  @override
  String get notesCount => 'Notes';

  @override
  String get docsCount => 'Documents';

  @override
  String get tasksPending => 'Pending tasks';

  @override
  String get tasksDone => 'Completed tasks';

  @override
  String get weeklyActivity => 'Weekly activity (minutes recorded)';

  @override
  String get byProject => 'Time by project';

  @override
  String get aiUsage => 'Analyses by provider';

  @override
  String get save => 'Save';

  @override
  String get close => 'Close';

  @override
  String get ok => 'OK';

  @override
  String error(Object message) {
    return 'Error: $message';
  }

  @override
  String get importing => 'Importing…';

  @override
  String get importDone => 'File imported';

  @override
  String importUnsupported(Object ext) {
    return 'Unsupported format: $ext';
  }

  @override
  String get importTooLarge => 'The file is too large (max. 4 GB).';

  @override
  String get importCorrupt =>
      'Could not read the file (damaged or invalid format).';

  @override
  String get importNoDecoder =>
      'To import this format on desktop install ffmpeg (or convert the file to WAV).';

  @override
  String get importEmpty => 'The file is empty.';

  @override
  String get importAudio => 'Audio or video';

  @override
  String get importDocument => 'Document (TXT, MD, PDF, DOCX)';

  @override
  String get playbackSpeed => 'Speed';

  @override
  String get markers => 'Markers';

  @override
  String get duration => 'Duration';

  @override
  String get untitledMeeting => 'Untitled meeting';

  @override
  String get meetingInfo => 'Information';

  @override
  String get moveToTrashQ => 'Move to trash?';

  @override
  String get liveAssistant => 'Live meeting assistant';

  @override
  String get liveAssistantHint =>
      'Detects decisions, tasks and dates while recording (uses more battery).';

  @override
  String get liveDetected => 'Detected live';

  @override
  String get done => 'Done';

  @override
  String get backups => 'Backups';
}
