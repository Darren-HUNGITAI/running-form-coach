// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get navHome => 'Home';

  @override
  String get navTrends => 'Trends';

  @override
  String get navUpload => 'Upload';

  @override
  String get navHistory => 'History';

  @override
  String get navHelp => 'Help';

  @override
  String get navSettings => 'Settings';

  @override
  String get commonContinue => 'Continue';

  @override
  String get commonSave => 'Save';

  @override
  String get commonSaved => 'Saved';

  @override
  String get commonChange => 'Change';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonViewAll => 'View All';

  @override
  String get commonAll => 'All';

  @override
  String get commonComingSoon => 'Content coming soon';

  @override
  String get commonDone => 'Done';

  @override
  String get commonBack => 'Back';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonLocalizedContentUnavailable =>
      'Localized content is temporarily unavailable.';

  @override
  String get homeTagline => 'Smart Running Form Correction';

  @override
  @override
  String get homeWelcomeBack => 'Welcome back';

  @override
  String get homeGreetingPrefix => 'Good morning,';

  @override
  String get homeLastScore => 'Latest Form Reference Score';

  @override
  String get homeQuickActions => 'Quick Actions';

  @override
  String get homeStartRecording => 'Start Recording';

  @override
  String get homeUploadVideo => 'Upload Video';

  @override
  String get homeHelpCenter => 'Help Center';

  @override
  String get homeRecentSessions => 'Recent Sessions';

  @override
  String get homeSeeAll => 'See all';

  @override
  String get homeLastAnalyzed => 'Last analyzed: ';

  @override
  String get homeNoAnalysisSummary =>
      'Your latest measurements will appear here after your first running-form analysis.';

  @override
  String get homePosteriorSummary =>
      'Review trunk-rotation asymmetry and the left–right stance pelvic-drop difference in this session.';

  @override
  String get homeSideSummary =>
      'This side-view session contains five backend measurements and a provisional product-reference form score when enough data is available.';

  @override
  String get recordStep1of2 => 'Step 1 of 2';

  @override
  String get recordChooseAngle => 'Choose Camera Angle';

  @override
  String get recordChoosePosition =>
      'Choose the camera position for this session.';

  @override
  String get recordAngleHint =>
      'Not sure which to pick? <span class=\"font-semibold text-[var(--ink)]\">Side View</span> captures Knee Flexion and Cadence; <span class=\"font-semibold text-[var(--ink)]\">Posterior View</span> captures stance pelvic-drop difference and trunk rotation asymmetry.';

  @override
  String get recordReviewClip =>
      'Review your clip — retake, save it for later, or send it straight to analysis.';

  @override
  String get recordRetake => 'Retake';

  @override
  String get recordNext => 'Next';

  @override
  String get recordGuidelinesTitle => 'Recording Guidelines';

  @override
  String get recordGuideline1 => 'Camera 3–5 m away, at hip height';

  @override
  String get recordGuideline2 => 'Keep the full body inside the frame';

  @override
  String get recordGuideline3 =>
      'Record 10–30 seconds at a steady running pace';

  @override
  String get recordGuidelinesDontShow => 'Don\'t show this again';

  @override
  String get recordGuidelinesGotIt => 'Got it';

  @override
  String get recordCameraUnavailable =>
      'No camera is available on this device.';

  @override
  String get recordCameraAccessFailed =>
      'The camera could not be accessed. Check camera permission and try again.';

  @override
  String get recordRecordingTooShort =>
      'Recording was under 10 seconds and has been discarded. Please record again.';

  @override
  String get recordRecordingFailed => 'Recording failed. Please try again.';

  @override
  String get uploadTitle => 'Upload Video';

  @override
  String get uploadTapToSelect => 'Tap to select a video';

  @override
  String get uploadDragDrop => 'or drag and drop a file here';

  @override
  String get uploadFileSpec =>
      'MP4 or MOV · up to 200 MB · trim to 10–30 sec next';

  @override
  String get uploadDurationTooShort =>
      'The source video must be at least 10 seconds long.';

  @override
  String get uploadDurationUnreadable =>
      'Unable to read the video length. Make sure the file can be played and is at least 10 seconds long.';

  @override
  String get uploadSelectionCancelled => 'Video selection was cancelled.';

  @override
  String get uploadNoFileSelected =>
      'No video was selected. Choose a video that is at least 10 seconds long.';

  @override
  String get uploadPickerUnavailable =>
      'The video picker could not be opened. Check file access permission and try again.';

  @override
  String get uploadSelectionUnreadable =>
      'The selected video could not be read. Choose an MP4 or MOV file and try again.';

  @override
  String get uploadReadingVideo => 'Reading video information…';

  @override
  String get uploadVideoReady => 'The video is ready to trim.';

  @override
  String get uploadAutoDetected => 'Camera angle';

  @override
  String get uploadGuidelinesTitle => 'Filming Guidelines';

  @override
  String get uploadGuidelinesIntro =>
      'Please make sure your video follows these guidelines before uploading:';

  @override
  String get uploadGuideline1 => 'Posterior or side angle — camera stays still';

  @override
  String get uploadGuideline2 => 'Full body visible for the entire clip';

  @override
  String get uploadGuideline3 =>
      'Camera positioned 3–5 m away, steady running pace';

  @override
  String get uploadStartAnalysis => 'Continue to Trim';

  @override
  String get trimTitle => 'Select Clip';

  @override
  String get trimInstructions =>
      'Drag the handles to pick the 10–30 second clip that best shows your running form.';

  @override
  String get trimSelectedLength => 'Selected: ';

  @override
  String get trimConfirm => 'Use This Clip';

  @override
  String get analyzingRingLabel => 'Analyzing';

  @override
  String get analyzingStep0 => 'Uploading video';

  @override
  String get analyzingStep1 => 'Detecting pose landmarks';

  @override
  String get analyzingStep2 => 'Calculating biomechanics';

  @override
  String get analyzingStep3 => 'Generating AI feedback';

  @override
  String get analyzingViewResults => 'View Results';

  @override
  String get analyzingTitle => 'Analyzing Your Run';

  @override
  String get analyzingTitleComplete => 'Analysis Complete';

  @override
  String get analyzingSubtitle =>
      'This usually takes about 15 seconds.<br>Keep the app open.';

  @override
  String get analyzingSubtitleComplete => 'Your results are ready to view.';

  @override
  String get analyzingSelectCameraAngle => 'Select camera angle';

  @override
  String get analyzingSelectCameraAngleHint =>
      'We couldn\'t determine the view reliably. Choose the angle shown in the video to continue.';

  @override
  String get resultTitle => 'Analysis Result';

  @override
  String get resultExportPdf => 'Export PDF Result';

  @override
  String get resultRunningScore => 'Form Reference Score';

  @override
  String get resultOutOf100 => 'out of 100';

  @override
  String get resultNotScored => 'Not scored';

  @override
  String get resultScoreCoverage => 'Score coverage';

  @override
  String get resultMeasurementOnly =>
      'Measurements only · scoring is not enabled';

  @override
  String get resultScoreUnavailable =>
      'Form score unavailable · review measurements and capture quality';

  @override
  String get resultAlgorithmOutput => 'Algorithm Output';

  @override
  String get resultMeasurementAssessment => 'Result Interpretation';

  @override
  String get resultAssessmentUnavailable =>
      'No assessment is available for this record.';

  @override
  String get resultConfidence => 'Confidence';

  @override
  String get resultAlgorithmVersion => 'Algorithm Version';

  @override
  String get resultWarnings => 'Warnings';

  @override
  String get resultPerformanceMetrics => 'Performance Metrics';

  @override
  String get resultAiSuggestion => 'AI Suggestion';

  @override
  String get resultSystemSuggestion => 'System Suggestion';

  @override
  String get resultRecommendedVideos => 'Recommended Videos';

  @override
  String get resultAnalysisVideoTitle => 'Your Analysis Video';

  @override
  String get resultAnalysisVideoLoading => 'Loading your analysis video…';

  @override
  String get resultAnalysisVideoUnavailable => 'Analysis video is unavailable.';

  @override
  String get resultAnalysisVideoPlaybackFailed =>
      'The video could not be loaded or played.';

  @override
  String get resultImprovementVideoLoadFailed =>
      'Video failed to load. Please try again later.';

  @override
  String get resultAnalysisVideoRetry => 'Try again';

  @override
  String get resultAnalysisVideoStatusUnknown =>
      'The video status could not be confirmed. Refresh and try again.';

  @override
  String get resultAnalysisVideoExpired =>
      'This analysis video was automatically deleted after 24 hours.';

  @override
  String resultAnalysisVideoExpiresAt(String time) {
    return 'This analysis video will be automatically deleted on $time.';
  }

  @override
  String get resultTipBanner =>
      'Consistent adjustments will make your running more efficient and reduce injury risk over time.';

  @override
  String get resultYourValue => 'Your Value';

  @override
  String get resultNormalRange => 'Normal Range';

  @override
  String get resultReviewLines => 'Reference / Review Lines';

  @override
  String get resultWhatItMeans => 'What it means';

  @override
  String get resultDisclaimer =>
      'The suggestions in this app are for running-form education and performance feedback only, and are not a medical diagnosis. A single running-form metric cannot independently predict injury. If you have pain, a recent injury, are post-surgery, or have a neuromuscular condition, please seek evaluation from a qualified medical or physical therapy professional.';

  @override
  String get resultVideoStrideTitle => 'Improve Stride Length';

  @override
  String get resultVideoStrideSubtitle => 'Find your optimal step length';

  @override
  String get resultVideoKneeTitle => 'Increase Knee Flexion';

  @override
  String get resultVideoKneeSubtitle => 'Better shock absorption and stability';

  @override
  String resultInterpretationUnavailable(Object assessment, Object reference) {
    return '$assessment. $reference';
  }

  @override
  String resultInterpretationAvailable(
    Object assessment,
    Object reference,
    Object value,
  ) {
    return 'This result is $value. $assessment. $reference';
  }

  @override
  String get resultMetricDescription =>
      'This measurement is calculated from usable pose landmarks in the selected video segment. Review it with the confidence value, warning messages, and analysis video.';

  @override
  String get resultMetricGoodTip =>
      'Keep the same recording setup and review this pattern across repeated sessions.';

  @override
  String get resultMetricReviewTip =>
      'Review the analysis video and repeat the recording before drawing a conclusion from one session.';

  @override
  String get resultSideFallbackReport =>
      'Five side-view measurements are available. A provisional product-reference form score appears only when enough weighted data is available.';

  @override
  String get resultPosteriorFallbackReport =>
      'Review the left–right stance pelvic-drop difference and 2D trunk-rotation asymmetry across repeated recordings.';

  @override
  String trendInterpretationUnavailable(Object assessment, Object reference) {
    return '$assessment. $reference';
  }

  @override
  String trendInterpretationAvailable(
    Object assessment,
    Object reference,
    Object value,
  ) {
    return 'The average is $value. $assessment. $reference';
  }

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsRecordingPrefs => 'Recording Preferences';

  @override
  String get settingsDefaultAngle => 'Default Camera Angle';

  @override
  String get settingsDefaultAngleHint => 'Pre-selected on the Record screen';

  @override
  String get settingsDefaultRatio => 'Default Recording Ratio';

  @override
  String get settingsNotifications => 'Notifications';

  @override
  String get settingsAnalysisComplete => 'Analysis Complete';

  @override
  String get settingsAnalysisCompleteHint => 'Notify me when a result is ready';

  @override
  String get settingsAppPrefs => 'App Preferences';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsLanguageChinese => '繁體中文';

  @override
  String get settingsDarkMode => 'Dark Mode';

  @override
  String get settingsNavBar => 'Navigation Bar';

  @override
  String get settingsNavCustomize => 'Quick Action Buttons';

  @override
  String get settingsNavCustomizeHint =>
      'Choose 3 shortcuts for the bottom nav';

  @override
  String get settingsNavOrderLabel => 'Order (left to right)';

  @override
  String get settingsSupportAbout => 'Support &amp; About';

  @override
  String get settingsContactSupport => 'Contact Support';

  @override
  String get settingsTerms => 'Terms of Service';

  @override
  String get settingsPrivacy => 'Privacy Policy';

  @override
  String get settingsAppVersion => 'App Version';

  @override
  String get profileTitle => 'Profile';

  @override
  String get profileTapToChange => 'Tap to change photo';

  @override
  String get profileName => 'Name';

  @override
  String get profileEmail => 'Email';

  @override
  String get profileSaveChanges => 'Save Changes';

  @override
  String get historyScoreTrend => 'Form Reference Score Trend';

  @override
  String get historyAllSessions => 'All Sessions';

  @override
  String get historyAllTime => 'All Time';

  @override
  String get historyLast30 => 'Last 30 Days';

  @override
  String get historyLast90 => 'Last 90 Days';

  @override
  String get historyNoMatch => 'No sessions match these filters.';

  @override
  String get historySyncError =>
      'History could not be refreshed. Existing data was kept.';

  @override
  String get historySideView => 'Side View';

  @override
  String get historyPosteriorView => 'Posterior View';

  @override
  String get trendsLeft => 'Left';

  @override
  String get trendsRight => 'Right';

  @override
  String get trendsNoData => 'No sessions in this view yet.';

  @override
  String get trendsAverage => 'Average';

  @override
  String get trendsSamples => 'samples';

  @override
  String get trendsLoadError => 'Trend summary could not be loaded.';

  @override
  String get helpUserGuide => 'User Guide';

  @override
  String get helpAiAssistant => 'AI Assistant';

  @override
  String get helpExplainLastSession => 'Explain my last session';

  @override
  String get helpAskPlaceholder => 'Ask a question...';

  @override
  String get helpAskAboutSession => 'Ask About a Session';

  @override
  String get helpChatWelcome =>
      'Hi! I\'m your Running Form Coach assistant. Ask me about recording, your results, or the app.';

  @override
  String get helpChatPending => 'Getting the AI response…';

  @override
  String get helpSessionNotScored => 'this session is not scored';

  @override
  String helpSessionScore(Object score) {
    return 'score: $score';
  }

  @override
  String helpSessionPrompt(Object date, Object direction, Object scoreContext) {
    return 'Please explain my $direction running-form session from $date ($scoreContext).';
  }

  @override
  String get helpScoreQuestion => 'How is my score calculated?';

  @override
  String get helpScorePrompt => 'How is my Running Score calculated?';

  @override
  String get helpAngleQuestion => 'Which angle should I use?';

  @override
  String get helpAnglePrompt => 'Which angle should I record?';

  @override
  String get helpUploadQuestion => 'Video won\'t upload';

  @override
  String get helpUploadPrompt => 'My video will not upload.';

  @override
  String get faqGettingStarted => 'Getting Started';

  @override
  String get faqRecordingTips => 'Recording Tips';

  @override
  String get faqUnderstandingResults => 'Understanding Your Results';

  @override
  String get faqTroubleshooting => 'Troubleshooting';

  @override
  String get faqAppPurposeQuestion => 'What does this app do?';

  @override
  String get faqAppPurposeAnswer =>
      'Running Form Coach analyzes running-form measurements from a short video. Side View may provide a provisional product-reference form score when enough data is available; it is not a medical, fitness, speed, or performance rating.';

  @override
  String get faqAngleQuestion => 'Which angle should I record from?';

  @override
  String get faqAngleAnswer =>
      'Use Side View for Knee Flexion, Trunk Forward Lean Angle, Cadence, and Vertical Oscillation. Use Posterior View for the stance pelvic-drop difference and a 2D shoulder–pelvis diagonal asymmetry. The latter is not an anatomical rotation angle.';

  @override
  String get faqEquipmentQuestion => 'Do I need any equipment?';

  @override
  String get faqEquipmentAnswer =>
      'Use a phone or camera on a stand, or ask someone to help. No markers or sensors are needed. A stationary camera can also be used beside a treadmill.';

  @override
  String get faqRecordQuestion => 'How do I record a video in the app?';

  @override
  String get faqRecordAnswer =>
      'From Home, tap Start Recording. Choose a view, place the phone 3–5 m away at hip height with your full body in frame, and record 10–30 seconds. You can retake, save, or send the clip for analysis on the review screen.';

  @override
  String get faqDistanceQuestion => 'How far should the camera be?';

  @override
  String get faqDistanceAnswer =>
      'Place it 3–5 meters (about 10–16 feet) away at hip height so your full body remains in frame.';

  @override
  String get faqClothingQuestion => 'What should I wear?';

  @override
  String get faqClothingAnswer =>
      'Fitted clothing works best because loose clothing can make joint tracking less reliable.';

  @override
  String get faqDurationQuestion => 'How long should my clip be?';

  @override
  String get faqDurationAnswer =>
      'Record 10–30 seconds of steady running at your normal training pace.';

  @override
  String get faqScoreQuestion => 'Is an overall Running Score calculated?';

  @override
  String get faqScoreAnswer =>
      'Side View can provide a provisional product-reference form score when reportable weighted coverage reaches 85%. It is not a medical or injury-risk score.';

  @override
  String get faqStatusQuestion => 'What do the status tags mean?';

  @override
  String get faqStatusAnswer =>
      'Measured means the backend produced a value; it does not mean good or bad. Insufficient Data means there was not enough reliable evidence, so the app does not substitute zero.';

  @override
  String get faqMetricsQuestion => 'Why do I only see some metrics?';

  @override
  String get faqMetricsAnswer =>
      'Side View shows five side measurements. Posterior View shows stance pelvic-drop difference and a 2D trunk-rotation asymmetry ratio.';

  @override
  String get faqPoseQuestion => 'The app could not detect my pose.';

  @override
  String get faqPoseAnswer =>
      'Keep your full body in frame, use good lighting and contrasting clothing, and move the camera farther back if needed.';

  @override
  String get faqUploadQuestion => 'My video will not upload.';

  @override
  String get faqUploadAnswer =>
      'Use an MP4 or MOV file under 200 MB. If the connection is slow, try again on Wi-Fi.';

  @override
  String get faqDeleteQuestion => 'Can I delete a past session?';

  @override
  String get faqDeleteAnswer =>
      'Not yet in the app. Contact support if a session needs to be removed.';

  @override
  String get tierGood => 'Good';

  @override
  String get tierFormScore => 'Product reference';

  @override
  String get tierFair => 'Fair';

  @override
  String get tierNeedsWork => 'Needs Work';

  @override
  String get statusGood => 'Good';

  @override
  String get statusMeasured => 'Measured';

  @override
  String get statusModerate => 'Moderate';

  @override
  String get statusSlightlyHigh => 'Slightly High';

  @override
  String get statusInsufficientData => 'Insufficient Data';

  @override
  String get statusReference => 'Reference';

  @override
  String get statusAttention => 'Attention';

  @override
  String get statusPriorityReview => 'Priority Review';

  @override
  String get resultInsufficientTip =>
      'There is not enough valid landmark data to interpret this metric. Record another clip with the full body clearly visible.';

  @override
  String get resultMeasurementTip =>
      'This measurement and any available form score come from the backend product-reference algorithm.';

  @override
  String get captureAutoLabel => 'Auto Detect';

  @override
  String get capturePosteriorLabel => 'Posterior View';

  @override
  String get captureSideLeftLabel => 'Side View — Left';

  @override
  String get captureSideRightLabel => 'Side View — Right';

  @override
  String get captureAutoSubtitle =>
      'Detect posterior or side direction from your clip';

  @override
  String get capturePosteriorSubtitle => 'Pelvic tilt · Trunk rotation';

  @override
  String get captureSideLeftSubtitle =>
      'Runner faces the left edge of the image';

  @override
  String get captureSideRightSubtitle =>
      'Runner faces the right edge of the image';

  @override
  String get captureNotSureInfo =>
      'Not sure which to pick? Side View captures Knee Flexion and Cadence; Posterior View captures pelvic tilt and trunk rotation.';

  @override
  String get captureStartAnalysis => 'Start Running-Form Analysis';

  @override
  String get captureRecordVideo => 'Record Video';

  @override
  String get captureRecordVideoSubtitle =>
      'Use the camera to record a 10–30 second video';

  @override
  String get captureUploadVideo => 'Upload Video';

  @override
  String get captureUploadVideoSubtitle =>
      'Choose an existing 10–30 second video';

  @override
  String get errorGeneric => 'Something went wrong. Please try again.';

  @override
  String get errorAnalysisVideoMissing =>
      'The video is no longer available. Select or record it again.';

  @override
  String get errorAnalysisFailed =>
      'The video could not be analyzed. Please try again.';

  @override
  String get errorNetworkUnavailable =>
      'Unable to connect. Check your network and try again.';

  @override
  String get errorBackendUnavailable =>
      'The Running Form Coach service is temporarily unavailable.';

  @override
  String get errorConnectionInterrupted =>
      'The connection was interrupted. Please try again.';

  @override
  String get errorUploadInterrupted =>
      'The video upload was interrupted. Please try again.';

  @override
  String get errorAnalysisTimeout =>
      'Analysis took too long. Check your connection and try again.';

  @override
  String get errorInvalidResponse =>
      'The service returned an unexpected response. Please try again.';

  @override
  String get errorHistoryFailed =>
      'History could not be loaded. Please try again.';

  @override
  String get errorHistoryTimeout =>
      'Loading history took too long. Please try again.';

  @override
  String get errorInvalidHistoryResponse =>
      'History data is temporarily unavailable.';

  @override
  String get errorTrendsFailed =>
      'Trends could not be loaded. Please try again.';

  @override
  String get errorTrendsTimeout =>
      'Loading trends took too long. Please try again.';

  @override
  String get errorInvalidTrendsResponse =>
      'Trend data is temporarily unavailable.';

  @override
  String get errorChatFailed =>
      'AI support is temporarily unavailable. Please try again.';

  @override
  String get errorChatTimeout =>
      'AI support is responding slowly. Please try again.';

  @override
  String get errorAnalysisUserIdRequired =>
      'The app installation ID is unavailable. Restart the app and try again.';

  @override
  String get errorAnalysisVideoRequired =>
      'Select or record a video before analysis.';

  @override
  String errorAnalysisInvalidView(String view) {
    return 'The camera view \"$view\" is not supported.';
  }

  @override
  String get errorAnalysisInvalidFacing =>
      'Select whether the runner faces left or right.';

  @override
  String get errorAnalysisInvalidInput =>
      'The selected video or trim window is invalid.';

  @override
  String get errorAnalysisServiceUnavailable =>
      'Analysis is temporarily unavailable. Please try again.';

  @override
  String get errorAnalysisVideoNotFound =>
      'This analysis video could not be found.';

  @override
  String get errorAnalysisVideoExpired => 'This analysis video has expired.';

  @override
  String get errorAnalysisVideoUnavailable =>
      'This analysis video is currently unavailable.';

  @override
  String get errorPdfFailed =>
      'The PDF could not be created. Please try again.';
}
