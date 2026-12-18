import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/app_config.dart';
import 'api_exception.dart';
import 'http_helper.dart';
import 'session.dart';

/// Supplies a valid session; [forceRefresh] is used after a 401.
typedef SessionProvider = Future<Session> Function({bool forceRefresh});

/// REST client for the Firebase Realtime Database.
///
///   GET    /users/{uid}/{collection}.json         -> list a collection
///   PUT    /users/{uid}/{collection}/{id}.json    -> create / replace a record
///   DELETE /users/{uid}/{collection}/{id}.json    -> delete a record
///
/// Every call is authenticated with `?auth=<idToken>`; database rules limit a
/// user to their own `/users/{uid}` subtree.
class RtdbApi {
  RtdbApi(this._client, this._session);

  final http.Client _client;
  final SessionProvider _session;

  Future<Map<String, dynamic>> getCollection(String collection) async {
    final res = await _send('GET', collection, null);
    final body = decodeBody(res);
    if (body == null) return {}; // empty collection => JSON null
    if (body is! Map) throw ApiException('Unexpected data format', statusCode: res.statusCode);
    return Map<String, dynamic>.from(body);
  }

  Future<void> put(String collection, String id, Map<String, dynamic> data) async {
    await _send('PUT', '$collection/$id', jsonEncode(data));
  }

  Future<void> delete(String collection, String id) async {
    await _send('DELETE', '$collection/$id', null);
  }

  Future<http.Response> _send(String method, String path, String? body, {bool retried = false}) async {
    final session = await _session(forceRefresh: retried);
    final uri = Uri.parse(
      '${AppConfig.databaseUrl}/users/${session.uid}/$path.json?auth=${session.idToken}',
    );
    final res = await guardedRequest(() {
      switch (method) {
        case 'GET':
          return _client.get(uri);
        case 'PUT':
          return _client.put(uri, headers: {'Content-Type': 'application/json'}, body: body);
        case 'DELETE':
          return _client.delete(uri);
        default:
          throw ArgumentError('Unsupported method $method');
      }
    });

    if (res.statusCode == 401 && !retried) {
      return _send(method, path, body, retried: true); // refresh token and retry once
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(_message(res), statusCode: res.statusCode);
    }
    return res;
  }

  String _message(http.Response r) {
    switch (r.statusCode) {
      case 401:
      case 403:
        return 'Not authorised. Check database rules or sign in again';
      case 404:
        return 'Database not found. Check DATABASE_URL';
      case 429:
        return 'Too many requests. Try again shortly';
      default:
        return 'Server error (${r.statusCode})';
    }
  }
}
