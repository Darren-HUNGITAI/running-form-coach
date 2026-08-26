// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get navHome => '首頁';

  @override
  String get navTrends => '趨勢';

  @override
  String get navUpload => '上傳';

  @override
  String get navHistory => '歷史';

  @override
  String get navHelp => '客服';

  @override
  String get navSettings => '設定';

  @override
  String get commonContinue => '繼續';

  @override
  String get commonSave => '儲存';

  @override
  String get commonSaved => '已儲存';

  @override
  String get commonChange => '變更';

  @override
  String get commonCancel => '取消';

  @override
  String get commonViewAll => '查看全部';

  @override
  String get commonAll => '全部';

  @override
  String get commonComingSoon => '內容準備中';

  @override
  String get commonDone => '完成';

  @override
  String get commonBack => '返回';

  @override
  String get commonRetry => '重試';

  @override
  String get commonLocalizedContentUnavailable => '本地化內容暫時無法顯示。';

  @override
  String get homeTagline => '智慧跑姿矯正';

  @override
  @override
  String get homeWelcomeBack => '歡迎回來';

  @override
  String get homeGreetingPrefix => '早安，';

  @override
  String get homeLastScore => '最近跑姿參考分數';

  @override
  String get homeQuickActions => '快速功能';

  @override
  String get homeStartRecording => '開始錄影';

  @override
  String get homeUploadVideo => '上傳影片';

  @override
  String get homeHelpCenter => '客服中心';

  @override
  String get homeRecentSessions => '最近紀錄';

  @override
  String get homeSeeAll => '查看全部';

  @override
  String get homeLastAnalyzed => '上次分析：';

  @override
  String get homeNoAnalysisSummary => '完成第一次跑姿分析後，這裡會顯示最新量測結果。';

  @override
  String get homePosteriorSummary => '本次可優先檢視軀幹旋轉不對稱與左右支撐期骨盆下降差異。';

  @override
  String get homeSideSummary => '最新側面紀錄包含五項後端量測；資料足夠時會提供暫定的產品參考分數。';

  @override
  String get recordStep1of2 => '步驟 1 / 2';

  @override
  String get recordChooseAngle => '選擇拍攝角度';

  @override
  String get recordChoosePosition => '選擇這次錄影的相機位置。';

  @override
  String get recordAngleHint =>
      '不確定選哪個？<span class=\"font-semibold text-[var(--ink)]\">Side View</span> 可拍到膝關節屈曲度與步頻；<span class=\"font-semibold text-[var(--ink)]\">Posterior View</span> 可分析骨盆傾斜與軀幹旋轉不對稱。';

  @override
  String get recordReviewClip => '確認您的影片——可以重新錄製、先儲存，或直接送出分析。';

  @override
  String get recordRetake => '重新錄製';

  @override
  String get recordNext => '下一步';

  @override
  String get recordGuidelinesTitle => '拍攝守則';

  @override
  String get recordGuideline1 => '相機距離 3–5 公尺，鏡頭與髖部同高';

  @override
  String get recordGuideline2 => '錄製時請保持全身在畫面中';

  @override
  String get recordGuideline3 => '錄製 10–30 秒的跑步畫面，節奏保持穩定';

  @override
  String get recordGuidelinesDontShow => '不再顯示';

  @override
  String get recordGuidelinesGotIt => '知道了';

  @override
  String get recordCameraUnavailable => '這個裝置沒有可用的相機。';

  @override
  String get recordCameraAccessFailed => '無法存取相機，請確認相機權限後再試。';

  @override
  String get recordRecordingTooShort => '錄影未滿 10 秒，已捨棄，請重新錄影。';

  @override
  String get recordRecordingFailed => '錄影失敗，請再試一次。';

  @override
  String get uploadTitle => '上傳影片';

  @override
  String get uploadTapToSelect => '點擊選擇影片';

  @override
  String get uploadDragDrop => '或將檔案拖曳至此';

  @override
  String get uploadFileSpec => 'MP4 或 MOV · 最大 200 MB · 下一步裁切為 10–30 秒';

  @override
  String get uploadDurationTooShort => '原始影片長度至少需要 10 秒。';

  @override
  String get uploadDurationUnreadable => '無法讀取影片長度，請確認檔案可播放且至少有 10 秒。';

  @override
  String get uploadSelectionCancelled => '已取消選取影片。';

  @override
  String get uploadNoFileSelected => '尚未選取影片，請選擇至少 10 秒的影片檔。';

  @override
  String get uploadPickerUnavailable => '無法開啟影片選取器，請確認檔案存取權限後再試。';

  @override
  String get uploadSelectionUnreadable => '無法讀取所選影片，請重新選取 MP4 或 MOV 檔案。';

  @override
  String get uploadReadingVideo => '正在讀取影片資訊…';

  @override
  String get uploadVideoReady => '影片已載入，可進入裁切。';

  @override
  String get uploadAutoDetected => '拍攝角度';

  @override
  String get uploadGuidelinesTitle => '拍攝守則';

  @override
  String get uploadGuidelinesIntro => '上傳前請確認您的影片符合以下守則：';

  @override
  String get uploadGuideline1 => '背面或側面角度——相機保持固定';

  @override
  String get uploadGuideline2 => '全片段皆能看到全身';

  @override
  String get uploadGuideline3 => '相機距離 3–5 公尺，跑步節奏穩定';

  @override
  String get uploadStartAnalysis => '前往裁切';

  @override
  String get trimTitle => '選取片段';

  @override
  String get trimInstructions => '拖曳左右把手，選出最能代表你跑步姿勢的 10–30 秒片段。';

  @override
  String get trimSelectedLength => '已選取：';

  @override
  String get trimConfirm => '使用此片段';

  @override
  String get analyzingRingLabel => '分析中';

  @override
  String get analyzingStep0 => '上傳影片';

  @override
  String get analyzingStep1 => '偵測姿態關鍵點';

  @override
  String get analyzingStep2 => '計算生物力學數據';

  @override
  String get analyzingStep3 => '產生 AI 回饋';

  @override
  String get analyzingViewResults => '查看結果';

  @override
  String get analyzingTitle => '正在分析您的跑步';

  @override
  String get analyzingTitleComplete => '分析完成';

  @override
  String get analyzingSubtitle => '通常需要約 15 秒。<br>請勿關閉應用程式。';

  @override
  String get analyzingSubtitleComplete => '分析結果已經準備好了。';

  @override
  String get analyzingSelectCameraAngle => '選擇攝影角度';

  @override
  String get analyzingSelectCameraAngleHint => '無法可靠判斷拍攝視角，請選擇影片中顯示的角度以繼續。';

  @override
  String get resultTitle => '分析結果';

  @override
  String get resultExportPdf => '輸出PDF結果';

  @override
  String get resultRunningScore => '跑姿參考分數';

  @override
  String get resultOutOf100 => '滿分 100';

  @override
  String get resultNotScored => '尚未評分';

  @override
  String get resultScoreCoverage => '分數覆蓋率';

  @override
  String get resultMeasurementOnly => '僅顯示量測結果 · 尚未啟用評分';

  @override
  String get resultScoreUnavailable => '總分資料不足 · 請查看量測結果與拍攝品質';

  @override
  String get resultAlgorithmOutput => '演算法輸出';

  @override
  String get resultMeasurementAssessment => '本次量測判定';

  @override
  String get resultAssessmentUnavailable => '此紀錄沒有可用的判定資料。';

  @override
  String get resultConfidence => '信心值';

  @override
  String get resultAlgorithmVersion => '演算法版本';

  @override
  String get resultWarnings => '注意事項';

  @override
  String get resultPerformanceMetrics => '表現指標';

  @override
  String get resultAiSuggestion => 'AI 建議';

  @override
  String get resultSystemSuggestion => '系統建議';

  @override
  String get resultRecommendedVideos => '推薦影片';

  @override
  String get resultAnalysisVideoTitle => '您的分析影片';

  @override
  String get resultAnalysisVideoLoading => '正在載入您的分析影片…';

  @override
  String get resultAnalysisVideoUnavailable => '目前無法播放分析影片。';

  @override
  String get resultAnalysisVideoPlaybackFailed => '影片載入或播放失敗。';

  @override
  String get resultImprovementVideoLoadFailed => '影片載入失敗，請稍後再試。';

  @override
  String get resultAnalysisVideoRetry => '重新嘗試';

  @override
  String get resultAnalysisVideoStatusUnknown => '目前無法確認影片狀態，請重新整理後再試。';

  @override
  String get resultAnalysisVideoExpired => '分析影片已於 24 小時後自動刪除。';

  @override
  String resultAnalysisVideoExpiresAt(String time) {
    return '此分析影片將於 $time 自動刪除。';
  }

  @override
  String get resultTipBanner => '持續調整能讓您的跑步更有效率，並降低受傷風險。';

  @override
  String get resultYourValue => '您的數值';

  @override
  String get resultNormalRange => '正常範圍';

  @override
  String get resultReviewLines => '參考／工程回看線';

  @override
  String get resultWhatItMeans => '這代表什麼';

  @override
  String get resultDisclaimer =>
      '本 APP 建議屬於跑姿教育與運動表現回饋，不是醫療診斷。單一跑姿角度不能獨立預測傷害；若使用者已有疼痛、近期傷害、術後狀態或神經肌肉疾病，應由合格醫療或物理治療專業人員進行評估。';

  @override
  String get resultVideoStrideTitle => '改善步幅';

  @override
  String get resultVideoStrideSubtitle => '找到適合你的步幅';

  @override
  String get resultVideoKneeTitle => '增加膝關節屈曲';

  @override
  String get resultVideoKneeSubtitle => '提升緩衝與穩定性';

  @override
  String resultInterpretationUnavailable(Object assessment, Object reference) {
    return '$assessment。$reference';
  }

  @override
  String resultInterpretationAvailable(
    Object assessment,
    Object reference,
    Object value,
  ) {
    return '本次為$value，$assessment。$reference';
  }

  @override
  String get resultMetricDescription =>
      '本項量測由所選影片片段中的可用姿態關鍵點計算。請搭配信心值、注意事項與分析影片解讀。';

  @override
  String get resultMetricGoodTip => '請保持相同拍攝設定，並透過多次紀錄比較這個趨勢。';

  @override
  String get resultMetricReviewTip => '請檢視分析影片並重新錄製，避免只根據單次紀錄下結論。';

  @override
  String get resultSideFallbackReport => '本次有五項側面量測；只有在加權資料足夠時，才會顯示暫定的產品參考分數。';

  @override
  String get resultPosteriorFallbackReport =>
      '請透過多次紀錄比較左右支撐期骨盆下降差與 2D 軀幹旋轉不對稱。';

  @override
  String trendInterpretationUnavailable(Object assessment, Object reference) {
    return '$assessment。$reference';
  }

  @override
  String trendInterpretationAvailable(
    Object assessment,
    Object reference,
    Object value,
  ) {
    return '平均為$value，$assessment。$reference';
  }

  @override
  String get settingsTitle => '設定';

  @override
  String get settingsRecordingPrefs => '錄影偏好';

  @override
  String get settingsDefaultAngle => '預設拍攝角度';

  @override
  String get settingsDefaultAngleHint => '會預先選取在錄影頁';

  @override
  String get settingsDefaultRatio => '預設錄影比例';

  @override
  String get settingsNotifications => '通知設定';

  @override
  String get settingsAnalysisComplete => '分析完成通知';

  @override
  String get settingsAnalysisCompleteHint => '結果完成時通知我';

  @override
  String get settingsAppPrefs => 'App 偏好';

  @override
  String get settingsLanguage => '語言';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsLanguageChinese => '繁體中文';

  @override
  String get settingsDarkMode => '深色模式';

  @override
  String get settingsNavBar => '導航列';

  @override
  String get settingsNavCustomize => '快速功能按鈕';

  @override
  String get settingsNavCustomizeHint => '選擇 3 個顯示在底部導航列的捷徑';

  @override
  String get settingsNavOrderLabel => '排列順序（由左到右）';

  @override
  String get settingsSupportAbout => '支援與關於';

  @override
  String get settingsContactSupport => '聯絡客服';

  @override
  String get settingsTerms => '服務條款';

  @override
  String get settingsPrivacy => '隱私權政策';

  @override
  String get settingsAppVersion => 'App 版本';

  @override
  String get profileTitle => '個人資料';

  @override
  String get profileTapToChange => '點擊更換照片';

  @override
  String get profileName => '姓名';

  @override
  String get profileEmail => 'Email';

  @override
  String get profileSaveChanges => '儲存變更';

  @override
  String get historyScoreTrend => '跑姿參考分數趨勢';

  @override
  String get historyAllSessions => '所有紀錄';

  @override
  String get historyAllTime => '全部時間';

  @override
  String get historyLast30 => '近 30 天';

  @override
  String get historyLast90 => '近 90 天';

  @override
  String get historyNoMatch => '沒有符合篩選條件的紀錄。';

  @override
  String get historySyncError => '歷史紀錄暫時無法更新，已保留現有資料。';

  @override
  String get historySideView => '側面視角';

  @override
  String get historyPosteriorView => '後方視角';

  @override
  String get trendsLeft => '左側';

  @override
  String get trendsRight => '右側';

  @override
  String get trendsNoData => '此檢視目前沒有紀錄。';

  @override
  String get trendsAverage => '平均值';

  @override
  String get trendsSamples => '筆';

  @override
  String get trendsLoadError => '目前無法載入趨勢摘要。';

  @override
  String get helpUserGuide => '操作手冊';

  @override
  String get helpAiAssistant => 'AI 客服';

  @override
  String get helpExplainLastSession => '解釋我最近一次的紀錄';

  @override
  String get helpAskPlaceholder => '輸入您的問題...';

  @override
  String get helpAskAboutSession => '詢問某次紀錄';

  @override
  String get helpChatWelcome => '嗨！我是你的 Running Form Coach 助理。可以詢問錄影、分析結果或 App 操作。';

  @override
  String get helpChatPending => '正在取得 AI 回覆…';

  @override
  String get helpSessionNotScored => '本次尚未評分';

  @override
  String helpSessionScore(Object score) {
    return '分數：$score';
  }

  @override
  String helpSessionPrompt(Object date, Object direction, Object scoreContext) {
    return '請說明我在 $date 的 $direction 跑姿紀錄（$scoreContext）。';
  }

  @override
  String get helpScoreQuestion => '分數是怎麼計算的？';

  @override
  String get helpScorePrompt => '請說明 Running Score 的計算方式。';

  @override
  String get helpAngleQuestion => '應該使用哪個角度？';

  @override
  String get helpAnglePrompt => '我應該錄製哪個角度？';

  @override
  String get helpUploadQuestion => '影片無法上傳';

  @override
  String get helpUploadPrompt => '我的影片無法上傳。';

  @override
  String get faqGettingStarted => '開始使用';

  @override
  String get faqRecordingTips => '錄影技巧';

  @override
  String get faqUnderstandingResults => '了解分析結果';

  @override
  String get faqTroubleshooting => '問題排除';

  @override
  String get faqAppPurposeQuestion => '這個 App 有什麼功能？';

  @override
  String get faqAppPurposeAnswer =>
      'Running Form Coach 會從短影片分析跑姿量測。側面視角在資料足夠時可提供暫定的產品參考分數；它不是醫療、體能、速度或表現評分。';

  @override
  String get faqAngleQuestion => '應該從哪個角度錄影？';

  @override
  String get faqAngleAnswer =>
      '側面視角可量測膝關節屈曲、軀幹前傾、步頻與垂直振幅。後方視角可量測支撐期骨盆下降差與 2D 肩部–骨盆對角線不對稱；後者不是解剖旋轉角度。';

  @override
  String get faqEquipmentQuestion => '需要什麼器材？';

  @override
  String get faqEquipmentAnswer =>
      '只需將手機或相機放在支架上，也可請他人協助；不需要標記點或感測器。使用跑步機時可在旁邊固定拍攝。';

  @override
  String get faqRecordQuestion => '如何在 App 內錄製影片？';

  @override
  String get faqRecordAnswer =>
      '從首頁點選開始錄影，選擇視角，將手機放在距離 3–5 公尺且與髖部同高的位置，確保全身入鏡後錄製 10–30 秒。確認頁可重錄、儲存或送出分析。';

  @override
  String get faqDistanceQuestion => '相機應該距離多遠？';

  @override
  String get faqDistanceAnswer => '距離約 3–5 公尺（10–16 英尺），鏡頭與髖部同高，並確保全程能看到全身。';

  @override
  String get faqClothingQuestion => '應該穿什麼？';

  @override
  String get faqClothingAnswer => '合身衣物效果較好；寬鬆衣物可能降低關節追蹤的可靠度。';

  @override
  String get faqDurationQuestion => '影片應該多長？';

  @override
  String get faqDurationAnswer => '請以平常訓練速度穩定跑步，錄製 10–30 秒。';

  @override
  String get faqScoreQuestion => '會計算整體 Running Score 嗎？';

  @override
  String get faqScoreAnswer => '側面視角在可用加權覆蓋率達 85% 時，可提供暫定的產品參考分數。它不是醫療或傷害風險分數。';

  @override
  String get faqStatusQuestion => '狀態標籤代表什麼？';

  @override
  String get faqStatusAnswer =>
      '「已量測」表示後端產生了數值，不代表好或壞。「資料不足」表示可靠證據不足，App 不會以 0 取代。';

  @override
  String get faqMetricsQuestion => '為什麼只看到部分指標？';

  @override
  String get faqMetricsAnswer => '側面視角有五項側面量測；後方視角顯示支撐期骨盆下降差與 2D 軀幹旋轉不對稱比例。';

  @override
  String get faqPoseQuestion => 'App 無法偵測我的姿勢。';

  @override
  String get faqPoseAnswer => '請確保全身入鏡、光線充足且衣物與背景有對比；需要時將相機再往後移。';

  @override
  String get faqUploadQuestion => '影片無法上傳。';

  @override
  String get faqUploadAnswer =>
      '請使用 200 MB 以下的 MP4 或 MOV 檔案。連線較慢時可改用 Wi-Fi 重試。';

  @override
  String get faqDeleteQuestion => '可以刪除過去的紀錄嗎？';

  @override
  String get faqDeleteAnswer => '目前尚無法從 App 刪除；如需移除紀錄，請聯絡客服。';

  @override
  String get tierGood => '良好';

  @override
  String get tierFormScore => '產品參考';

  @override
  String get tierFair => '尚可';

  @override
  String get tierNeedsWork => '待加強';

  @override
  String get statusGood => '良好';

  @override
  String get statusMeasured => '已量測';

  @override
  String get statusModerate => '普通';

  @override
  String get statusSlightlyHigh => '偏高';

  @override
  String get statusInsufficientData => '資料不足';

  @override
  String get statusReference => '參考';

  @override
  String get statusAttention => '注意';

  @override
  String get statusPriorityReview => '優先檢視';

  @override
  String get resultInsufficientTip =>
      '有效 landmark 資料不足，暫時無法解讀此指標。請確認全身清楚入鏡後重新錄製影片。';

  @override
  String get resultMeasurementTip => '此量測與可用的跑姿總分皆由後端產品參考演算法提供。';

  @override
  String get captureAutoLabel => '自動偵測';

  @override
  String get capturePosteriorLabel => '後方視角';

  @override
  String get captureSideLeftLabel => '側面視角—面向左方';

  @override
  String get captureSideRightLabel => '側面視角—面向右方';

  @override
  String get captureAutoSubtitle => '從影片自動辨識後方或側面方向';

  @override
  String get capturePosteriorSubtitle => '骨盆傾斜 · 軀幹旋轉';

  @override
  String get captureSideLeftSubtitle => '跑者面向畫面左側';

  @override
  String get captureSideRightSubtitle => '跑者面向畫面右側';

  @override
  String get captureNotSureInfo => '不確定該怎麼選？側面視角量測膝關節屈曲度與步頻；後方視角量測骨盆傾斜與軀幹旋轉。';

  @override
  String get captureStartAnalysis => '開始跑姿分析';

  @override
  String get captureRecordVideo => '即時錄影';

  @override
  String get captureRecordVideoSubtitle => '使用手機相機錄製 10–30 秒影片';

  @override
  String get captureUploadVideo => '上傳影片';

  @override
  String get captureUploadVideoSubtitle => '選取已錄製的 10–30 秒影片';

  @override
  String get errorGeneric => '發生問題，請再試一次。';

  @override
  String get errorAnalysisVideoMissing => '影片已無法使用，請重新選取或錄製。';

  @override
  String get errorAnalysisFailed => '無法分析影片，請再試一次。';

  @override
  String get errorNetworkUnavailable => '目前無法連線，請檢查網路後重試。';

  @override
  String get errorBackendUnavailable => 'Running Form Coach 服務暫時無法使用。';

  @override
  String get errorConnectionInterrupted => '連線已中斷，請再試一次。';

  @override
  String get errorUploadInterrupted => '影片上傳中斷，請再試一次。';

  @override
  String get errorAnalysisTimeout => '分析時間過長，請檢查網路後重試。';

  @override
  String get errorInvalidResponse => '服務回傳非預期資料，請再試一次。';

  @override
  String get errorHistoryFailed => '無法載入歷史紀錄，請再試一次。';

  @override
  String get errorHistoryTimeout => '歷史紀錄載入逾時，請再試一次。';

  @override
  String get errorInvalidHistoryResponse => '歷史紀錄資料暫時無法使用。';

  @override
  String get errorTrendsFailed => '無法載入趨勢，請再試一次。';

  @override
  String get errorTrendsTimeout => '趨勢載入逾時，請再試一次。';

  @override
  String get errorInvalidTrendsResponse => '趨勢資料暫時無法使用。';

  @override
  String get errorChatFailed => 'AI 客服暫時無法回覆，請再試一次。';

  @override
  String get errorChatTimeout => 'AI 客服回覆時間較長，請再試一次。';

  @override
  String get errorAnalysisUserIdRequired => '無法取得 App 安裝識別碼，請重新啟動後再試。';

  @override
  String get errorAnalysisVideoRequired => '請先選取或錄製影片再進行分析。';

  @override
  String errorAnalysisInvalidView(String view) {
    return '不支援攝影視角「$view」。';
  }

  @override
  String get errorAnalysisInvalidFacing => '請選擇跑者面向左方或右方。';

  @override
  String get errorAnalysisInvalidInput => '所選影片或裁切區間無效。';

  @override
  String get errorAnalysisServiceUnavailable => '分析服務暫時無法使用，請稍後再試。';

  @override
  String get errorAnalysisVideoNotFound => '找不到這部分析影片。';

  @override
  String get errorAnalysisVideoExpired => '這部分析影片已過期。';

  @override
  String get errorAnalysisVideoUnavailable => '這部分析影片目前無法播放。';

  @override
  String get errorPdfFailed => '無法建立 PDF，請再試一次。';
}

