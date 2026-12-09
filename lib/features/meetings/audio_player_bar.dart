import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../widgets/common.dart';

/// Controlador de reproducción compartido por la pantalla de la reunión
/// (permite reproducir desde un segmento de la transcripción).
class PlayerController {
  PlayerController(this.path) {
    _subs.addAll([
      player.onPositionChanged.listen((p) => position.value = p),
      player.onDurationChanged.listen((d) => duration.value = d),
      player.onPlayerStateChanged.listen((s) => playing.value = s == PlayerState.playing),
    ]);
  }

  final String path;
  final player = AudioPlayer();
  final position = ValueNotifier(Duration.zero);
  final duration = ValueNotifier(Duration.zero);
  final playing = ValueNotifier(false);
  final rate = ValueNotifier(1.0);
  final _subs = <StreamSubscription<dynamic>>[];
  bool _loaded = false;

  Future<void> _ensure() async {
    if (_loaded) return;
    await player.setSource(DeviceFileSource(path));
    _loaded = true;
  }

  Future<void> toggle() async {
    await _ensure();
    if (playing.value) {
      await player.pause();
    } else {
      await player.resume();
    }
  }

  Future<void> seek(Duration d, {bool play = true}) async {
    await _ensure();
    await player.seek(d < Duration.zero ? Duration.zero : d);
    if (play && !playing.value) await player.resume();
  }

  Future<void> skip(int seconds) =>
      seek(position.value + Duration(seconds: seconds), play: playing.value);

  Future<void> setRate(double r) async {
    rate.value = r;
    await player.setPlaybackRate(r);
  }

  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    player.dispose();
  }
}

final playerProvider =
    Provider.autoDispose.family<PlayerController, String>((ref, path) {
  final c = PlayerController(path);
  ref.onDispose(c.dispose);
  return c;
});

class AudioPlayerBar extends StatelessWidget {
  const AudioPlayerBar(
      {super.key, required this.controller, this.markers = const [], this.knownDurationMs = 0});
  final PlayerController controller;
  final List<int> markers;

  /// Duración conocida (de la base de datos) mientras el reproductor carga.
  final int knownDurationMs;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = controller;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
        child: ValueListenableBuilder(
          valueListenable: c.duration,
          builder: (context, loaded, _) => ValueListenableBuilder(
            valueListenable: c.position,
            builder: (context, pos, _) {
              final dur = loaded > Duration.zero
                  ? loaded
                  : Duration(milliseconds: knownDurationMs);
              final max = dur.inMilliseconds.toDouble();
              return Column(mainAxisSize: MainAxisSize.min, children: [
                Stack(alignment: Alignment.center, children: [
                  if (max > 0)
                    Positioned.fill(
                      child: LayoutBuilder(builder: (context, box) {
                        return Stack(children: [
                          for (final m in markers)
                            Positioned(
                              left: 24 + (box.maxWidth - 48) * (m / max).clamp(0, 1),
                              top: 6,
                              child: Icon(Icons.arrow_drop_down,
                                  size: 14, color: Theme.of(context).colorScheme.tertiary),
                            ),
                        ]);
                      }),
                    ),
                  Slider(
                    value: pos.inMilliseconds.toDouble().clamp(0, max <= 0 ? 1 : max),
                    max: max <= 0 ? 1 : max,
                    onChanged: max <= 0
                        ? null
                        : (v) => c.seek(Duration(milliseconds: v.round()),
                            play: c.playing.value),
                  ),
                ]),
                Row(children: [
                  const SizedBox(width: 8),
                  Text(formatDuration(pos),
                      style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()])),
                  const Spacer(),
                  IconButton(
                      tooltip: '-10 s',
                      onPressed: () => c.skip(-10),
                      icon: const Icon(Icons.replay_10)),
                  ValueListenableBuilder(
                    valueListenable: c.playing,
                    builder: (_, playing, _) => IconButton.filled(
                      iconSize: 30,
                      onPressed: c.toggle,
                      icon: Icon(playing ? Icons.pause : Icons.play_arrow),
                    ),
                  ),
                  IconButton(
                      tooltip: '+10 s',
                      onPressed: () => c.skip(10),
                      icon: const Icon(Icons.forward_10)),
                  ValueListenableBuilder(
                    valueListenable: c.rate,
                    builder: (_, rate, _) => PopupMenuButton<double>(
                      tooltip: l.playbackSpeed,
                      initialValue: rate,
                      onSelected: c.setRate,
                      itemBuilder: (_) => [
                        for (final r in [0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0])
                          PopupMenuItem(value: r, child: Text('${r}x')),
                      ],
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text('${rate}x',
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(formatDuration(dur)),
                  const SizedBox(width: 8),
                ]),
              ]);
            },
          ),
        ),
      ),
    );
  }
}
