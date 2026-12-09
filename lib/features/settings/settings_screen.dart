import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';

import '../../core/format.dart';
import '../../core/paths.dart';
import '../../data/backup.dart';
import '../../data/repositories.dart';
import '../../data/settings.dart';
import '../../widgets/common.dart';
import '../ai/providers.dart';
import '../home/home_screen.dart';
import '../recording/recorder_service.dart';
import '../transcription/model_catalog.dart';

final _packageInfoProvider = FutureProvider((ref) => PackageInfo.fromPlatform());

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final s = ref.watch(settingsProvider);
    final n = ref.read(settingsProvider.notifier);
    final model = asrModelById(s.asrModelId);

    Widget section(String title, IconData icon, List<Widget> children) => Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              ListTile(
                leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
                title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
              ...children,
            ]),
          ),
        );

    return Scaffold(
      appBar: AppBar(title: Text(l.settings)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: [
            section(l.general, Icons.tune, [
              ListTile(
                title: Text(l.yourName),
                subtitle: Text(s.userName.isEmpty ? l.notSpecified : s.userName),
                onTap: () async {
                  final v = await promptText(context, l.yourName, initial: s.userName);
                  if (v != null) n.patch({'userName': v.trim()});
                },
              ),
              _Choice<String?>(
                title: l.language,
                value: s.localeCode,
                options: {null: l.systemLanguage, 'es': 'Español', 'en': 'English'},
                onChanged: (v) => n.patch({'localeCode': v}),
              ),
              _Choice<ThemeMode>(
                title: l.theme,
                value: s.themeMode,
                options: {
                  ThemeMode.system: l.themeSystem,
                  ThemeMode.light: l.themeLight,
                  ThemeMode.dark: l.themeDark,
                },
                onChanged: (v) => n.patch({'themeMode': v.name}),
              ),
            ]),
            section(l.recordingSettings, Icons.mic_none, [
              _Choice<int>(
                title: l.quality,
                value: s.sampleRate,
                options: {16000: l.quality16, 32000: l.quality32, 48000: l.quality48},
                onChanged: (v) => n.patch({'sampleRate': v}),
              ),
              const _MicChoice(),
              _Choice<String>(
                title: l.processingMode,
                value: meetingModes.contains(s.defaultMode) ? s.defaultMode : 'business',
                options: {for (final m in meetingModes) m: modeLabel(context, m)},
                onChanged: (v) => n.patch({'defaultMode': v}),
              ),
            ]),
            section(l.transcription, Icons.subtitles_outlined, [
              ListTile(
                title: Text(l.transcriptionModel),
                subtitle: Text(model?.name ?? s.asrModelId),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/models'),
              ),
              _Choice<String>(
                title: l.transcriptionLanguage,
                value: s.asrLanguage,
                options: {'auto': l.autoDetect, 'es': 'Español', 'en': 'English'},
                onChanged: (v) => n.patch({'asrLanguage': v}),
              ),
              SwitchListTile(
                title: Text(l.autoTranscribe),
                value: s.autoTranscribe,
                onChanged: (v) => n.patch({'autoTranscribe': v}),
              ),
            ]),
            section(l.aiSettings, Icons.auto_awesome_outlined, const [_AiSettings()]),
            section(l.documentSettings, Icons.description_outlined, [
              _Choice<String>(
                title: l.defaultFormat,
                value: s.defaultFormat,
                options: const {'pdf': 'PDF', 'docx': 'Word (DOCX)', 'md': 'Markdown'},
                onChanged: (v) => n.patch({'defaultFormat': v}),
              ),
              _Choice<String>(
                title: l.pageSize,
                value: s.pageSize,
                options: const {'a4': 'A4', 'letter': 'Carta / Letter'},
                onChanged: (v) => n.patch({'pageSize': v}),
              ),
              ListTile(
                title: Text(l.orgName),
                subtitle: Text(s.orgName.isEmpty ? l.notSpecified : s.orgName),
                onTap: () async {
                  final v = await promptText(context, l.orgName, initial: s.orgName);
                  if (v != null) n.patch({'orgName': v.trim()});
                },
              ),
            ]),
            section(l.storageSettings, Icons.storage_outlined, const [_StorageSettings()]),
            section(l.privacy, Icons.lock_outline, [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(l.privacyBody),
              ),
              SwitchListTile(
                title: Text(l.liveAssistant),
                subtitle: Text(l.liveAssistantHint),
                value: s.liveAssistant,
                onChanged: (v) => n.patch({'liveAssistant': v}),
              ),
              ListTile(
                leading: Icon(Icons.delete_forever_outlined, color: Colors.red.shade700),
                title: Text(l.deleteAllData, style: TextStyle(color: Colors.red.shade700)),
                onTap: () => _deleteAll(context, ref),
              ),
            ]),
            section(l.about, Icons.info_outline, [
              ListTile(
                title: const Text('Notelia AI'),
                subtitle: Text(l.version(ref.watch(_packageInfoProvider).value?.version ?? '')),
              ),
              ListTile(
                title: Text(l.licenses),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: 'Notelia AI',
                  applicationVersion: ref.read(_packageInfoProvider).value?.version,
                  applicationLegalese:
                      'Whisper (MIT) · sherpa-onnx (Apache-2.0) · Silero VAD (MIT) · Noto fonts (OFL)',
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
  }

  Future<void> _deleteAll(BuildContext context, WidgetRef ref) async {
    final l = context.l10n;
    final typed = await promptText(context, l.deleteAllConfirm);
    if (typed == null || typed.trim().toUpperCase() != l.deleteWord.toUpperCase()) return;
    await deleteAllUserData(ref.read(databaseProvider));
    ref.invalidate(storageUsageProvider);
    if (context.mounted) context.toast(l.done);
  }
}

class _Choice<T> extends StatelessWidget {
  const _Choice(
      {super.key,
      required this.title,
      required this.value,
      required this.options,
      required this.onChanged});
  final String title;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => ListTile(
        title: Text(title),
        trailing: DropdownButton<T>(
          value: options.containsKey(value) ? value : options.keys.first,
          underline: const SizedBox(),
          items: [
            for (final e in options.entries)
              DropdownMenuItem(value: e.key, child: Text(e.value)),
          ],
          onChanged: (v) {
            if (v != null || null is T) onChanged(v as T);
          },
        ),
      );
}

class _MicChoice extends ConsumerWidget {
  const _MicChoice();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final s = ref.watch(settingsProvider);
    final devices = ref.watch(inputDevicesProvider).value ?? [];
    return _Choice<String?>(
      title: l.microphone,
      value: s.inputDeviceId,
      options: {null: l.defaultMic, for (final d in devices) d.id: d.label},
      onChanged: (v) => ref.read(settingsProvider.notifier).patch({'inputDeviceId': v}),
    );
  }
}

class _AiSettings extends ConsumerStatefulWidget {
  const _AiSettings();
  @override
  ConsumerState<_AiSettings> createState() => _AiSettingsState();
}

class _AiSettingsState extends ConsumerState<_AiSettings> {
  bool _hasKey = false;
  bool _testing = false;

  @override
  void initState() {
    super.initState();
    _refreshKey();
  }

  Future<void> _refreshKey() async {
    final id = ref.read(settingsProvider).aiProvider;
    final info = aiProviderById(id);
    // Solo se consulta el almacén seguro si el proveedor usa clave.
    if (!info.needsKey && info.id != 'openai_compatible') {
      if (mounted) setState(() => _hasKey = false);
      return;
    }
    final k = await ref.read(secretStoreProvider).apiKey(id);
    if (mounted) setState(() => _hasKey = k != null && k.isNotEmpty);
  }

  Future<void> _test() async {
    final l = context.l10n;
    final s = ref.read(settingsProvider);
    if (!aiProviderById(s.aiProvider).local &&
        !await confirm(context, l.cloudConsentBody(aiProviderById(s.aiProvider).name))) {
      return;
    }
    setState(() => _testing = true);
    try {
      final c = await buildLlmClient(s, ref.read(secretStoreProvider));
      if (c == null) return;
      // Prueba mínima: no se envía ningún dato del usuario.
      await c.complete(system: 'Reply with OK.', user: 'ping', maxTokens: 16);
      if (mounted) context.toast(l.connectionOk);
    } catch (e) {
      if (mounted) context.toast(l.error(e.toString()));
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final s = ref.watch(settingsProvider);
    final n = ref.read(settingsProvider.notifier);
    final info = aiProviderById(s.aiProvider);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: DropdownButtonFormField<String>(
          initialValue: info.id,
          isExpanded: true,
          decoration: InputDecoration(labelText: l.aiProvider),
          items: [
            for (final pr in aiProviders)
              DropdownMenuItem(
                value: pr.id,
                child: Row(children: [
                  Icon(pr.local ? Icons.lock_outline : Icons.cloud_outlined, size: 18),
                  const SizedBox(width: 8),
                  Expanded(child: Text(pr.name, overflow: TextOverflow.ellipsis)),
                ]),
              ),
          ],
          onChanged: (v) async {
            if (v == null) return;
            await n.patch({'aiProvider': v, 'aiModel': '', 'aiBaseUrl': ''});
            _refreshKey();
          },
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
        child: Row(children: [
          Icon(info.local ? Icons.verified_user_outlined : Icons.warning_amber_rounded,
              size: 18, color: info.local ? Colors.green.shade700 : Colors.orange.shade800),
          const SizedBox(width: 8),
          Expanded(
            child: Text(info.local ? l.providerLocal : l.providerCloud,
                style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
          ),
        ]),
      ),
      if (info.id == 'anthropic')
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          child: Text(l.anthropicNote, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
        ),
      if (info.id != 'extractive') ...[
        ListTile(
          title: Text(l.aiModel),
          subtitle: Text(s.aiModel.isEmpty ? info.defaultModel : s.aiModel),
          onTap: () async {
            final v = await _pickModel(context, info, s.aiModel);
            if (v != null) n.patch({'aiModel': v.trim()});
          },
        ),
        ListTile(
          title: Text(l.aiBaseUrl),
          subtitle: Text(s.aiBaseUrl.isEmpty ? info.defaultBaseUrl : s.aiBaseUrl),
          onTap: () async {
            final v = await promptText(context, l.aiBaseUrl,
                initial: s.aiBaseUrl.isEmpty ? info.defaultBaseUrl : s.aiBaseUrl);
            if (v != null) n.patch({'aiBaseUrl': v.trim() == info.defaultBaseUrl ? '' : v.trim()});
          },
        ),
        if (info.needsKey || info.id == 'openai_compatible')
          ListTile(
            title: Text(l.apiKey),
            subtitle: Text(_hasKey ? '••••••••  (${l.apiKeySaved})' : l.notSpecified),
            trailing: _hasKey
                ? IconButton(
                    tooltip: l.delete,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      await ref.read(secretStoreProvider).setApiKey(info.id, null);
                      _refreshKey();
                    })
                : null,
            onTap: () async {
              final v = await _askKey(context);
              if (v == null) return;
              await ref.read(secretStoreProvider).setApiKey(info.id, v.trim());
              _refreshKey();
            },
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: _testing ? null : _test,
              icon: _testing
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.network_check),
              label: Text(l.testConnection),
            ),
          ),
        ),
      ],
    ]);
  }

  Future<String?> _pickModel(BuildContext context, AiProviderInfo info, String current) async {
    final l = context.l10n;
    if (info.suggestedModels.isEmpty) {
      return promptText(context, l.aiModel, initial: current.isEmpty ? info.defaultModel : current);
    }
    return showDialog<String>(
      context: context,
      builder: (c) => SimpleDialog(
        title: Text(l.aiModel),
        children: [
          for (final m in info.suggestedModels)
            SimpleDialogOption(onPressed: () => Navigator.pop(c, m), child: Text(m)),
          SimpleDialogOption(
            onPressed: () async {
              final v = await promptText(c, l.aiModel, initial: current);
              if (c.mounted) Navigator.pop(c, v);
            },
            child: Text('${l.edit}…'),
          ),
        ],
      ),
    );
  }

  Future<String?> _askKey(BuildContext context) {
    final l = context.l10n;
    final ctrl = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.apiKey),
        content: TextField(
          controller: ctrl,
          obscureText: true,
          autofocus: true,
          enableSuggestions: false,
          autocorrect: false,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(l.cancel)),
          FilledButton(onPressed: () => Navigator.pop(c, ctrl.text), child: Text(l.save)),
        ],
      ),
    );
  }
}

