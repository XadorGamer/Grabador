import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'dart:io';

import 'package:open_filex/open_filex.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/format.dart';
import '../core/paths.dart';
import '../data/database.dart';
import 'common.dart';

class MeetingTile extends StatelessWidget {
  const MeetingTile(this.m, {super.key, this.trailing, this.onTap});
  final Meeting m;
  final Widget? trailing;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        leading: CircleAvatar(
          backgroundColor: cs.primaryContainer,
          child: Icon(
              m.meetingType == 'import' ? Icons.upload_file : Icons.graphic_eq,
              color: cs.onPrimaryContainer),
        ),
        title: Text(m.title, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
            Text(formatDateTime(m.startedAt, context.localeName)),
            Text('· ${formatMs(m.durationMs)}'),
            StatusChip(m.status),
            if (m.favorite) Icon(Icons.star, size: 14, color: Colors.amber.shade700),
          ]),
        ),
        trailing: trailing,
        onTap: onTap ?? () => context.push('/meeting/${m.id}'),
      ),
    );
  }
}

class NoteTile extends StatelessWidget {
  const NoteTile(this.n, {super.key, this.trailing});
  final Note n;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) {
    final preview = n.body.replaceAll(RegExp(r'[#>*_`\[\]\(\)-]'), '').trim();
    return Card(
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        leading: Icon(n.pinned ? Icons.push_pin : Icons.sticky_note_2_outlined,
            color: Theme.of(context).colorScheme.primary),
        title: Text(n.title.isEmpty ? context.l10n.untitledNote : n.title,
            maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(preview, maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: trailing ??
            (n.favorite ? Icon(Icons.star, color: Colors.amber.shade700, size: 18) : null),
        onTap: () => context.push('/note/${n.id}'),
      ),
    );
  }
}

class DocumentTile extends StatelessWidget {
  const DocumentTile(this.d, {super.key, this.trailing});
  final Document d;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) {
    final icon = switch (d.format) {
      'pdf' => Icons.picture_as_pdf_outlined,
      'docx' => Icons.description_outlined,
      _ => Icons.article_outlined,
    };
    return Card(
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(d.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(
            '${d.format.toUpperCase()} · v${d.version} · ${formatBytes(d.sizeBytes)} · ${formatDate(d.createdAt, context.localeName)}'),
        trailing: trailing,
        onTap: () => openFile(context, AppPaths.instance.abs(d.path)),
      ),
    );
  }
}

Future<void> openFile(BuildContext context, String path) async {
  var ok = false;
  if (Platform.isAndroid || Platform.isIOS) {
    ok = (await OpenFilex.open(path)).type == ResultType.done;
  } else {
    ok = await launchUrl(Uri.file(path));
  }
  if (!ok && context.mounted) context.toast(path);
}
