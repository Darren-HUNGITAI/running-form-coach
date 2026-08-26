import '../models/metric_def.dart';

/// Side-view metric metadata used until the API supplies display definitions.
const List<MetricDef> sideMetricDefs = [
  MetricDef(
    key: 'kneeFlexion',
    tag: 'KNEE',
    titleEn: 'Knee Flexion',
    titleZh: '膝關節屈曲度',
    subtitleEn: 'Trimmed mean of stance maxima',
    subtitleZh: '各支撐期最大值的截尾平均',
    illustration: 'fa-person-running',
    unit: '°',
    stacked: false,
    goodMin: 0,
    goodMax: 0,
    description:
        'Maximum knee flexion is extracted inside each valid stance phase, then combined with a symmetric 10% per-tail trimmed mean.',
    range: 'Backend measurement only',
    tipGood:
        'Review this measurement together with its confidence and stance diagnostics.',
    tipImprove:
        'Review this measurement together with its confidence and stance diagnostics.',
  ),
  MetricDef(
    key: 'trunkLean',
    tag: 'TRUNK',
    titleEn: 'Trunk Forward Lean Angle',
    titleZh: '軀幹前傾角度',
    subtitleEn: 'Selected maximum during stance',
    subtitleZh: '支撐期內選出的最大前傾角',
    illustration: 'fa-person-running',
    unit: '°',
    stacked: false,
    goodMin: 0,
    goodMax: 0,
    description:
        'Forward trunk lean is calculated from shoulder and hip landmarks inside valid stance intervals after image geometry and camera-roll correction.',
    range: 'Backend measurement only',
    tipGood:
        'Review this measurement together with its verified running-direction diagnostics.',
    tipImprove:
        'Review this measurement together with its verified running-direction diagnostics.',
  ),
  MetricDef(
    key: 'cadence',
    tag: 'PACE',
    titleEn: 'Cadence',
    titleZh: '步頻',
    subtitleEn: 'Estimated steps per minute',
    subtitleZh: '估算的每分鐘步數',
    illustration: 'fa-shoe-prints',
    unit: 'spm',
    stacked: true,
    goodMin: 0,
    goodMax: 0,
    description:
        'Cadence is estimated from the cleaner same-leg contact sequence, including confidence-scored weak-evidence repair when supported.',
    range: 'Backend measurement only',
    tipGood:
        'Review the value with contact count, periodicity, and confidence.',
    tipImprove:
        'Review the value with contact count, periodicity, and confidence.',
  ),
  MetricDef(
    key: 'verticalOsc',
    tag: 'BOUNCE',
    titleEn: 'Vertical Oscillation',
    titleZh: '垂直振幅',
    subtitleEn: 'Pelvis range normalized by torso length',
    subtitleZh: '骨盆垂直範圍除以軀幹長度',
    illustration: 'fa-person-running',
    unit: '%',
    stacked: false,
    goodMin: 0,
    goodMax: 0,
    description:
        'Whole-recording pelvis-center vertical range is divided by mean shoulder-center-to-pelvis-center length.',
    range: 'Backend measurement only',
    tipGood:
        'The raw normalized ratio is stored and converted to percent only for display.',
    tipImprove:
        'The raw normalized ratio is stored and converted to percent only for display.',
  ),
];

/// Posterior-view metric metadata.
const List<MetricDef> posteriorMetricDefs = [
  MetricDef(
    key: 'pelvicTilt',
    tag: 'PELVIS',
    titleEn: 'Pelvic Tilt',
    titleZh: '骨盆傾斜',
    subtitleEn: 'Left–right stance median difference',
    subtitleZh: '左右支撐期下降中位數差',
    illustration: 'fa-person',
    unit: '°',
    stacked: false,
    goodMin: 0,
    goodMax: 3,
    description:
        'The absolute difference between the left-stance and right-stance medians of contralateral pelvic drop. It is a multi-step running-form screen, not a diagnosis.',
    range: 'Side difference ≤3°',
    tipGood: 'The left and right stance medians are similar in this recording.',
    tipImprove:
        'Review whether the difference persists across repeated recordings before changing training. Keep the pelvis controlled and the stride relaxed.',
  ),
  MetricDef(
    key: 'trunkRotation',
    tag: 'TWIST',
    titleEn: 'Trunk Rotation',
    titleZh: '軀幹旋轉',
    subtitleEn: 'Shoulder–pelvis diagonal asymmetry',
    subtitleZh: '肩膀—骨盆對角線不對稱幅度',
    illustration: 'fa-person',
    unit: '%',
    stacked: false,
    goodMin: 0,
    goodMax: 0.08,
    description:
        'A 2D geometric asymmetry ratio from the two shoulder-to-opposite-hip diagonals. It is not an anatomical rotation angle, probability, or left/right rotation direction.',
    range: '<8% reference; 8–<15% attention; ≥15% priority review',
    tipGood:
        'The two shoulder–pelvis diagonal patterns are similar in this recording.',
    tipImprove:
        'Review shoulder relaxation and natural arm swing. Treat this as a 2D symmetry screen, not a diagnosis or anatomical rotation angle.',
  ),
];
