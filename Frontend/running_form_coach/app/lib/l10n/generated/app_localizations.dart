import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('zh'),
    Locale('zh', 'TW'),
  ];

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navTrends.
  ///
  /// In en, this message translates to:
  /// **'Trends'**
  String get navTrends;

  /// No description provided for @navUpload.
  ///
  /// In en, this message translates to:
  /// **'Upload'**
  String get navUpload;

  /// No description provided for @navHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get navHistory;

  /// No description provided for @navHelp.
  ///
  /// In en, this message translates to:
  /// **'Help'**
  String get navHelp;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @commonContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get commonContinue;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @commonSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get commonSaved;

  /// No description provided for @commonChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get commonChange;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonViewAll.
  ///
  /// In en, this message translates to:
  /// **'View All'**
  String get commonViewAll;

  /// No description provided for @commonAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get commonAll;

  /// No description provided for @commonComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Content coming soon'**
  String get commonComingSoon;

  /// No description provided for @commonDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get commonDone;

  /// No description provided for @commonBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get commonBack;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// No description provided for @commonLocalizedContentUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Localized content is temporarily unavailable.'**
  String get commonLocalizedContentUnavailable;

  /// No description provided for @homeTagline.
  ///
  /// In en, this message translates to:
  /// **'Smart Running Form Correction'**
  String get homeTagline;

  /// No description provided for @homeWelcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get homeWelcomeBack;

  /// No description provided for @homeGreetingPrefix.
  ///
  /// In en, this message translates to:
  /// **'Good morning,'**
  String get homeGreetingPrefix;

  /// No description provided for @homeLastScore.
  ///
  /// In en, this message translates to:
  /// **'Latest Form Reference Score'**
  String get homeLastScore;

  /// No description provided for @homeQuickActions.
  ///
  /// In en, this message translates to:
  /// **'Quick Actions'**
  String get homeQuickActions;

  /// No description provided for @homeStartRecording.
  ///
  /// In en, this message translates to:
  /// **'Start Recording'**
  String get homeStartRecording;

  /// No description provided for @homeUploadVideo.
  ///
  /// In en, this message translates to:
  /// **'Upload Video'**
  String get homeUploadVideo;

  /// No description provided for @homeHelpCenter.
  ///
  /// In en, this message translates to:
  /// **'Help Center'**
  String get homeHelpCenter;

  /// No description provided for @homeRecentSessions.
  ///
  /// In en, this message translates to:
  /// **'Recent Sessions'**
  String get homeRecentSessions;

  /// No description provided for @homeSeeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get homeSeeAll;

  /// No description provided for @homeLastAnalyzed.
  ///
  /// In en, this message translates to:
  /// **'Last analyzed: '**
  String get homeLastAnalyzed;

  /// No description provided for @homeNoAnalysisSummary.
  ///
  /// In en, this message translates to:
  /// **'Your latest measurements will appear here after your first running-form analysis.'**
  String get homeNoAnalysisSummary;

  /// No description provided for @homePosteriorSummary.
  ///
  /// In en, this message translates to:
  /// **'Review trunk-rotation asymmetry and the left–right stance pelvic-drop difference in this session.'**
  String get homePosteriorSummary;

  /// No description provided for @homeSideSummary.
  ///
  /// In en, this message translates to:
  /// **'This side-view session contains five backend measurements and a provisional product-reference form score when enough data is available.'**
  String get homeSideSummary;

  /// No description provided for @recordStep1of2.
  ///
  /// In en, this message translates to:
  /// **'Step 1 of 2'**
  String get recordStep1of2;

  /// No description provided for @recordChooseAngle.
  ///
  /// In en, this message translates to:
  /// **'Choose Camera Angle'**
  String get recordChooseAngle;

  /// No description provided for @recordChoosePosition.
  ///
  /// In en, this message translates to:
  /// **'Choose the camera position for this session.'**
  String get recordChoosePosition;

  /// No description provided for @recordAngleHint.
  ///
  /// In en, this message translates to:
  /// **'Not sure which to pick? <span class=\"font-semibold text-[var(--ink)]\">Side View</span> captures Knee Flexion and Cadence; <span class=\"font-semibold text-[var(--ink)]\">Posterior View</span> captures stance pelvic-drop difference and trunk rotation asymmetry.'**
  String get recordAngleHint;

  /// No description provided for @recordReviewClip.
  ///
  /// In en, this message translates to:
  /// **'Review your clip — retake, save it for later, or send it straight to analysis.'**
  String get recordReviewClip;

  /// No description provided for @recordRetake.
  ///
  /// In en, this message translates to:
  /// **'Retake'**
  String get recordRetake;

  /// No description provided for @recordNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get recordNext;

  /// No description provided for @recordGuidelinesTitle.
  ///
  /// In en, this message translates to:
  /// **'Recording Guidelines'**
  String get recordGuidelinesTitle;

  /// No description provided for @recordGuideline1.
  ///
  /// In en, this message translates to:
  /// **'Camera 3–5 m away, at hip height'**
  String get recordGuideline1;

  /// No description provided for @recordGuideline2.
  ///
  /// In en, this message translates to:
  /// **'Keep the full body inside the frame'**
  String get recordGuideline2;

  /// No description provided for @recordGuideline3.
  ///
  /// In en, this message translates to:
  /// **'Record 10–30 seconds at a steady running pace'**
  String get recordGuideline3;

  /// No description provided for @recordGuidelinesDontShow.
  ///
  /// In en, this message translates to:
  /// **'Don\'t show this again'**
  String get recordGuidelinesDontShow;

  /// No description provided for @recordGuidelinesGotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get recordGuidelinesGotIt;

  /// No description provided for @recordCameraUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No camera is available on this device.'**
  String get recordCameraUnavailable;

  /// No description provided for @recordCameraAccessFailed.
  ///
  /// In en, this message translates to:
  /// **'The camera could not be accessed. Check camera permission and try again.'**
  String get recordCameraAccessFailed;

  /// No description provided for @recordRecordingTooShort.
  ///
  /// In en, this message translates to:
  /// **'Recording was under 10 seconds and has been discarded. Please record again.'**
  String get recordRecordingTooShort;

  /// No description provided for @recordRecordingFailed.
  ///
  /// In en, this message translates to:
  /// **'Recording failed. Please try again.'**
  String get recordRecordingFailed;

  /// No description provided for @uploadTitle.
  ///
  /// In en, this message translates to:
  /// **'Upload Video'**
  String get uploadTitle;

  /// No description provided for @uploadTapToSelect.
  ///
  /// In en, this message translates to:
  /// **'Tap to select a video'**
  String get uploadTapToSelect;

  /// No description provided for @uploadDragDrop.
  ///
  /// In en, this message translates to:
  /// **'or drag and drop a file here'**
  String get uploadDragDrop;

  /// No description provided for @uploadFileSpec.
  ///
  /// In en, this message translates to:
  /// **'MP4 or MOV · up to 200 MB · trim to 10–30 sec next'**
  String get uploadFileSpec;

  /// No description provided for @uploadDurationTooShort.
  ///
  /// In en, this message translates to:
  /// **'The source video must be at least 10 seconds long.'**
  String get uploadDurationTooShort;

  /// No description provided for @uploadDurationUnreadable.
  ///
  /// In en, this message translates to:
  /// **'Unable to read the video length. Make sure the file can be played and is at least 10 seconds long.'**
  String get uploadDurationUnreadable;

  /// No description provided for @uploadSelectionCancelled.
  ///
  /// In en, this message translates to:
  /// **'Video selection was cancelled.'**
  String get uploadSelectionCancelled;

  /// No description provided for @uploadNoFileSelected.
  ///
  /// In en, this message translates to:
  /// **'No video was selected. Choose a video that is at least 10 seconds long.'**
  String get uploadNoFileSelected;

  /// No description provided for @uploadPickerUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The video picker could not be opened. Check file access permission and try again.'**
  String get uploadPickerUnavailable;

  /// No description provided for @uploadSelectionUnreadable.
  ///
  /// In en, this message translates to:
  /// **'The selected video could not be read. Choose an MP4 or MOV file and try again.'**
  String get uploadSelectionUnreadable;

  /// No description provided for @uploadReadingVideo.
  ///
  /// In en, this message translates to:
  /// **'Reading video information…'**
  String get uploadReadingVideo;

  /// No description provided for @uploadVideoReady.
  ///
  /// In en, this message translates to:
  /// **'The video is ready to trim.'**
  String get uploadVideoReady;

  /// No description provided for @uploadAutoDetected.
  ///
  /// In en, this message translates to:
  /// **'Camera angle'**
  String get uploadAutoDetected;

  /// No description provided for @uploadGuidelinesTitle.
  ///
  /// In en, this message translates to:
  /// **'Filming Guidelines'**
  String get uploadGuidelinesTitle;

  /// No description provided for @uploadGuidelinesIntro.
  ///
  /// In en, this message translates to:
  /// **'Please make sure your video follows these guidelines before uploading:'**
  String get uploadGuidelinesIntro;

  /// No description provided for @uploadGuideline1.
  ///
  /// In en, this message translates to:
  /// **'Posterior or side angle — camera stays still'**
  String get uploadGuideline1;

  /// No description provided for @uploadGuideline2.
  ///
  /// In en, this message translates to:
  /// **'Full body visible for the entire clip'**
  String get uploadGuideline2;

  /// No description provided for @uploadGuideline3.
  ///
  /// In en, this message translates to:
  /// **'Camera positioned 3–5 m away, steady running pace'**
  String get uploadGuideline3;

  /// No description provided for @uploadStartAnalysis.
  ///
  /// In en, this message translates to:
  /// **'Continue to Trim'**
  String get uploadStartAnalysis;

  /// No description provided for @trimTitle.
  ///
  /// In en, this message translates to:
  /// **'Select Clip'**
  String get trimTitle;

  /// No description provided for @trimInstructions.
  ///
  /// In en, this message translates to:
  /// **'Drag the handles to pick the 10–30 second clip that best shows your running form.'**
  String get trimInstructions;

  /// No description provided for @trimSelectedLength.
  ///
  /// In en, this message translates to:
  /// **'Selected: '**
  String get trimSelectedLength;

  /// No description provided for @trimConfirm.
  ///
  /// In en, this message translates to:
  /// **'Use This Clip'**
  String get trimConfirm;

  /// No description provided for @analyzingRingLabel.
  ///
  /// In en, this message translates to:
  /// **'Analyzing'**
  String get analyzingRingLabel;

  /// No description provided for @analyzingStep0.
  ///
  /// In en, this message translates to:
  /// **'Uploading video'**
  String get analyzingStep0;

  /// No description provided for @analyzingStep1.
  ///
  /// In en, this message translates to:
  /// **'Detecting pose landmarks'**
  String get analyzingStep1;

  /// No description provided for @analyzingStep2.
  ///
  /// In en, this message translates to:
  /// **'Calculating biomechanics'**
  String get analyzingStep2;

  /// No description provided for @analyzingStep3.
  ///
  /// In en, this message translates to:
  /// **'Generating AI feedback'**
  String get analyzingStep3;

  /// No description provided for @analyzingViewResults.
  ///
  /// In en, this message translates to:
  /// **'View Results'**
  String get analyzingViewResults;

  /// No description provided for @analyzingTitle.
  ///
  /// In en, this message translates to:
  /// **'Analyzing Your Run'**
  String get analyzingTitle;

  /// No description provided for @analyzingTitleComplete.
  ///
  /// In en, this message translates to:
  /// **'Analysis Complete'**
  String get analyzingTitleComplete;

  /// No description provided for @analyzingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'This usually takes about 15 seconds.<br>Keep the app open.'**
  String get analyzingSubtitle;

  /// No description provided for @analyzingSubtitleComplete.
  ///
  /// In en, this message translates to:
  /// **'Your results are ready to view.'**
  String get analyzingSubtitleComplete;

  /// No description provided for @analyzingSelectCameraAngle.
  ///
  /// In en, this message translates to:
  /// **'Select camera angle'**
  String get analyzingSelectCameraAngle;

  /// No description provided for @analyzingSelectCameraAngleHint.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t determine the view reliably. Choose the angle shown in the video to continue.'**
  String get analyzingSelectCameraAngleHint;

  /// No description provided for @resultTitle.
  ///
  /// In en, this message translates to:
  /// **'Analysis Result'**
  String get resultTitle;

  /// No description provided for @resultExportPdf.
  ///
  /// In en, this message translates to:
  /// **'Export PDF Result'**
  String get resultExportPdf;

  /// No description provided for @resultRunningScore.
  ///
  /// In en, this message translates to:
  /// **'Form Reference Score'**
  String get resultRunningScore;

  /// No description provided for @resultOutOf100.
  ///
  /// In en, this message translates to:
  /// **'out of 100'**
  String get resultOutOf100;

  /// No description provided for @resultNotScored.
  ///
  /// In en, this message translates to:
  /// **'Not scored'**
  String get resultNotScored;

  /// No description provided for @resultScoreCoverage.
  ///
  /// In en, this message translates to:
  /// **'Score coverage'**
  String get resultScoreCoverage;

  /// No description provided for @resultMeasurementOnly.
  ///
  /// In en, this message translates to:
  /// **'Measurements only · scoring is not enabled'**
  String get resultMeasurementOnly;

  /// No description provided for @resultScoreUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Form score unavailable · review measurements and capture quality'**
  String get resultScoreUnavailable;

  /// No description provided for @resultAlgorithmOutput.
  ///
  /// In en, this message translates to:
  /// **'Algorithm Output'**
  String get resultAlgorithmOutput;

  /// No description provided for @resultMeasurementAssessment.
  ///
  /// In en, this message translates to:
  /// **'Result Interpretation'**
  String get resultMeasurementAssessment;

  /// No description provided for @resultAssessmentUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No assessment is available for this record.'**
  String get resultAssessmentUnavailable;

  /// No description provided for @resultConfidence.
  ///
  /// In en, this message translates to:
  /// **'Confidence'**
  String get resultConfidence;

  /// No description provided for @resultAlgorithmVersion.
  ///
  /// In en, this message translates to:
  /// **'Algorithm Version'**
  String get resultAlgorithmVersion;

  /// No description provided for @resultWarnings.
  ///
  /// In en, this message translates to:
  /// **'Warnings'**
  String get resultWarnings;

  /// No description provided for @resultPerformanceMetrics.
  ///
  /// In en, this message translates to:
  /// **'Performance Metrics'**
  String get resultPerformanceMetrics;

  /// No description provided for @resultAiSuggestion.
  ///
  /// In en, this message translates to:
  /// **'AI Suggestion'**
  String get resultAiSuggestion;

  /// No description provided for @resultSystemSuggestion.
  ///
  /// In en, this message translates to:
  /// **'System Suggestion'**
  String get resultSystemSuggestion;

  /// No description provided for @resultRecommendedVideos.
  ///
  /// In en, this message translates to:
  /// **'Recommended Videos'**
  String get resultRecommendedVideos;

  /// No description provided for @resultAnalysisVideoTitle.
  ///
  /// In en, this message translates to:
  /// **'Your Analysis Video'**
  String get resultAnalysisVideoTitle;

  /// No description provided for @resultAnalysisVideoLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading your analysis video…'**
  String get resultAnalysisVideoLoading;

  /// No description provided for @resultAnalysisVideoUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Analysis video is unavailable.'**
  String get resultAnalysisVideoUnavailable;

  /// No description provided for @resultAnalysisVideoPlaybackFailed.
  ///
  /// In en, this message translates to:
  /// **'The video could not be loaded or played.'**
  String get resultAnalysisVideoPlaybackFailed;

  /// No description provided for @resultImprovementVideoLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Video failed to load. Please try again later.'**
  String get resultImprovementVideoLoadFailed;

  /// No description provided for @resultAnalysisVideoRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get resultAnalysisVideoRetry;

  /// No description provided for @resultAnalysisVideoStatusUnknown.
  ///
  /// In en, this message translates to:
  /// **'The video status could not be confirmed. Refresh and try again.'**
  String get resultAnalysisVideoStatusUnknown;

  /// No description provided for @resultAnalysisVideoExpired.
  ///
  /// In en, this message translates to:
  /// **'This analysis video was automatically deleted after 24 hours.'**
  String get resultAnalysisVideoExpired;

  /// No description provided for @resultAnalysisVideoExpiresAt.
  ///
  /// In en, this message translates to:
  /// **'This analysis video will be automatically deleted on {time}.'**
  String resultAnalysisVideoExpiresAt(String time);

  /// No description provided for @resultTipBanner.
  ///
  /// In en, this message translates to:
  /// **'Consistent adjustments will make your running more efficient and reduce injury risk over time.'**
  String get resultTipBanner;

  /// No description provided for @resultYourValue.
  ///
  /// In en, this message translates to:
  /// **'Your Value'**
  String get resultYourValue;

  /// No description provided for @resultNormalRange.
  ///
  /// In en, this message translates to:
  /// **'Normal Range'**
  String get resultNormalRange;

  /// No description provided for @resultReviewLines.
  ///
  /// In en, this message translates to:
  /// **'Reference / Review Lines'**
  String get resultReviewLines;

  /// No description provided for @resultWhatItMeans.
  ///
  /// In en, this message translates to:
  /// **'What it means'**
  String get resultWhatItMeans;

  /// No description provided for @resultDisclaimer.
  ///
  /// In en, this message translates to:
  /// **'The suggestions in this app are for running-form education and performance feedback only, and are not a medical diagnosis. A single running-form metric cannot independently predict injury. If you have pain, a recent injury, are post-surgery, or have a neuromuscular condition, please seek evaluation from a qualified medical or physical therapy professional.'**
  String get resultDisclaimer;

  /// No description provided for @resultVideoStrideTitle.
  ///
  /// In en, this message translates to:
  /// **'Improve Stride Length'**
  String get resultVideoStrideTitle;

  /// No description provided for @resultVideoStrideSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Find your optimal step length'**
  String get resultVideoStrideSubtitle;

  /// No description provided for @resultVideoKneeTitle.
  ///
  /// In en, this message translates to:
  /// **'Increase Knee Flexion'**
  String get resultVideoKneeTitle;

  /// No description provided for @resultVideoKneeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Better shock absorption and stability'**
  String get resultVideoKneeSubtitle;

  /// No description provided for @resultInterpretationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'{assessment}. {reference}'**
  String resultInterpretationUnavailable(Object assessment, Object reference);

  /// No description provided for @resultInterpretationAvailable.
  ///
  /// In en, this message translates to:
  /// **'This result is {value}. {assessment}. {reference}'**
  String resultInterpretationAvailable(
    Object assessment,
    Object reference,
    Object value,
  );

  /// No description provided for @resultMetricDescription.
  ///
  /// In en, this message translates to:
  /// **'This measurement is calculated from usable pose landmarks in the selected video segment. Review it with the confidence value, warning messages, and analysis video.'**
  String get resultMetricDescription;

  /// No description provided for @resultMetricGoodTip.
  ///
  /// In en, this message translates to:
  /// **'Keep the same recording setup and review this pattern across repeated sessions.'**
  String get resultMetricGoodTip;

  /// No description provided for @resultMetricReviewTip.
  ///
  /// In en, this message translates to:
  /// **'Review the analysis video and repeat the recording before drawing a conclusion from one session.'**
  String get resultMetricReviewTip;

  /// No description provided for @resultSideFallbackReport.
  ///
  /// In en, this message translates to:
  /// **'Five side-view measurements are available. A provisional product-reference form score appears only when enough weighted data is available.'**
  String get resultSideFallbackReport;

  /// No description provided for @resultPosteriorFallbackReport.
  ///
  /// In en, this message translates to:
  /// **'Review the left–right stance pelvic-drop difference and 2D trunk-rotation asymmetry across repeated recordings.'**
  String get resultPosteriorFallbackReport;

  /// No description provided for @trendInterpretationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'{assessment}. {reference}'**
  String trendInterpretationUnavailable(Object assessment, Object reference);

  /// No description provided for @trendInterpretationAvailable.
  ///
  /// In en, this message translates to:
  /// **'The average is {value}. {assessment}. {reference}'**
  String trendInterpretationAvailable(
    Object assessment,
    Object reference,
    Object value,
  );

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsRecordingPrefs.
  ///
  /// In en, this message translates to:
  /// **'Recording Preferences'**
  String get settingsRecordingPrefs;

  /// No description provided for @settingsDefaultAngle.
  ///
  /// In en, this message translates to:
  /// **'Default Camera Angle'**
  String get settingsDefaultAngle;

  /// No description provided for @settingsDefaultAngleHint.
  ///
  /// In en, this message translates to:
  /// **'Pre-selected on the Record screen'**
  String get settingsDefaultAngleHint;

  /// No description provided for @settingsDefaultRatio.
  ///
  /// In en, this message translates to:
  /// **'Default Recording Ratio'**
  String get settingsDefaultRatio;

  /// No description provided for @settingsNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get settingsNotifications;

  /// No description provided for @settingsAnalysisComplete.
  ///
  /// In en, this message translates to:
  /// **'Analysis Complete'**
  String get settingsAnalysisComplete;

  /// No description provided for @settingsAnalysisCompleteHint.
  ///
  /// In en, this message translates to:
  /// **'Notify me when a result is ready'**
  String get settingsAnalysisCompleteHint;

  /// No description provided for @settingsAppPrefs.
  ///
  /// In en, this message translates to:
  /// **'App Preferences'**
  String get settingsAppPrefs;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsLanguageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get settingsLanguageEnglish;

  /// No description provided for @settingsLanguageChinese.
  ///
  /// In en, this message translates to:
  /// **'繁體中文'**
  String get settingsLanguageChinese;

  /// No description provided for @settingsDarkMode.
  ///
  /// In en, this message translates to:
  /// **'Dark Mode'**
  String get settingsDarkMode;

  /// No description provided for @settingsNavBar.
  ///
  /// In en, this message translates to:
  /// **'Navigation Bar'**
  String get settingsNavBar;

  /// No description provided for @settingsNavCustomize.
  ///
  /// In en, this message translates to:
  /// **'Quick Action Buttons'**
  String get settingsNavCustomize;

  /// No description provided for @settingsNavCustomizeHint.
  ///
  /// In en, this message translates to:
  /// **'Choose 3 shortcuts for the bottom nav'**
  String get settingsNavCustomizeHint;

  /// No description provided for @settingsNavOrderLabel.
  ///
  /// In en, this message translates to:
  /// **'Order (left to right)'**
  String get settingsNavOrderLabel;

  /// No description provided for @settingsSupportAbout.
  ///
  /// In en, this message translates to:
  /// **'Support &amp; About'**
  String get settingsSupportAbout;

  /// No description provided for @settingsContactSupport.
  ///
  /// In en, this message translates to:
  /// **'Contact Support'**
  String get settingsContactSupport;

  /// No description provided for @settingsTerms.
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get settingsTerms;

  /// No description provided for @settingsPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get settingsPrivacy;

  /// No description provided for @settingsAppVersion.
  ///
  /// In en, this message translates to:
  /// **'App Version'**
  String get settingsAppVersion;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// No description provided for @profileTapToChange.
  ///
  /// In en, this message translates to:
  /// **'Tap to change photo'**
  String get profileTapToChange;

  /// No description provided for @profileName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get profileName;

  /// No description provided for @profileEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get profileEmail;

  /// No description provided for @profileSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get profileSaveChanges;

  /// No description provided for @historyScoreTrend.
  ///
  /// In en, this message translates to:
  /// **'Form Reference Score Trend'**
  String get historyScoreTrend;

  /// No description provided for @historyAllSessions.
  ///
  /// In en, this message translates to:
  /// **'All Sessions'**
  String get historyAllSessions;

  /// No description provided for @historyAllTime.
  ///
  /// In en, this message translates to:
  /// **'All Time'**
  String get historyAllTime;

  /// No description provided for @historyLast30.
  ///
  /// In en, this message translates to:
  /// **'Last 30 Days'**
  String get historyLast30;

  /// No description provided for @historyLast90.
  ///
  /// In en, this message translates to:
  /// **'Last 90 Days'**
  String get historyLast90;

  /// No description provided for @historyNoMatch.
  ///
  /// In en, this message translates to:
  /// **'No sessions match these filters.'**
  String get historyNoMatch;

  /// No description provided for @historySyncError.
  ///
  /// In en, this message translates to:
  /// **'History could not be refreshed. Existing data was kept.'**
  String get historySyncError;

  /// No description provided for @historySideView.
  ///
  /// In en, this message translates to:
  /// **'Side View'**
  String get historySideView;

  /// No description provided for @historyPosteriorView.
  ///
  /// In en, this message translates to:
  /// **'Posterior View'**
  String get historyPosteriorView;

  /// No description provided for @trendsLeft.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get trendsLeft;

  /// No description provided for @trendsRight.
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get trendsRight;

  /// No description provided for @trendsNoData.
  ///
  /// In en, this message translates to:
  /// **'No sessions in this view yet.'**
  String get trendsNoData;

  /// No description provided for @trendsAverage.
  ///
  /// In en, this message translates to:
  /// **'Average'**
  String get trendsAverage;

  /// No description provided for @trendsSamples.
  ///
  /// In en, this message translates to:
  /// **'samples'**
  String get trendsSamples;

  /// No description provided for @trendsLoadError.
  ///
  /// In en, this message translates to:
  /// **'Trend summary could not be loaded.'**
  String get trendsLoadError;

  /// No description provided for @helpUserGuide.
  ///
  /// In en, this message translates to:
  /// **'User Guide'**
  String get helpUserGuide;

  /// No description provided for @helpAiAssistant.
  ///
  /// In en, this message translates to:
  /// **'AI Assistant'**
  String get helpAiAssistant;

  /// No description provided for @helpExplainLastSession.
  ///
  /// In en, this message translates to:
  /// **'Explain my last session'**
  String get helpExplainLastSession;

  /// No description provided for @helpAskPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Ask a question...'**
  String get helpAskPlaceholder;

  /// No description provided for @helpAskAboutSession.
  ///
  /// In en, this message translates to:
  /// **'Ask About a Session'**
  String get helpAskAboutSession;

  /// No description provided for @helpChatWelcome.
  ///
  /// In en, this message translates to:
  /// **'Hi! I\'m your Running Form Coach assistant. Ask me about recording, your results, or the app.'**
  String get helpChatWelcome;

  /// No description provided for @helpChatPending.
  ///
  /// In en, this message translates to:
  /// **'Getting the AI response…'**
  String get helpChatPending;

  /// No description provided for @helpSessionNotScored.
  ///
  /// In en, this message translates to:
  /// **'this session is not scored'**
  String get helpSessionNotScored;

  /// No description provided for @helpSessionScore.
  ///
  /// In en, this message translates to:
  /// **'score: {score}'**
  String helpSessionScore(Object score);

  /// No description provided for @helpSessionPrompt.
  ///
  /// In en, this message translates to:
  /// **'Please explain my {direction} running-form session from {date} ({scoreContext}).'**
  String helpSessionPrompt(Object date, Object direction, Object scoreContext);

  /// No description provided for @helpScoreQuestion.
  ///
  /// In en, this message translates to:
  /// **'How is my score calculated?'**
  String get helpScoreQuestion;

  /// No description provided for @helpScorePrompt.
  ///
  /// In en, this message translates to:
  /// **'How is my Running Score calculated?'**
  String get helpScorePrompt;

  /// No description provided for @helpAngleQuestion.
  ///
  /// In en, this message translates to:
  /// **'Which angle should I use?'**
  String get helpAngleQuestion;

  /// No description provided for @helpAnglePrompt.
  ///
  /// In en, this message translates to:
  /// **'Which angle should I record?'**
  String get helpAnglePrompt;

  /// No description provided for @helpUploadQuestion.
  ///
  /// In en, this message translates to:
  /// **'Video won\'t upload'**
  String get helpUploadQuestion;

  /// No description provided for @helpUploadPrompt.
  ///
  /// In en, this message translates to:
  /// **'My video will not upload.'**
  String get helpUploadPrompt;

  /// No description provided for @faqGettingStarted.
  ///
  /// In en, this message translates to:
  /// **'Getting Started'**
  String get faqGettingStarted;

  /// No description provided for @faqRecordingTips.
  ///
  /// In en, this message translates to:
  /// **'Recording Tips'**
  String get faqRecordingTips;

  /// No description provided for @faqUnderstandingResults.
  ///
  /// In en, this message translates to:
  /// **'Understanding Your Results'**
  String get faqUnderstandingResults;

  /// No description provided for @faqTroubleshooting.
  ///
  /// In en, this message translates to:
  /// **'Troubleshooting'**
  String get faqTroubleshooting;

  /// No description provided for @faqAppPurposeQuestion.
  ///
  /// In en, this message translates to:
  /// **'What does this app do?'**
  String get faqAppPurposeQuestion;

  /// No description provided for @faqAppPurposeAnswer.
  ///
  /// In en, this message translates to:
  /// **'Running Form Coach analyzes running-form measurements from a short video. Side View may provide a provisional product-reference form score when enough data is available; it is not a medical, fitness, speed, or performance rating.'**
  String get faqAppPurposeAnswer;

  /// No description provided for @faqAngleQuestion.
  ///
  /// In en, this message translates to:
  /// **'Which angle should I record from?'**
  String get faqAngleQuestion;

  /// No description provided for @faqAngleAnswer.
  ///
  /// In en, this message translates to:
  /// **'Use Side View for Knee Flexion, Trunk Forward Lean Angle, Cadence, and Vertical Oscillation. Use Posterior View for the stance pelvic-drop difference and a 2D shoulder–pelvis diagonal asymmetry. The latter is not an anatomical rotation angle.'**
  String get faqAngleAnswer;

  /// No description provided for @faqEquipmentQuestion.
  ///
  /// In en, this message translates to:
  /// **'Do I need any equipment?'**
  String get faqEquipmentQuestion;

  /// No description provided for @faqEquipmentAnswer.
  ///
  /// In en, this message translates to:
  /// **'Use a phone or camera on a stand, or ask someone to help. No markers or sensors are needed. A stationary camera can also be used beside a treadmill.'**
  String get faqEquipmentAnswer;

  /// No description provided for @faqRecordQuestion.
  ///
  /// In en, this message translates to:
  /// **'How do I record a video in the app?'**
  String get faqRecordQuestion;

  /// No description provided for @faqRecordAnswer.
  ///
  /// In en, this message translates to:
  /// **'From Home, tap Start Recording. Choose a view, place the phone 3–5 m away at hip height with your full body in frame, and record 10–30 seconds. You can retake, save, or send the clip for analysis on the review screen.'**
  String get faqRecordAnswer;

  /// No description provided for @faqDistanceQuestion.
  ///
  /// In en, this message translates to:
  /// **'How far should the camera be?'**
  String get faqDistanceQuestion;

  /// No description provided for @faqDistanceAnswer.
  ///
  /// In en, this message translates to:
  /// **'Place it 3–5 meters (about 10–16 feet) away at hip height so your full body remains in frame.'**
  String get faqDistanceAnswer;

  /// No description provided for @faqClothingQuestion.
  ///
  /// In en, this message translates to:
  /// **'What should I wear?'**
  String get faqClothingQuestion;

  /// No description provided for @faqClothingAnswer.
  ///
  /// In en, this message translates to:
  /// **'Fitted clothing works best because loose clothing can make joint tracking less reliable.'**
  String get faqClothingAnswer;

  /// No description provided for @faqDurationQuestion.
  ///
  /// In en, this message translates to:
  /// **'How long should my clip be?'**
  String get faqDurationQuestion;

  /// No description provided for @faqDurationAnswer.
  ///
  /// In en, this message translates to:
  /// **'Record 10–30 seconds of steady running at your normal training pace.'**
  String get faqDurationAnswer;

  /// No description provided for @faqScoreQuestion.
  ///
  /// In en, this message translates to:
  /// **'Is an overall Running Score calculated?'**
  String get faqScoreQuestion;

  /// No description provided for @faqScoreAnswer.
  ///
  /// In en, this message translates to:
  /// **'Side View can provide a provisional product-reference form score when reportable weighted coverage reaches 85%. It is not a medical or injury-risk score.'**
  String get faqScoreAnswer;

  /// No description provided for @faqStatusQuestion.
  ///
  /// In en, this message translates to:
  /// **'What do the status tags mean?'**
  String get faqStatusQuestion;

  /// No description provided for @faqStatusAnswer.
  ///
  /// In en, this message translates to:
  /// **'Measured means the backend produced a value; it does not mean good or bad. Insufficient Data means there was not enough reliable evidence, so the app does not substitute zero.'**
  String get faqStatusAnswer;

  /// No description provided for @faqMetricsQuestion.
  ///
  /// In en, this message translates to:
  /// **'Why do I only see some metrics?'**
  String get faqMetricsQuestion;

  /// No description provided for @faqMetricsAnswer.
  ///
  /// In en, this message translates to:
  /// **'Side View shows five side measurements. Posterior View shows stance pelvic-drop difference and a 2D trunk-rotation asymmetry ratio.'**
  String get faqMetricsAnswer;

  /// No description provided for @faqPoseQuestion.
  ///
  /// In en, this message translates to:
  /// **'The app could not detect my pose.'**
  String get faqPoseQuestion;

  /// No description provided for @faqPoseAnswer.
  ///
  /// In en, this message translates to:
  /// **'Keep your full body in frame, use good lighting and contrasting clothing, and move the camera farther back if needed.'**
  String get faqPoseAnswer;

  /// No description provided for @faqUploadQuestion.
  ///
  /// In en, this message translates to:
  /// **'My video will not upload.'**
  String get faqUploadQuestion;

  /// No description provided for @faqUploadAnswer.
  ///
  /// In en, this message translates to:
  /// **'Use an MP4 or MOV file under 200 MB. If the connection is slow, try again on Wi-Fi.'**
  String get faqUploadAnswer;

  /// No description provided for @faqDeleteQuestion.
  ///
  /// In en, this message translates to:
  /// **'Can I delete a past session?'**
  String get faqDeleteQuestion;

  /// No description provided for @faqDeleteAnswer.
  ///
  /// In en, this message translates to:
  /// **'Not yet in the app. Contact support if a session needs to be removed.'**
  String get faqDeleteAnswer;

  /// No description provided for @tierGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get tierGood;

  /// No description provided for @tierFormScore.
  ///
  /// In en, this message translates to:
  /// **'Product reference'**
  String get tierFormScore;

  /// No description provided for @tierFair.
  ///
  /// In en, this message translates to:
  /// **'Fair'**
  String get tierFair;

  /// No description provided for @tierNeedsWork.
  ///
  /// In en, this message translates to:
  /// **'Needs Work'**
  String get tierNeedsWork;

  /// No description provided for @statusGood.
  ///
  /// In en, this message translates to:
  /// **'Good'**
  String get statusGood;

  /// No description provided for @statusMeasured.
  ///
  /// In en, this message translates to:
  /// **'Measured'**
  String get statusMeasured;

  /// No description provided for @statusModerate.
  ///
  /// In en, this message translates to:
  /// **'Moderate'**
  String get statusModerate;

  /// No description provided for @statusSlightlyHigh.
  ///
  /// In en, this message translates to:
  /// **'Slightly High'**
  String get statusSlightlyHigh;

  /// No description provided for @statusInsufficientData.
  ///
  /// In en, this message translates to:
  /// **'Insufficient Data'**
  String get statusInsufficientData;

  /// No description provided for @statusReference.
  ///
  /// In en, this message translates to:
  /// **'Reference'**
  String get statusReference;

  /// No description provided for @statusAttention.
  ///
  /// In en, this message translates to:
  /// **'Attention'**
  String get statusAttention;

  /// No description provided for @statusPriorityReview.
  ///
  /// In en, this message translates to:
  /// **'Priority Review'**
  String get statusPriorityReview;

  /// No description provided for @resultInsufficientTip.
  ///
  /// In en, this message translates to:
  /// **'There is not enough valid landmark data to interpret this metric. Record another clip with the full body clearly visible.'**
  String get resultInsufficientTip;

  /// No description provided for @resultMeasurementTip.
  ///
  /// In en, this message translates to:
  /// **'This measurement and any available form score come from the backend product-reference algorithm.'**
  String get resultMeasurementTip;

  /// No description provided for @captureAutoLabel.
  ///
  /// In en, this message translates to:
  /// **'Auto Detect'**
  String get captureAutoLabel;

  /// No description provided for @capturePosteriorLabel.
  ///
  /// In en, this message translates to:
  /// **'Posterior View'**
  String get capturePosteriorLabel;

  /// No description provided for @captureSideLeftLabel.
  ///
  /// In en, this message translates to:
  /// **'Side View — Left'**
  String get captureSideLeftLabel;

  /// No description provided for @captureSideRightLabel.
  ///
  /// In en, this message translates to:
  /// **'Side View — Right'**
  String get captureSideRightLabel;

  /// No description provided for @captureAutoSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Detect posterior or side direction from your clip'**
  String get captureAutoSubtitle;

  /// No description provided for @capturePosteriorSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pelvic tilt · Trunk rotation'**
  String get capturePosteriorSubtitle;

  /// No description provided for @captureSideLeftSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Runner faces the left edge of the image'**
  String get captureSideLeftSubtitle;

  /// No description provided for @captureSideRightSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Runner faces the right edge of the image'**
  String get captureSideRightSubtitle;

  /// No description provided for @captureNotSureInfo.
  ///
  /// In en, this message translates to:
  /// **'Not sure which to pick? Side View captures Knee Flexion and Cadence; Posterior View captures pelvic tilt and trunk rotation.'**
  String get captureNotSureInfo;

  /// No description provided for @captureStartAnalysis.
  ///
  /// In en, this message translates to:
  /// **'Start Running-Form Analysis'**
  String get captureStartAnalysis;

  /// No description provided for @captureRecordVideo.
  ///
  /// In en, this message translates to:
  /// **'Record Video'**
  String get captureRecordVideo;

  /// No description provided for @captureRecordVideoSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Use the camera to record a 10–30 second video'**
  String get captureRecordVideoSubtitle;

  /// No description provided for @captureUploadVideo.
  ///
  /// In en, this message translates to:
  /// **'Upload Video'**
  String get captureUploadVideo;

  /// No description provided for @captureUploadVideoSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose an existing 10–30 second video'**
  String get captureUploadVideoSubtitle;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorGeneric;

  /// No description provided for @errorAnalysisVideoMissing.
  ///
  /// In en, this message translates to:
  /// **'The video is no longer available. Select or record it again.'**
  String get errorAnalysisVideoMissing;

  /// No description provided for @errorAnalysisFailed.
  ///
  /// In en, this message translates to:
  /// **'The video could not be analyzed. Please try again.'**
  String get errorAnalysisFailed;

  /// No description provided for @errorNetworkUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unable to connect. Check your network and try again.'**
  String get errorNetworkUnavailable;

  /// No description provided for @errorBackendUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The Running Form Coach service is temporarily unavailable.'**
  String get errorBackendUnavailable;

  /// No description provided for @errorConnectionInterrupted.
  ///
  /// In en, this message translates to:
  /// **'The connection was interrupted. Please try again.'**
  String get errorConnectionInterrupted;

  /// No description provided for @errorUploadInterrupted.
  ///
  /// In en, this message translates to:
  /// **'The video upload was interrupted. Please try again.'**
  String get errorUploadInterrupted;

  /// No description provided for @errorAnalysisTimeout.
  ///
  /// In en, this message translates to:
  /// **'Analysis took too long. Check your connection and try again.'**
  String get errorAnalysisTimeout;

  /// No description provided for @errorInvalidResponse.
  ///
  /// In en, this message translates to:
  /// **'The service returned an unexpected response. Please try again.'**
  String get errorInvalidResponse;

  /// No description provided for @errorHistoryFailed.
  ///
  /// In en, this message translates to:
  /// **'History could not be loaded. Please try again.'**
  String get errorHistoryFailed;

  /// No description provided for @errorHistoryTimeout.
  ///
  /// In en, this message translates to:
  /// **'Loading history took too long. Please try again.'**
  String get errorHistoryTimeout;

  /// No description provided for @errorInvalidHistoryResponse.
  ///
  /// In en, this message translates to:
  /// **'History data is temporarily unavailable.'**
  String get errorInvalidHistoryResponse;

  /// No description provided for @errorTrendsFailed.
  ///
  /// In en, this message translates to:
  /// **'Trends could not be loaded. Please try again.'**
  String get errorTrendsFailed;

  /// No description provided for @errorTrendsTimeout.
  ///
  /// In en, this message translates to:
  /// **'Loading trends took too long. Please try again.'**
  String get errorTrendsTimeout;

  /// No description provided for @errorInvalidTrendsResponse.
  ///
  /// In en, this message translates to:
  /// **'Trend data is temporarily unavailable.'**
  String get errorInvalidTrendsResponse;

  /// No description provided for @errorChatFailed.
  ///
  /// In en, this message translates to:
  /// **'AI support is temporarily unavailable. Please try again.'**
  String get errorChatFailed;

  /// No description provided for @errorChatTimeout.
  ///
  /// In en, this message translates to:
  /// **'AI support is responding slowly. Please try again.'**
  String get errorChatTimeout;

  /// No description provided for @errorAnalysisUserIdRequired.
  ///
  /// In en, this message translates to:
  /// **'The app installation ID is unavailable. Restart the app and try again.'**
  String get errorAnalysisUserIdRequired;

  /// No description provided for @errorAnalysisVideoRequired.
  ///
  /// In en, this message translates to:
  /// **'Select or record a video before analysis.'**
  String get errorAnalysisVideoRequired;

  /// No description provided for @errorAnalysisInvalidView.
  ///
  /// In en, this message translates to:
  /// **'The camera view \"{view}\" is not supported.'**
  String errorAnalysisInvalidView(String view);

  /// No description provided for @errorAnalysisInvalidFacing.
  ///
  /// In en, this message translates to:
  /// **'Select whether the runner faces left or right.'**
  String get errorAnalysisInvalidFacing;

  /// No description provided for @errorAnalysisInvalidInput.
  ///
  /// In en, this message translates to:
  /// **'The selected video or trim window is invalid.'**
  String get errorAnalysisInvalidInput;

  /// No description provided for @errorAnalysisServiceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Analysis is temporarily unavailable. Please try again.'**
  String get errorAnalysisServiceUnavailable;

  /// No description provided for @errorAnalysisVideoNotFound.
  ///
  /// In en, this message translates to:
  /// **'This analysis video could not be found.'**
  String get errorAnalysisVideoNotFound;

  /// No description provided for @errorAnalysisVideoExpired.
  ///
  /// In en, this message translates to:
  /// **'This analysis video has expired.'**
  String get errorAnalysisVideoExpired;

  /// No description provided for @errorAnalysisVideoUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This analysis video is currently unavailable.'**
  String get errorAnalysisVideoUnavailable;

  /// No description provided for @errorPdfFailed.
  ///
  /// In en, this message translates to:
  /// **'The PDF could not be created. Please try again.'**
  String get errorPdfFailed;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+country codes are specified.
  switch (locale.languageCode) {
    case 'zh':
      {
        switch (locale.countryCode) {
          case 'TW':
            return AppLocalizationsZhTw();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
