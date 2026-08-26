import '../../data/models/session.dart';
import '../../core/i18n/i18n_strings.dart';
import '../../data/mock/metric_defs_mock.dart';
import '../../data/services/api_url.dart';

enum ImprovementMetric {
  kneeFlexion('kneeFlexion'),
  trunkLean('trunkLean'),
  cadence('cadence'),
  verticalOscillation('verticalOsc'),
  pelvicTilt('pelvicTilt'),
  trunkRotation('trunkRotation');

  const ImprovementMetric(this.key);

  final String key;

  String title(AppLocale locale) {
    final definition = _metricDefinitions[key]!;
    return locale == AppLocale.zh ? definition.titleZh : definition.titleEn;
  }
}

final _metricDefinitions = {
  for (final definition in [...sideMetricDefs, ...posteriorMetricDefs])
    definition.key: definition,
};

class ImprovementVideoRecommendation {
  const ImprovementVideoRecommendation({
    required this.id,
    required this.titleEn,
    required this.titleZh,
    required this.targetMetrics,
  });

  final String id;
  final String titleEn;
  final String titleZh;
  final List<ImprovementMetric> targetMetrics;

  Uri get videoUrl => resolveApiUrl('/api/improvement-videos/$id')!;

  String title(AppLocale locale) => locale == AppLocale.zh ? titleZh : titleEn;

  String targetLabel(AppLocale locale) {
    final metricNames = targetMetrics
        .map((metric) => metric.title(locale))
        .join(locale == AppLocale.zh ? '、' : ' & ');
    return locale == AppLocale.zh
        ? '改善：$metricNames'
        : 'Helps improve: $metricNames';
  }
}

const _sideMetricPriority = [
  ImprovementMetric.kneeFlexion,
  ImprovementMetric.trunkLean,
  ImprovementMetric.cadence,
  ImprovementMetric.verticalOscillation,
];
const _posteriorMetricPriority = [
  ImprovementMetric.pelvicTilt,
  ImprovementMetric.trunkRotation,
];

const _sideVideosByMetric =
    <ImprovementMetric, List<ImprovementVideoRecommendation>>{
      ImprovementMetric.kneeFlexion: [
        ImprovementVideoRecommendation(
          id: 'knee-flexion-split-squat',
          titleEn: 'Split Squat',
          titleZh: '分腿蹲',
          targetMetrics: [ImprovementMetric.kneeFlexion],
        ),
        ImprovementVideoRecommendation(
          id: 'knee-flexion-box-squat',
          titleEn: 'Box Squat',
          titleZh: '箱式深蹲',
          targetMetrics: [ImprovementMetric.kneeFlexion],
        ),
      ],
      ImprovementMetric.trunkLean: [
        ImprovementVideoRecommendation(
          id: 'trunk-lean-romanian-deadlift',
          titleEn: 'Romanian Deadlift',
          titleZh: '羅馬尼亞硬舉',
          targetMetrics: [ImprovementMetric.trunkLean],
        ),
        ImprovementVideoRecommendation(
          id: 'trunk-lean-glute-bridge',
          titleEn: 'Glute Bridge',
          titleZh: '臀橋',
          targetMetrics: [ImprovementMetric.trunkLean],
        ),
      ],
      ImprovementMetric.verticalOscillation: [
        ImprovementVideoRecommendation(
          id: 'vertical-oscillation-bent-knee-calf-raise',
          titleEn: 'Bent-Knee Calf Raise',
          titleZh: '屈膝提踵',
          targetMetrics: [ImprovementMetric.verticalOscillation],
        ),
        ImprovementVideoRecommendation(
          id: 'vertical-oscillation-glute-bridge',
          titleEn: 'Glute Bridge',
          titleZh: '臀橋',
          targetMetrics: [ImprovementMetric.verticalOscillation],
        ),
      ],
    };

const _posteriorVideosByMetric =
    <ImprovementMetric, List<ImprovementVideoRecommendation>>{
      ImprovementMetric.pelvicTilt: [
        ImprovementVideoRecommendation(
          id: 'pelvic-tilt-lateral-step-down',
          titleEn: 'Lateral Step-Down',
          titleZh: '側向台階下踩',
          targetMetrics: [ImprovementMetric.pelvicTilt],
        ),
        ImprovementVideoRecommendation(
          id: 'pelvic-tilt-banded-lateral-walk',
          titleEn: 'Banded Lateral Walk',
          titleZh: '彈力帶側走',
          targetMetrics: [ImprovementMetric.pelvicTilt],
        ),
      ],
      ImprovementMetric.trunkRotation: [
        ImprovementVideoRecommendation(
          id: 'trunk-rotation-pallof-press',
          titleEn: 'Pallof Press',
          titleZh: 'Pallof Press 抗旋轉',
          targetMetrics: [ImprovementMetric.trunkRotation],
        ),
        ImprovementVideoRecommendation(
          id: 'trunk-rotation-side-plank',
          titleEn: 'Side Plank',
          titleZh: '側棒式',
          targetMetrics: [ImprovementMetric.trunkRotation],
        ),
      ],
    };

List<ImprovementVideoRecommendation> recommendImprovementVideos({
  required bool isPosterior,
  required Map<ImprovementMetric, SessionMetricStatus> metricStatuses,
}) {
  final recommendations = <ImprovementVideoRecommendation>[];
  final priority = isPosterior ? _posteriorMetricPriority : _sideMetricPriority;
  final videosByMetric = isPosterior
      ? _posteriorVideosByMetric
      : _sideVideosByMetric;
  for (final metric in priority) {
    if (_recommendsImprovement(metricStatuses[metric])) {
      recommendations.addAll(videosByMetric[metric] ?? const []);
    }
  }
  return recommendations;
}

bool _recommendsImprovement(SessionMetricStatus? status) {
  return status == SessionMetricStatus.warning ||
      status == SessionMetricStatus.critical;
}
