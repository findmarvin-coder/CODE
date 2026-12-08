import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_providers.dart';
import '../providers/playback_providers.dart';
import '../theme/app_theme.dart';
import '../widgets/track_list_tile.dart';

class QueueScreen extends ConsumerWidget {
  const QueueScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.studio;
    final queue = ref.watch(trackQueueProvider).valueOrNull ?? const [];
    final current = ref.watch(currentTrackProvider).valueOrNull;
    final handler = ref.watch(audioHandlerProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('Playback Queue (${queue.length})'),
      ),
      body: queue.isEmpty
          ? Center(
              child: Text(
                'Queue is empty.',
                style: TextStyle(color: c.textSecondary),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
              itemCount: queue.length,
              itemBuilder: (context, index) {
                final track = queue[index];
                return TrackListTile(
                  track: track,
                  isActive: current?.id == track.id,
                  onTap: () => handler.skipToQueueItem(index),
                );
              },
            ),
    );
  }
}