/// The translations for Chinese, as used in Taiwan (`zh_TW`).
class AppLocalizationsZhTw extends AppLocalizationsZh {
  AppLocalizationsZhTw() : super('zh_TW');

  @override
  String get navHome => '首頁';

  @override
  String get navTrends => '趨勢';

  @override
  String get navUpload => '上傳';

  @override
  String get navHistory => '歷史';

  @override
  String get navHelp => '客服';

  @override
  String get navSettings => '設定';

  @override
  String get commonContinue => '繼續';

  @override
  String get commonSave => '儲存';

  @override
  String get commonSaved => '已儲存';

  @override
  String get commonChange => '變更';

  @override
  String get commonCancel => '取消';

  @override
  String get commonViewAll => '查看全部';

  @override
  String get commonAll => '全部';

  @override
  String get commonComingSoon => '內容準備中';

  @override
  String get commonDone => '完成';

  @override
  String get commonBack => '返回';

  @override
  String get commonRetry => '重試';

  @override
  String get commonLocalizedContentUnavailable => '本地化內容暫時無法顯示。';

  @override
  String get homeTagline => '智慧跑姿矯正';

  @override
  @override
  String get homeWelcomeBack => '歡迎回來';

  @override
  String get homeGreetingPrefix => '早安，';

  @override
  String get homeLastScore => '最近跑姿參考分數';

