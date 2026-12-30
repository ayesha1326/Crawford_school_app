import 'dart:js_interop';

@JS('window.open')
external void _jsWindowOpen(String url, String target);

Future<bool> openExternalUrl(String url) async {
  final trimmed = url.trim();
  if (trimmed.isEmpty) return false;
  _jsWindowOpen(trimmed, '_blank');
  return true;
}
