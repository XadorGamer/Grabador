import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../data/settings.dart';
import '../../widgets/common.dart';
import '../transcription/model_catalog.dart';
import '../transcription/model_manager.dart';

class ModelsScreen extends ConsumerWidget {
  const ModelsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final settings = ref.watch(settingsProvider);
    final installed = ref.watch(installedModelsProvider).value ?? {};
    final downloads = ref.watch(modelDownloadsProvider);
    final ram = ref.watch(deviceRamMbProvider).value;
    final mobile = Platform.isAndroid || Platform.isIOS;
    final rec = ram == null ? null : recommendModel(ramMb: ram, isMobile: mobile);
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(l.models)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Card(
          color: cs.primaryContainer.withValues(alpha: 0.4),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (ram != null) Text(l.deviceRam(formatBytes(ram * 1024 * 1024))),
              if (rec != null)
                Text('${l.recommended}: ${rec.name}',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(l.downloadNeedsInternet, style: TextStyle(color: cs.outline, fontSize: 12)),
            ]),
          ),
        ),
        const SizedBox(height: 8),
        for (final m in asrModels)
          _ModelCard(
            model: m,
            installed: installed.contains(m.id),
            inUse: settings.asrModelId == m.id,
            recommended: rec?.id == m.id,
            progress: downloads[m.id],
            unavailable: mobile && m.desktopOnly,
          ),
        const SizedBox(height: 16),
        Text(
          'Whisper © OpenAI (MIT) · ONNX: sherpa-onnx / k2-fsa (Apache-2.0) · Silero VAD (MIT)',
          style: TextStyle(color: cs.outline, fontSize: 11),
          textAlign: TextAlign.center,
        ),
      ]),
    );
  }
}

class _ModelCard extends ConsumerWidget {
  const _ModelCard({
    required this.model,
    required this.installed,
    required this.inUse,
    required this.recommended,
    required this.progress,
    required this.unavailable,
  });
  final AsrModelInfo model;
  final bool installed;
  final bool inUse;
  final bool recommended;
  final DownloadProgress? progress;
  final bool unavailable;

  Widget _stars(int n, Color c) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [for (var i = 0; i < 5; i++) Icon(i < n ? Icons.circle : Icons.circle_outlined, size: 9, color: c)]);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final mgr = ref.read(modelDownloadsProvider.notifier);
    final downloading = progress != null && progress!.error == null;
    return Card(
      shape: inUse
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: BorderSide(color: cs.primary, width: 2))
          : null,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Text(model.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                if (recommended) Chip(label: Text(l.recommended), visualDensity: VisualDensity.compact),
                if (installed) Chip(label: Text(l.installed), visualDensity: VisualDensity.compact),
                if (model.desktopOnly) Chip(label: Text(l.desktopOnly), visualDensity: VisualDensity.compact),
              ]),
            ),
          ]),
          const SizedBox(height: 6),
          Wrap(spacing: 16, runSpacing: 4, children: [
            Text(l.modelSize(formatBytes(model.totalBytes))),
            Text(l.modelRam(formatBytes(model.minRamMb * 1024 * 1024))),
            Row(mainAxisSize: MainAxisSize.min, children: [
              Text('${l.modelSpeed} '),
              _stars(model.speed, cs.primary),
            ]),
            Row(mainAxisSize: MainAxisSize.min, children: [
              Text('${l.modelQuality} '),
              _stars(model.quality, cs.tertiary),
            ]),
          ]),
          if (downloading) ...[
            const SizedBox(height: 10),
            LinearProgressIndicator(value: progress!.total > 0 ? progress!.fraction : null),
            const SizedBox(height: 4),
            Text('${formatBytes(progress!.received)} / ${formatBytes(progress!.total)}',
                style: TextStyle(color: cs.outline, fontSize: 12)),
          ],
          if (progress?.error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(l.error(progress!.error!), style: TextStyle(color: cs.error)),
            ),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            if (!installed && !downloading)
              FilledButton.tonalIcon(
                onPressed: unavailable ? null : () => mgr.download(model),
                icon: const Icon(Icons.download),
                label: Text(l.download),
              ),
            if (downloading)
              OutlinedButton(onPressed: () => mgr.cancel(model.id), child: Text(l.cancel)),
            if (installed && !inUse)
              FilledButton(
                onPressed: () =>
                    ref.read(settingsProvider.notifier).patch({'asrModelId': model.id}),
                child: Text(l.use),
              ),
            if (installed && inUse)
              FilledButton.icon(
                  onPressed: null, icon: const Icon(Icons.check), label: Text(l.inUse)),
            if (installed)
              TextButton(
                onPressed: () async {
                  if (await confirm(context, '${l.delete} ${model.name}?', destructive: true)) {
                    await mgr.delete(model);
                  }
                },
                child: Text(l.delete),
              ),
          ]),
        ]),
      ),
    );
  }
}
