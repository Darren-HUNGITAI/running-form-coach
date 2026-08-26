import 'package:flutter/material.dart';

import '../../../data/models/analysis_video.dart';
import 'analysis_visualization_player.dart';

class AnalysisVideoPanel extends StatelessWidget {
  const AnalysisVideoPanel({
    required this.metadata,
    required this.direction,
    required this.loadingLabel,
    required this.unavailableLabel,
    required this.playbackFailedLabel,
    required this.retryLabel,
    required this.unknownLabel,
    required this.expiredLabel,
    required this.expiresAtLabel,
    super.key,
  });

  final AnalysisVideoMetadata metadata;
  final String direction;
  final String loadingLabel;
  final String unavailableLabel;
  final String playbackFailedLabel;
  final String retryLabel;
  final String unknownLabel;
  final String expiredLabel;
  final String expiresAtLabel;

  @override
  Widget build(BuildContext context) {
    if (metadata.status == AnalysisVideoStatus.available &&
        metadata.url != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnalysisVisualizationPlayer(
            url: metadata.url!,
            direction: direction,
            loadingLabel: loadingLabel,
            playbackFailedLabel: playbackFailedLabel,
            retryLabel: retryLabel,
          ),
          if (metadata.expiresAt != null) ...[
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.schedule_outlined,
                  size: 15,
                  color: Color(0xFF718293),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    expiresAtLabel.replaceFirst(
                      '{time}',
                      _formatLocalDateTime(metadata.expiresAt!),
                    ),
                    style: const TextStyle(
                      color: Color(0xFF718293),
                      fontSize: 11,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      );
    }
    final (icon, label) = switch (metadata.status) {
      AnalysisVideoStatus.expired => (Icons.auto_delete_outlined, expiredLabel),
      AnalysisVideoStatus.unavailable => (
        Icons.videocam_off_outlined,
        unavailableLabel,
      ),
      AnalysisVideoStatus.available ||
      AnalysisVideoStatus.unknown => (Icons.help_outline, unknownLabel),
    };
    return _AnalysisVideoStatusCard(icon: icon, label: label);
  }
}

String _formatLocalDateTime(DateTime value) {
  final local = value.toLocal();
  String twoDigits(int number) => number.toString().padLeft(2, '0');
  return '${local.year}/${twoDigits(local.month)}/${twoDigits(local.day)} '
      '${twoDigits(local.hour)}:${twoDigits(local.minute)}';
}

class _AnalysisVideoStatusCard extends StatelessWidget {
  const _AnalysisVideoStatusCard({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: ColoredBox(
          color: const Color(0xFF07151D),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: Colors.white70, size: 32),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