  @override
  String get homeQuickActions => '快速功能';

  @override
  String get homeStartRecording => '開始錄影';

  @override
  String get homeUploadVideo => '上傳影片';

  @override
  String get homeHelpCenter => '客服中心';

  @override
  String get homeRecentSessions => '最近紀錄';

  @override
  String get homeSeeAll => '查看全部';

  @override
  String get homeLastAnalyzed => '上次分析：';

  @override
  String get homeNoAnalysisSummary => '完成第一次跑姿分析後，這裡會顯示最新量測結果。';

  @override
  String get homePosteriorSummary => '本次可優先檢視軀幹旋轉不對稱與左右支撐期骨盆下降差異。';

  @override
  String get homeSideSummary => '最新側面紀錄包含五項後端量測；資料足夠時會提供暫定的產品參考分數。';

  @override
  String get recordStep1of2 => '步驟 1 / 2';

  @override
  String get recordChooseAngle => '選擇拍攝角度';

  @override
  String get recordChoosePosition => '選擇這次錄影的相機位置。';

  @override
  String get recordAngleHint =>
      '不確定選哪個？<span class=\"font-semibold text-[var(--ink)]\">Side View</span> 可拍到膝關節屈曲度與步頻；<span class=\"font-semibold text-[var(--ink)]\">Posterior View</span> 可分析骨盆傾斜與軀幹旋轉不對稱。';

