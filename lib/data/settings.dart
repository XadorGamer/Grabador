import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'database.dart';
import 'repositories.dart';

/// Configuración no sensible, persistida en SQLite (tabla app_settings).
class Settings {
  const Settings({
    this.localeCode,
    this.themeMode = ThemeMode.system,
    this.userName = '',
    this.sampleRate = 16000,
    this.inputDeviceId,
    this.asrModelId = 'whisper-base',
    this.asrLanguage = 'auto',
    this.aiProvider = 'extractive',
    this.aiModel = '',
    this.aiBaseUrl = '',
    this.orgName = '',
    this.logoPath,
    this.defaultFormat = 'pdf',
    this.pageSize = 'a4',
    this.docColor = 0xFF7C3AED,
    this.liveAssistant = false,
    this.consentNoticeSeen = false,
    this.autoTranscribe = true,
    this.defaultMode = 'business',
  });

  final String? localeCode;
  final ThemeMode themeMode;
  final String userName;
  final int sampleRate;
  final String? inputDeviceId;
  final String asrModelId;
  final String asrLanguage;
  final String aiProvider;
  final String aiModel;
  final String aiBaseUrl;
  final String orgName;
  final String? logoPath;
  final String defaultFormat;
  final String pageSize;
  final int docColor;
  final bool liveAssistant;
  final bool consentNoticeSeen;
  final bool autoTranscribe;
  final String defaultMode;

  Map<String, dynamic> toJson() => {
        'localeCode': localeCode,
        'themeMode': themeMode.name,
        'userName': userName,
        'sampleRate': sampleRate,
        'inputDeviceId': inputDeviceId,
        'asrModelId': asrModelId,
        'asrLanguage': asrLanguage,
        'aiProvider': aiProvider,
        'aiModel': aiModel,
        'aiBaseUrl': aiBaseUrl,
        'orgName': orgName,
        'logoPath': logoPath,
        'defaultFormat': defaultFormat,
        'pageSize': pageSize,
        'docColor': docColor,
        'liveAssistant': liveAssistant,
        'consentNoticeSeen': consentNoticeSeen,
        'autoTranscribe': autoTranscribe,
        'defaultMode': defaultMode,
      };

  factory Settings.fromJson(Map<String, dynamic> j) {
    const d = Settings();
    T v<T>(String k, T def) => j[k] is T ? j[k] as T : def;
    return Settings(
      localeCode: j['localeCode'] as String?,
      themeMode: ThemeMode.values.firstWhere((m) => m.name == j['themeMode'],
          orElse: () => d.themeMode),
      userName: v('userName', d.userName),
      sampleRate: v('sampleRate', d.sampleRate),
      inputDeviceId: j['inputDeviceId'] as String?,
      asrModelId: v('asrModelId', d.asrModelId),
      asrLanguage: v('asrLanguage', d.asrLanguage),
      aiProvider: v('aiProvider', d.aiProvider),
      aiModel: v('aiModel', d.aiModel),
      aiBaseUrl: v('aiBaseUrl', d.aiBaseUrl),
      orgName: v('orgName', d.orgName),
      logoPath: j['logoPath'] as String?,
      defaultFormat: v('defaultFormat', d.defaultFormat),
      pageSize: v('pageSize', d.pageSize),
      docColor: v('docColor', d.docColor),
      liveAssistant: v('liveAssistant', d.liveAssistant),
      consentNoticeSeen: v('consentNoticeSeen', d.consentNoticeSeen),
      autoTranscribe: v('autoTranscribe', d.autoTranscribe),
      defaultMode: v('defaultMode', d.defaultMode),
    );
  }

  Settings copyWithJson(Map<String, dynamic> patch) =>
      Settings.fromJson({...toJson(), ...patch});
}

const _settingsKey = 'settings.v1';

final settingsProvider =
    NotifierProvider<SettingsNotifier, Settings>(SettingsNotifier.new);

class SettingsNotifier extends Notifier<Settings> {
  /// Valor inicial cargado en main() antes de arrancar la UI.
  static Settings initial = const Settings();

  @override
  Settings build() => initial;

  static Future<Settings> load(AppDatabase db) async {
    final row = await (db.select(db.appSettings)
          ..where((s) => s.key.equals(_settingsKey)))
        .getSingleOrNull();
    if (row == null) return const Settings();
    try {
      return Settings.fromJson(jsonDecode(row.value) as Map<String, dynamic>);
    } catch (_) {
      return const Settings();
    }
  }

  Future<void> patch(Map<String, dynamic> values) async {
    state = state.copyWithJson(values);
    final db = ref.read(databaseProvider);
    await db.into(db.appSettings).insertOnConflictUpdate(
        AppSettingsCompanion(
            key: const Value(_settingsKey),
            value: Value(jsonEncode(state.toJson()))));
  }
}

/// Credenciales (claves de API) en el almacén seguro del sistema
/// (Android Keystore / Windows Credential Manager / libsecret).
class SecretStore {
  SecretStore([FlutterSecureStorage? storage])
      : _s = storage ?? const FlutterSecureStorage();
  final FlutterSecureStorage _s;

  Future<String?> apiKey(String provider) => _s.read(key: 'apikey.$provider');
  Future<void> setApiKey(String provider, String? value) => value == null ||
          value.isEmpty
      ? _s.delete(key: 'apikey.$provider')
      : _s.write(key: 'apikey.$provider', value: value);
}

final secretStoreProvider = Provider((ref) => SecretStore());
