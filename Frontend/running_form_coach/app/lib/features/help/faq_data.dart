class FaqEntry {
  const FaqEntry(this.questionKey, this.answerKey);

  final String questionKey;
  final String answerKey;
}

class FaqSection {
  const FaqSection(this.titleKey, this.entries);

  final String titleKey;
  final List<FaqEntry> entries;
}

const List<FaqSection> faqSections = [
  FaqSection('faq.gettingStarted', [
    FaqEntry('faq.appPurposeQuestion', 'faq.appPurposeAnswer'),
    FaqEntry('faq.angleQuestion', 'faq.angleAnswer'),
    FaqEntry('faq.equipmentQuestion', 'faq.equipmentAnswer'),
  ]),
  FaqSection('faq.recordingTips', [
    FaqEntry('faq.recordQuestion', 'faq.recordAnswer'),
    FaqEntry('faq.distanceQuestion', 'faq.distanceAnswer'),
    FaqEntry('faq.clothingQuestion', 'faq.clothingAnswer'),
    FaqEntry('faq.durationQuestion', 'faq.durationAnswer'),
  ]),
  FaqSection('faq.understandingResults', [
    FaqEntry('faq.scoreQuestion', 'faq.scoreAnswer'),
    FaqEntry('faq.statusQuestion', 'faq.statusAnswer'),
    FaqEntry('faq.metricsQuestion', 'faq.metricsAnswer'),
  ]),
  FaqSection('faq.troubleshooting', [
    FaqEntry('faq.poseQuestion', 'faq.poseAnswer'),
    FaqEntry('faq.uploadQuestion', 'faq.uploadAnswer'),
    FaqEntry('faq.deleteQuestion', 'faq.deleteAnswer'),
  ]),
];
