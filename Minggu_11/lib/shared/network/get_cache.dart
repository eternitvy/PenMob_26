import 'package:dio/dio.dart';

class GetCache {
  GetCache({this.maxAge = const Duration(minutes: 5)});

  final Duration maxAge;
  final Map<String, _CacheEntry> _entries = {};

  Interceptor interceptor() {
    return InterceptorsWrapper(
      onRequest: (options, handler) {
        if (options.method.toUpperCase() != 'GET') {
          handler.next(options);
          return;
        }
        final key = _key(options);
        final entry = _entries[key];
        if (entry != null && !entry.isExpired(maxAge)) {
          handler.resolve(entry.response);
          return;
        }
        handler.next(options);
      },
      onResponse: (response, handler) {
        if (response.requestOptions.method.toUpperCase() == 'GET') {
          final statusCode = response.statusCode ?? 0;
          if (statusCode >= 200 && statusCode < 300) {
            _entries[_key(response.requestOptions)] = _CacheEntry(response);
          }
        }
        handler.next(response);
      },
      onError: (error, handler) {
        final isNetworkError =
            error.type != DioExceptionType.badResponse &&
            error.requestOptions.method.toUpperCase() == 'GET';
        if (isNetworkError) {
          final entry = _entries[_key(error.requestOptions)];
          if (entry != null) {
            handler.resolve(entry.response);
            return;
          }
        }
        handler.next(error);
      },
    );
  }

  void clear() => _entries.clear();

  String _key(RequestOptions options) {
    final uri = options.uri;
    return uri.toString();
  }
}

class _CacheEntry {
  _CacheEntry(this.response) : cachedAt = DateTime.now();

  final Response<dynamic> response;
  final DateTime cachedAt;

  bool isExpired(Duration maxAge) =>
      DateTime.now().difference(cachedAt) > maxAge;
}
