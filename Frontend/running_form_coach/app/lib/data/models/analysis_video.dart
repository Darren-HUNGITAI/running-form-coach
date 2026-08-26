enum AnalysisVideoStatus {
  available,
  expired,
  unavailable,
  unknown;

  factory AnalysisVideoStatus.fromApi(Object? value) {
    return switch (value) {
      'available' => AnalysisVideoStatus.available,
      'expired' => AnalysisVideoStatus.expired,
      'unavailable' => AnalysisVideoStatus.unavailable,
      _ => AnalysisVideoStatus.unknown,
    };
  }
}

class AnalysisVideoMetadata {
  const AnalysisVideoMetadata({
    this.status = AnalysisVideoStatus.unknown,
    this.url,
    this.expiresAt,
  });

  final AnalysisVideoStatus status;
  final Uri? url;
  final DateTime? expiresAt;

  factory AnalysisVideoMetadata.fromApi(
    Map<String, dynamic> json, {
    required Uri? Function(Object? value) resolveUrl,
  }) {
    final rawExpiresAt = json['analysis_video_expires_at'];
    return AnalysisVideoMetadata(
      status: AnalysisVideoStatus.fromApi(json['analysis_video_status']),
      url: resolveUrl(json['analysis_video_url']),
      expiresAt: rawExpiresAt is String
          ? DateTime.tryParse(rawExpiresAt)
          : null,
    );
  }
}