  @override
  String get recordReviewClip => '確認您的影片——可以重新錄製、先儲存，或直接送出分析。';

  @override
  String get recordRetake => '重新錄製';

  @override
  String get recordNext => '下一步';

  @override
  String get recordGuidelinesTitle => '拍攝守則';

  @override
  String get recordGuideline1 => '相機距離 3–5 公尺，鏡頭與髖部同高';

  @override
  String get recordGuideline2 => '錄製時請保持全身在畫面中';

  @override
  String get recordGuideline3 => '錄製 10–30 秒的跑步畫面，節奏保持穩定';

  @override
  String get recordGuidelinesDontShow => '不再顯示';

  @override
  String get recordGuidelinesGotIt => '知道了';

  @override
  String get recordCameraUnavailable => '這個裝置沒有可用的相機。';

  @override
  String get recordCameraAccessFailed => '無法存取相機，請確認相機權限後再試。';

  @override
  String get recordRecordingTooShort => '錄影未滿 10 秒，已捨棄，請重新錄影。';

  @override
  String get recordRecordingFailed => '錄影失敗，請再試一次。';

  @override
  String get uploadTitle => '上傳影片';

  @override
  String get uploadTapToSelect => '點擊選擇影片';

  @override
  String get uploadDragDrop => '或將檔案拖曳至此';

