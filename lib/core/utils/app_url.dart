import '../constants/api_constants.dart';

class AppUrl {
  AppUrl._();

  static String resolveMedia(String? value) {
    final rawUrl = value?.trim() ?? '';
    if (rawUrl.isEmpty) return '';

    final parsedUrl = Uri.tryParse(rawUrl);
    if (parsedUrl != null && parsedUrl.hasScheme && parsedUrl.host.isNotEmpty) {
      return parsedUrl.replace(path: _normalizePath(parsedUrl.path)).toString();
    }

    final baseUri = Uri.tryParse(ApiConstant.baseUrl);
    if (baseUri == null || !baseUri.hasScheme || baseUri.host.isEmpty) {
      return '';
    }

    final origin = baseUri.replace(path: '/', query: null, fragment: null);
    final relativeUri = Uri.tryParse(rawUrl);
    if (relativeUri == null) return '';
    return origin
        .resolveUri(relativeUri.replace(path: _normalizePath(relativeUri.path)))
        .toString();
  }

  static String _normalizePath(String path) =>
      path.replaceAll(RegExp(r'/+'), '/');
}
