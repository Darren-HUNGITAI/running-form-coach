/// Local development is the safe default. Deployments can override this value with
/// `--dart-define=API_BASE_URL=https://api.example`.
const _configuredApiBaseUrl = String.fromEnvironment('API_BASE_URL');

final apiBaseUrl = _configuredApiBaseUrl.isNotEmpty
    ? _configuredApiBaseUrl
    : 'http://127.0.0.1:8000';

Uri? resolveApiUrl(Object? value) {
  if (value is! String || value.trim().isEmpty) return null;
  final uri = Uri.parse(value.trim());
  if (uri.hasScheme) return uri;
  return Uri.parse(apiBaseUrl).resolveUri(uri);
}