  @override
  String get uploadFileSpec => 'MP4 或 MOV · 最大 200 MB · 下一步裁切為 10–30 秒';

  @override
  String get uploadDurationTooShort => '原始影片長度至少需要 10 秒。';

  @override
  String get uploadDurationUnreadable => '無法讀取影片長度，請確認檔案可播放且至少有 10 秒。';

  @override
  String get uploadSelectionCancelled => '已取消選取影片。';

  @override
  String get uploadNoFileSelected => '尚未選取影片，請選擇至少 10 秒的影片檔。';

  @override
  String get uploadPickerUnavailable => '無法開啟影片選取器，請確認檔案存取權限後再試。';

  @override
  String get uploadSelectionUnreadable => '無法讀取所選影片，請重新選取 MP4 或 MOV 檔案。';

  @override
  String get uploadReadingVideo => '正在讀取影片資訊…';

  @override
  String get uploadVideoReady => '影片已載入，可進入裁切。';

  @override
  String get uploadAutoDetected => '拍攝角度';

  @override
  String get uploadGuidelinesTitle => '拍攝守則';

  @override
  String get uploadGuidelinesIntro => '上傳前請確認您的影片符合以下守則：';

  @override
  String get uploadGuideline1 => '背面或側面角度——相機保持固定';

  @override
  String get uploadGuideline2 => '全片段皆能看到全身';

  @override
  String get uploadGuideline3 => '相機距離 3–5 公尺，跑步節奏穩定';

  @override
  String get uploadStartAnalysis => '前往裁切';

  @override
  String get trimTitle => '選取片段';

  @override
  String get trimInstructions => '拖曳左右把手，選出最能代表你跑步姿勢的 10–30 秒片段。';

  @override
  String get trimSelectedLength => '已選取：';

  @override
  String get trimConfirm => '使用此片段';

  @override
  String get analyzingRingLabel => '分析中';

  @override
  String get analyzingStep0 => '上傳影片';