class _StorageSettings extends ConsumerStatefulWidget {
  const _StorageSettings();
  @override
  ConsumerState<_StorageSettings> createState() => _StorageSettingsState();
}

class _StorageSettingsState extends ConsumerState<_StorageSettings> {
  bool _busy = false;

  Future<void> _backup() async {
    final l = context.l10n;
    setState(() => _busy = true);
    try {
      final svc = BackupService(ref.read(databaseProvider));
      final zip = await svc.create();
      if (!mounted) return;
      context.toast(l.backupCreated(p.basename(zip)));
      // Copia adicional donde elija el usuario (otra carpeta, USB, nube
      // propia). Se copia/comparte por ruta para no cargar el zip en memoria.
      if (FilePicker.supportsSaveFileFromStream) {
        final dest = await FilePicker.saveFileFromStream(
          fileName: p.basename(zip),
          data: File(zip).openRead().map(Uint8List.fromList),
          mimeType: 'application/zip',
          windowsOptions: const WindowsOptions(saveExtensions: ['zip']),
          linuxOptions: const LinuxOptions(saveExtensions: ['zip']),
        );
        if (dest != null && mounted) context.toast(l.savedTo(dest.toString()));
      } else {
        await SharePlus.instance.share(ShareParams(
            files: [XFile(zip, mimeType: 'application/zip', name: p.basename(zip))]));
      }
    } catch (e) {
      if (mounted) context.toast(l.error(e.toString()));
    } finally {
      if (mounted) setState(() => _busy = false);
      ref.invalidate(storageUsageProvider);
    }
  }

