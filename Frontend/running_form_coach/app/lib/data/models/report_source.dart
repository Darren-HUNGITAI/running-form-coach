enum ReportSource {
  llm,
  mixed,
  fallback,
  unknown;

  factory ReportSource.fromApi(Object? value) {
    return switch (value) {
      'llm' => ReportSource.llm,
      'mixed' => ReportSource.mixed,
      'fallback' => ReportSource.fallback,
      _ => ReportSource.unknown,
    };
  }

  bool get usesSystemSuggestion => this != ReportSource.llm;
}
