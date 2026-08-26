import 'dart:convert';
import 'dart:io';

import 'package:running_form_coach/data/models/session.dart';
import 'package:running_form_coach/features/result/improvement_videos.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'side recommendations include warning and critical metrics in product priority order',
    () {
      final recommendations = recommendImprovementVideos(
        isPosterior: false,
        metricStatuses: const {
          ImprovementMetric.verticalOscillation: SessionMetricStatus.warning,
          ImprovementMetric.cadence: SessionMetricStatus.normal,
          ImprovementMetric.trunkLean: SessionMetricStatus.critical,
          ImprovementMetric.kneeFlexion: SessionMetricStatus.warning,
        },
      );

      expect(recommendations.map((recommendation) => recommendation.id), const [
        'knee-flexion-split-squat',
        'knee-flexion-box-squat',
        'trunk-lean-romanian-deadlift',
        'trunk-lean-glute-bridge',
        'vertical-oscillation-bent-knee-calf-raise',
        'vertical-oscillation-glute-bridge',
      ]);
    },
  );

  test('cadence no longer exposes the withdrawn shared recommendation', () {
    final recommendations = recommendImprovementVideos(
      isPosterior: false,
      metricStatuses: const {
        ImprovementMetric.cadence: SessionMetricStatus.warning,
      },
    );

    expect(recommendations, isEmpty);
  });

  test(
    'posterior recommendations prioritize pelvic tilt before trunk rotation',
    () {
      final recommendations = recommendImprovementVideos(
        isPosterior: true,
        metricStatuses: const {
          ImprovementMetric.trunkRotation: SessionMetricStatus.critical,
          ImprovementMetric.pelvicTilt: SessionMetricStatus.warning,
        },
      );

      expect(recommendations.map((recommendation) => recommendation.id), const [
        'pelvic-tilt-lateral-step-down',
        'pelvic-tilt-banded-lateral-walk',
        'trunk-rotation-pallof-press',
        'trunk-rotation-side-plank',
      ]);
    },
  );

  test('every recommendation matches the stable backend clip manifest', () {
    const eligible = SessionMetricStatus.warning;
    final side = recommendImprovementVideos(
      isPosterior: false,
      metricStatuses: const {
        ImprovementMetric.kneeFlexion: eligible,
        ImprovementMetric.trunkLean: eligible,
        ImprovementMetric.cadence: eligible,
        ImprovementMetric.verticalOscillation: eligible,
      },
    );
    final posterior = recommendImprovementVideos(
      isPosterior: true,
      metricStatuses: const {
        ImprovementMetric.pelvicTilt: eligible,
        ImprovementMetric.trunkRotation: eligible,
      },
    );
    final recommendations = [...side, ...posterior];

    expect(recommendations, hasLength(10));
    for (final recommendation in recommendations) {
      expect(
        recommendation.videoUrl,
        Uri.parse(
          'https://api.example/api/improvement-videos/'
          '${recommendation.id}',
        ),
        reason: recommendation.id,
      );
    }
    final backendManifest =
        jsonDecode(
              File(
                '../../../Backend/improvement_video_manifest.json',
              ).readAsStringSync(),
            )
            as Map<String, dynamic>;
    for (final recommendation in recommendations) {
      expect(backendManifest, contains(recommendation.id));
    }
  });
}