  @override
  String get analyzingStep1 => '偵測姿態關鍵點';

  @override
  String get analyzingStep2 => '計算生物力學數據';

  @override
  String get analyzingStep3 => '產生 AI 回饋';

  @override
  String get analyzingViewResults => '查看結果';

  @override
  String get analyzingTitle => '正在分析您的跑步';

  @override
  String get analyzingTitleComplete => '分析完成';

  @override
  String get analyzingSubtitle => '通常需要約 15 秒。<br>請勿關閉應用程式。';

  @override
  String get analyzingSubtitleComplete => '分析結果已經準備好了。';

  @override
  String get analyzingSelectCameraAngle => '選擇攝影角度';

  @override
  String get analyzingSelectCameraAngleHint => '無法可靠判斷拍攝視角，請選擇影片中顯示的角度以繼續。';

  @override
  String get resultTitle => '分析結果';

  @override
  String get resultExportPdf => '輸出PDF結果';

  @override
  String get resultRunningScore => '跑姿參考分數';

  @override
  String get resultOutOf100 => '滿分 100';

  @override
  String get resultNotScored => '尚未評分';

  @override
  String get resultScoreCoverage => '分數覆蓋率';

  @override
  String get resultMeasurementOnly => '僅顯示量測結果 · 尚未啟用評分';

  @override
  String get resultScoreUnavailable => '總分資料不足 · 請查看量測結果與拍攝品質';

  @override
  String get resultAlgorithmOutput => '演算法輸出';

  @override
  String get resultMeasurementAssessment => '本次量測判定';

  @override
  String get resultAssessmentUnavailable => '此紀錄沒有可用的判定資料。';

  @override
  String get resultConfidence => '信心值';

  @override
  String get resultAlgorithmVersion => '演算法版本';

  @override
  String get resultWarnings => '注意事項';

  @override
  String get resultPerformanceMetrics => '表現指標';

  @override
  String get resultAiSuggestion => 'AI 建議';

  @override
  String get resultSystemSuggestion => '系統建議';

  @override
  String get resultRecommendedVideos => '推薦影片';

  @override
  String get resultAnalysisVideoTitle => '您的分析影片';

  @override
  String get resultAnalysisVideoLoading => '正在載入您的分析影片…';

  @override
  String get resultAnalysisVideoUnavailable => '目前無法播放分析影片。';

  @override
  String get resultAnalysisVideoPlaybackFailed => '影片載入或播放失敗。';

  @override
  String get resultImprovementVideoLoadFailed => '影片載入失敗，請稍後再試。';

  @override
  String get resultAnalysisVideoRetry => '重新嘗試';

  @override
  String get resultAnalysisVideoStatusUnknown => '目前無法確認影片狀態，請重新整理後再試。';

  @override
  String get resultAnalysisVideoExpired => '分析影片已於 24 小時後自動刪除。';

  @override
  String resultAnalysisVideoExpiresAt(String time) {
    return '此分析影片將於 $time 自動刪除。';
  }

  @override
  String get resultTipBanner => '持續調整能讓您的跑步更有效率，並降低受傷風險。';

  @override
  String get resultYourValue => '您的數值';

  @override
  String get resultNormalRange => '正常範圍';

  @override
  String get resultReviewLines => '參考／工程回看線';

  @override
  String get resultWhatItMeans => '這代表什麼';

  @override
  String get resultDisclaimer =>
      '本 APP 建議屬於跑姿教育與運動表現回饋，不是醫療診斷。單一跑姿角度不能獨立預測傷害；若使用者已有疼痛、近期傷害、術後狀態或神經肌肉疾病，應由合格醫療或物理治療專業人員進行評估。';

  @override
  String get resultVideoStrideTitle => '改善步幅';

  @override
  String get resultVideoStrideSubtitle => '找到適合你的步幅';

  @override
  String get resultVideoKneeTitle => '增加膝關節屈曲';

  @override
  String get resultVideoKneeSubtitle => '提升緩衝與穩定性';

  @override
  String resultInterpretationUnavailable(Object assessment, Object reference) {
    return '$assessment。$reference';
  }

  @override
  String resultInterpretationAvailable(
    Object assessment,
    Object reference,
    Object value,
  ) {
    return '本次為$value，$assessment。$reference';
  }

  @override
  String get resultMetricDescription =>
      '本項量測由所選影片片段中的可用姿態關鍵點計算。請搭配信心值、注意事項與分析影片解讀。';

  @override
  String get resultMetricGoodTip => '請保持相同拍攝設定，並透過多次紀錄比較這個趨勢。';

  @override
  String get resultMetricReviewTip => '請檢視分析影片並重新錄製，避免只根據單次紀錄下結論。';

  @override
  String get resultSideFallbackReport => '本次有五項側面量測；只有在加權資料足夠時，才會顯示暫定的產品參考分數。';

  @override
  String get resultPosteriorFallbackReport =>
      '請透過多次紀錄比較左右支撐期骨盆下降差與 2D 軀幹旋轉不對稱。';

  @override
  String trendInterpretationUnavailable(Object assessment, Object reference) {
    return '$assessment。$reference';
  }

  @override
  String trendInterpretationAvailable(
    Object assessment,
    Object reference,
    Object value,
  ) {
    return '平均為$value，$assessment。$reference';
  }

  @override
  String get settingsTitle => '設定';

  @override
  String get settingsRecordingPrefs => '錄影偏好';

  @override
  String get settingsDefaultAngle => '預設拍攝角度';

  @override
  String get settingsDefaultAngleHint => '會預先選取在錄影頁';

  @override
  String get settingsDefaultRatio => '預設錄影比例';

  @override
  String get settingsNotifications => '通知設定';

  @override
  String get settingsAnalysisComplete => '分析完成通知';

  @override
  String get settingsAnalysisCompleteHint => '結果完成時通知我';

