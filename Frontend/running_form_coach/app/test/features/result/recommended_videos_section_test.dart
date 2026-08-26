import 'package:running_form_coach/core/i18n/i18n_strings.dart';
import 'package:running_form_coach/core/theme/theme.dart';
import 'package:running_form_coach/data/models/session.dart';
import 'package:running_form_coach/features/result/improvement_videos.dart';
import 'package:running_form_coach/features/result/widgets/recommended_videos_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('result preview shows only the highest-priority metric videos', (
    tester,
  ) async {
    final recommendations = recommendImprovementVideos(
      isPosterior: false,
      metricStatuses: const {
        ImprovementMetric.trunkLean: SessionMetricStatus.critical,
        ImprovementMetric.kneeFlexion: SessionMetricStatus.warning,
      },
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        home: Scaffold(
          body: RecommendedVideosSection(
            recommendations: recommendations,
            locale: AppLocale.en,
            sectionTitle: 'Recommended Videos',
            viewAllLabel: 'View All',
          ),
        ),
      ),
    );

    expect(find.text('Split Squat'), findsOneWidget);
    expect(find.text('Box Squat'), findsOneWidget);
    expect(find.text('Romanian Deadlift'), findsNothing);
    expect(find.text('Glute Bridge'), findsNothing);
  });

  testWidgets('view all opens the complete recommendation grid', (
    tester,
  ) async {
    final recommendations = recommendImprovementVideos(
      isPosterior: false,
      metricStatuses: const {
        ImprovementMetric.trunkLean: SessionMetricStatus.critical,
        ImprovementMetric.kneeFlexion: SessionMetricStatus.warning,
      },
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        home: Scaffold(
          body: RecommendedVideosSection(
            recommendations: recommendations,
            locale: AppLocale.en,
            sectionTitle: 'Recommended Videos',
            viewAllLabel: 'View All',
          ),
        ),
      ),
    );

    await tester.tap(find.text('View All'));
    await tester.pumpAndSettle();

    expect(find.text('Split Squat'), findsOneWidget);
    expect(find.text('Box Squat'), findsOneWidget);
    expect(find.text('Romanian Deadlift'), findsOneWidget);
    expect(find.text('Glute Bridge'), findsOneWidget);
  });

  testWidgets('selecting a card opens the full-screen looping GIF viewer', (
    tester,
  ) async {
    final recommendations = recommendImprovementVideos(
      isPosterior: false,
      metricStatuses: const {
        ImprovementMetric.kneeFlexion: SessionMetricStatus.warning,
      },
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        home: Scaffold(
          body: RecommendedVideosSection(
            recommendations: recommendations,
            locale: AppLocale.en,
            sectionTitle: 'Recommended Videos',
            viewAllLabel: 'View All',
          ),
        ),
      ),
    );

    await tester.tap(find.text('Split Squat'));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('improvement-gif-viewer')),
      findsOneWidget,
    );
    expect(find.text('Helps improve: Knee Flexion'), findsOneWidget);
  });

  /*
  testWidgets(
    'the shared single recommendation is centered and names both metrics',
    (tester) async {
      final recommendations = recommendImprovementVideos(
        isPosterior: false,
        metricStatuses: const {
          ImprovementMetric.cadence: SessionMetricStatus.warning,
          ImprovementMetric.overstride: SessionMetricStatus.critical,
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(Brightness.light),
          home: Scaffold(
            body: RecommendedVideosSection(
              recommendations: recommendations,
              locale: AppLocale.zh,
              sectionTitle: '推薦影片',
              viewAllLabel: '查看全部',
            ),
          ),
        ),
      );
      await tester.pump();

      final card = find.byKey(
        const ValueKey('improvement-card-cadence-overstride-rhythmic-run'),
      );
      expect(card, findsOneWidget);
      expect(tester.getSize(card).width, 250);
      expect(
        tester.getCenter(card).dx,
        tester.getCenter(find.byType(RecommendedVideosSection)).dx,
      );
      expect(find.text('改善：步頻、過度跨步'), findsOneWidget);
    },
  );

  */
  testWidgets('a failed GIF keeps its recommendation and offers retry', (
    tester,
  ) async {
    final recommendations = recommendImprovementVideos(
      isPosterior: false,
      metricStatuses: const {
        ImprovementMetric.kneeFlexion: SessionMetricStatus.warning,
      },
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(Brightness.light),
        home: Scaffold(
          body: RecommendedVideosSection(
            recommendations: recommendations,
            locale: AppLocale.en,
            sectionTitle: 'Recommended Videos',
            viewAllLabel: 'View All',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Split Squat'), findsOneWidget);
    expect(
      find.text('Video failed to load. Please try again later.'),
      findsNWidgets(2),
    );
    expect(
      find.byKey(
        const ValueKey('retry-improvement-gif-knee-flexion-split-squat'),
      ),
      findsOneWidget,
    );
  });
}