  Future<void> _restore() async {
    final l = context.l10n;
    final files = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['zip']);
    final path = files.firstOrNull?.path;
    if (path == null || !mounted) return;
    if (!await confirm(context, l.restoreConfirm, destructive: true)) return;
    setState(() => _busy = true);
    try {
      await BackupService(ref.read(databaseProvider)).stageRestore(path);
      if (mounted) {
        await showDialog<void>(
          context: context,
          builder: (c) => AlertDialog(
            content: Text(l.restoreDone),
            actions: [FilledButton(onPressed: () => Navigator.pop(c), child: Text(l.ok))],
          ),
        );
      }
    } catch (e) {
      if (mounted) context.toast(l.error(e.toString()));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _emptyTrash() async {
    final l = context.l10n;
    if (!await confirm(context, '${l.emptyTrash}?', destructive: true)) return;
    final repo = ref.read(meetingRepoProvider);
    for (final m in await repo.watchAll(trashed: true).first) {
      await repo.deleteForever(m.id);
    }
    final notes = ref.read(noteRepoProvider);
    for (final n in await notes.watchAll(trashed: true).first) {
      await notes.deleteForever(n.id);
    }
    ref.invalidate(storageUsageProvider);
    if (mounted) context.toast(l.done);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final usage = ref.watch(storageUsageProvider).value;
    String size(String k) => formatBytes(usage?[k] ?? 0);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (usage != null)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Wrap(spacing: 16, runSpacing: 4, children: [
            Text('${l.audio}: ${size('audio')}'),
            Text('${l.documents}: ${size('documents')}'),
            Text('${l.models}: ${size('models')}'),
            Text('${l.backups}: ${size('backups')}'),
          ]),
        ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
        child: SelectableText(AppPaths.instance.root,
            style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.outline)),
      ),
      if (_busy) const Padding(padding: EdgeInsets.all(12), child: LinearProgressIndicator()),
      ListTile(
        leading: const Icon(Icons.backup_outlined),
        title: Text(l.createBackup),
        enabled: !_busy,
        onTap: _backup,
      ),
      ListTile(
        leading: const Icon(Icons.settings_backup_restore),
        title: Text(l.restoreBackup),
        enabled: !_busy,
        onTap: _restore,
      ),
      ListTile(
        leading: const Icon(Icons.auto_delete_outlined),
        title: Text(l.emptyTrash),
        enabled: !_busy,
        onTap: _emptyTrash,
      ),
      ListTile(
        leading: const Icon(Icons.manage_search),
        title: Text(l.manageModels),
        onTap: () => context.push('/models'),
      ),
    ]);
  }
}