  @override
  String get settingsAppPrefs => 'App 偏好';

  @override
  String get settingsLanguage => '語言';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsLanguageChinese => '繁體中文';

  @override
  String get settingsDarkMode => '深色模式';

  @override
  String get settingsNavBar => '導航列';

  @override
  String get settingsNavCustomize => '快速功能按鈕';

  @override
  String get settingsNavCustomizeHint => '選擇 3 個顯示在底部導航列的捷徑';

  @override
  String get settingsNavOrderLabel => '排列順序（由左到右）';

  @override
  String get settingsSupportAbout => '支援與關於';

  @override
  String get settingsContactSupport => '聯絡客服';

  @override
  String get settingsTerms => '服務條款';

  @override
  String get settingsPrivacy => '隱私權政策';

  @override
  String get settingsAppVersion => 'App 版本';

  @override
  String get profileTitle => '個人資料';

  @override
  String get profileTapToChange => '點擊更換照片';

  @override
  String get profileName => '姓名';

  @override
  String get profileEmail => 'Email';

  @override
  String get profileSaveChanges => '儲存變更';

  @override
  String get historyScoreTrend => '跑姿參考分數趨勢';

  @override
  String get historyAllSessions => '所有紀錄';

  @override
  String get historyAllTime => '全部時間';

  @override
  String get historyLast30 => '近 30 天';

  @override
  String get historyLast90 => '近 90 天';

  @override
  String get historyNoMatch => '沒有符合篩選條件的紀錄。';

  @override
  String get historySyncError => '歷史紀錄暫時無法更新，已保留現有資料。';

  @override
  String get historySideView => '側面視角';

  @override
  String get historyPosteriorView => '後方視角';

  @override
  String get trendsLeft => '左側';

  @override
  String get trendsRight => '右側';

  @override
  String get trendsNoData => '此檢視目前沒有紀錄。';

  @override
  String get trendsAverage => '平均值';

  @override
  String get trendsSamples => '筆';

  @override
  String get trendsLoadError => '目前無法載入趨勢摘要。';

  @override
  String get helpUserGuide => '操作手冊';

  @override
  String get helpAiAssistant => 'AI 客服';

  @override
  String get helpExplainLastSession => '解釋我最近一次的紀錄';

  @override
  String get helpAskPlaceholder => '輸入您的問題...';

  @override
  String get helpAskAboutSession => '詢問某次紀錄';

  @override
  String get helpChatWelcome => '嗨！我是你的 Running Form Coach 助理。可以詢問錄影、分析結果或 App 操作。';

  @override
  String get helpChatPending => '正在取得 AI 回覆…';

  @override
  String get helpSessionNotScored => '本次尚未評分';

  @override
  String helpSessionScore(Object score) {
    return '分數：$score';
  }

  @override
  String helpSessionPrompt(Object date, Object direction, Object scoreContext) {
    return '請說明我在 $date 的 $direction 跑姿紀錄（$scoreContext）。';
  }

  @override
  String get helpScoreQuestion => '分數是怎麼計算的？';

  @override
  String get helpScorePrompt => '請說明 Running Score 的計算方式。';

  @override
  String get helpAngleQuestion => '應該使用哪個角度？';

  @override
  String get helpAnglePrompt => '我應該錄製哪個角度？';

  @override
  String get helpUploadQuestion => '影片無法上傳';

  @override
  String get helpUploadPrompt => '我的影片無法上傳。';

  @override
  String get faqGettingStarted => '開始使用';

  @override
  String get faqRecordingTips => '錄影技巧';

  @override
  String get faqUnderstandingResults => '了解分析結果';

  @override
  String get faqTroubleshooting => '問題排除';

  @override
  String get faqAppPurposeQuestion => '這個 App 有什麼功能？';

  @override
  String get faqAppPurposeAnswer =>
      'Running Form Coach 會從短影片分析跑姿量測。側面視角在資料足夠時可提供暫定的產品參考分數；它不是醫療、體能、速度或表現評分。';

  @override
  String get faqAngleQuestion => '應該從哪個角度錄影？';

  @override
  String get faqAngleAnswer =>
      '側面視角可量測膝關節屈曲、軀幹前傾、步頻與垂直振幅。後方視角可量測支撐期骨盆下降差與 2D 肩部–骨盆對角線不對稱；後者不是解剖旋轉角度。';

  @override
  String get faqEquipmentQuestion => '需要什麼器材？';

  @override
  String get faqEquipmentAnswer =>
      '只需將手機或相機放在支架上，也可請他人協助；不需要標記點或感測器。使用跑步機時可在旁邊固定拍攝。';

  @override
  String get faqRecordQuestion => '如何在 App 內錄製影片？';

  @override
  String get faqRecordAnswer =>
      '從首頁點選開始錄影，選擇視角，將手機放在距離 3–5 公尺且與髖部同高的位置，確保全身入鏡後錄製 10–30 秒。確認頁可重錄、儲存或送出分析。';

  @override
  String get faqDistanceQuestion => '相機應該距離多遠？';

  @override
  String get faqDistanceAnswer => '距離約 3–5 公尺（10–16 英尺），鏡頭與髖部同高，並確保全程能看到全身。';

  @override
  String get faqClothingQuestion => '應該穿什麼？';

  @override
  String get faqClothingAnswer => '合身衣物效果較好；寬鬆衣物可能降低關節追蹤的可靠度。';

  @override
  String get faqDurationQuestion => '影片應該多長？';

  @override
  String get faqDurationAnswer => '請以平常訓練速度穩定跑步，錄製 10–30 秒。';

  @override
  String get faqScoreQuestion => '會計算整體 Running Score 嗎？';

  @override
  String get faqScoreAnswer => '側面視角在可用加權覆蓋率達 85% 時，可提供暫定的產品參考分數。它不是醫療或傷害風險分數。';

  @override
  String get faqStatusQuestion => '狀態標籤代表什麼？';

