/// Upgrades plain `http://` to `https://` so API keys are never sent in clear
/// text. Loopback addresses stay as typed.
String secureUrl(String url) {
  final uri = Uri.tryParse(url.trim());
  if (uri == null || uri.scheme != 'http') return url.trim();
  if (const {'localhost', '127.0.0.1', '::1'}.contains(uri.host)) {
    return url.trim();
  }
  return uri.replace(scheme: 'https').toString();
}