  @override
  String get faqStatusAnswer =>
      '「已量測」表示後端產生了數值，不代表好或壞。「資料不足」表示可靠證據不足，App 不會以 0 取代。';

  @override
  String get faqMetricsQuestion => '為什麼只看到部分指標？';

  @override
  String get faqMetricsAnswer => '側面視角有五項側面量測；後方視角顯示支撐期骨盆下降差與 2D 軀幹旋轉不對稱比例。';

  @override
  String get faqPoseQuestion => 'App 無法偵測我的姿勢。';

  @override
  String get faqPoseAnswer => '請確保全身入鏡、光線充足且衣物與背景有對比；需要時將相機再往後移。';

  @override
  String get faqUploadQuestion => '影片無法上傳。';

  @override
  String get faqUploadAnswer =>
      '請使用 200 MB 以下的 MP4 或 MOV 檔案。連線較慢時可改用 Wi-Fi 重試。';

  @override
  String get faqDeleteQuestion => '可以刪除過去的紀錄嗎？';

  @override
  String get faqDeleteAnswer => '目前尚無法從 App 刪除；如需移除紀錄，請聯絡客服。';

  @override
  String get tierGood => '良好';

  @override
  String get tierFormScore => '產品參考';

  @override
  String get tierFair => '尚可';

  @override
  String get tierNeedsWork => '待加強';

  @override
  String get statusGood => '良好';

  @override
  String get statusMeasured => '已量測';

  @override
  String get statusModerate => '普通';

  @override
  String get statusSlightlyHigh => '偏高';

  @override
  String get statusInsufficientData => '資料不足';

  @override
  String get statusReference => '參考';

  @override
  String get statusAttention => '注意';

  @override
  String get statusPriorityReview => '優先檢視';

  @override
  String get resultInsufficientTip =>
      '有效 landmark 資料不足，暫時無法解讀此指標。請確認全身清楚入鏡後重新錄製影片。';

  @override
  String get resultMeasurementTip => '此量測與可用的跑姿總分皆由後端產品參考演算法提供。';

  @override
  String get captureAutoLabel => '自動偵測';

  @override
  String get capturePosteriorLabel => '後方視角';

  @override
  String get captureSideLeftLabel => '側面視角—面向左方';

  @override
  String get captureSideRightLabel => '側面視角—面向右方';

  @override
  String get captureAutoSubtitle => '從影片自動辨識後方或側面方向';

  @override
  String get capturePosteriorSubtitle => '骨盆傾斜 · 軀幹旋轉';

  @override
  String get captureSideLeftSubtitle => '跑者面向畫面左側';

  @override
  String get captureSideRightSubtitle => '跑者面向畫面右側';

  @override
  String get captureNotSureInfo => '不確定該怎麼選？側面視角量測膝關節屈曲度與步頻；後方視角量測骨盆傾斜與軀幹旋轉。';

  @override
  String get captureStartAnalysis => '開始跑姿分析';

  @override
  String get captureRecordVideo => '即時錄影';

  @override
  String get captureRecordVideoSubtitle => '使用手機相機錄製 10–30 秒影片';

  @override
  String get captureUploadVideo => '上傳影片';

  @override
  String get captureUploadVideoSubtitle => '選取已錄製的 10–30 秒影片';

  @override
  String get errorGeneric => '發生問題，請再試一次。';

  @override
  String get errorAnalysisVideoMissing => '影片已無法使用，請重新選取或錄製。';

  @override
  String get errorAnalysisFailed => '無法分析影片，請再試一次。';

  @override
  String get errorNetworkUnavailable => '目前無法連線，請檢查網路後重試。';

  @override
  String get errorBackendUnavailable => 'Running Form Coach 服務暫時無法使用。';

  @override
  String get errorConnectionInterrupted => '連線已中斷，請再試一次。';

  @override
  String get errorUploadInterrupted => '影片上傳中斷，請再試一次。';

  @override
  String get errorAnalysisTimeout => '分析時間過長，請檢查網路後重試。';

  @override
  String get errorInvalidResponse => '服務回傳非預期資料，請再試一次。';

  @override
  String get errorHistoryFailed => '無法載入歷史紀錄，請再試一次。';

  @override
  String get errorHistoryTimeout => '歷史紀錄載入逾時，請再試一次。';

  @override
  String get errorInvalidHistoryResponse => '歷史紀錄資料暫時無法使用。';

  @override
  String get errorTrendsFailed => '無法載入趨勢，請再試一次。';

  @override
  String get errorTrendsTimeout => '趨勢載入逾時，請再試一次。';

  @override
  String get errorInvalidTrendsResponse => '趨勢資料暫時無法使用。';

  @override
  String get errorChatFailed => 'AI 客服暫時無法回覆，請再試一次。';

  @override
  String get errorChatTimeout => 'AI 客服回覆時間較長，請再試一次。';

  @override
  String get errorAnalysisUserIdRequired => '無法取得 App 安裝識別碼，請重新啟動後再試。';

  @override
  String get errorAnalysisVideoRequired => '請先選取或錄製影片再進行分析。';

  @override
  String errorAnalysisInvalidView(String view) {
    return '不支援攝影視角「$view」。';
  }

  @override
  String get errorAnalysisInvalidFacing => '請選擇跑者面向左方或右方。';

  @override
  String get errorAnalysisInvalidInput => '所選影片或裁切區間無效。';

  @override
  String get errorAnalysisServiceUnavailable => '分析服務暫時無法使用，請稍後再試。';

  @override
  String get errorAnalysisVideoNotFound => '找不到這部分析影片。';

  @override
  String get errorAnalysisVideoExpired => '這部分析影片已過期。';

  @override
  String get errorAnalysisVideoUnavailable => '這部分析影片目前無法播放。';

  @override
  String get errorPdfFailed => '無法建立 PDF，請再試一次。';
}
