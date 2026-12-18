import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/app_config.dart';
import 'api_exception.dart';
import 'http_helper.dart';
import 'session.dart';

/// Firebase Authentication through its public REST API (no native plugin):
///   POST identitytoolkit.googleapis.com/v1/accounts:signUp
///   POST identitytoolkit.googleapis.com/v1/accounts:signInWithPassword
///   POST securetoken.googleapis.com/v1/token   (refresh)
class FirebaseAuthApi {
  FirebaseAuthApi(this._client);

  final http.Client _client;

  static const _idToolkit = 'https://identitytoolkit.googleapis.com/v1';

  Future<Session> signUp(String email, String password) =>
      _credentialsCall('accounts:signUp', email, password);

  Future<Session> signIn(String email, String password) =>
      _credentialsCall('accounts:signInWithPassword', email, password);

  Future<Session> _credentialsCall(String endpoint, String email, String password) async {
    final uri = Uri.parse('$_idToolkit/$endpoint?key=${AppConfig.firebaseApiKey}');
    final res = await guardedRequest(
      () => _client.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password, 'returnSecureToken': true}),
      ),
    );
    final body = decodeBody(res);
    if (res.statusCode != 200) throw _mapError(body, res.statusCode);
    final m = body as Map<String, dynamic>;
    return Session(
      uid: m['localId'] as String,
      email: (m['email'] ?? email) as String,
      idToken: m['idToken'] as String,
      refreshToken: m['refreshToken'] as String,
      expiresAt: _expiry(m['expiresIn']),
    );
  }

  Future<Session> refresh(Session old) async {
    final uri = Uri.parse('https://securetoken.googleapis.com/v1/token?key=${AppConfig.firebaseApiKey}');
    final res = await guardedRequest(
      () => _client.post(
        uri,
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {'grant_type': 'refresh_token', 'refresh_token': old.refreshToken},
      ),
    );
    final body = decodeBody(res);
    if (res.statusCode != 200) throw _mapError(body, res.statusCode);
    final m = body as Map<String, dynamic>;
    return Session(
      uid: old.uid,
      email: old.email,
      idToken: m['id_token'] as String,
      refreshToken: (m['refresh_token'] ?? old.refreshToken) as String,
      expiresAt: _expiry(m['expires_in']),
    );
  }

  static int _expiry(dynamic expiresIn) {
    final seconds = int.tryParse('$expiresIn') ?? 3600;
    return DateTime.now().millisecondsSinceEpoch + seconds * 1000;
  }

  static ApiException _mapError(dynamic body, int status) {
    String code = 'UNKNOWN';
    if (body is Map && body['error'] is Map) {
      code = '${(body['error'] as Map)['message']}';
    }
    final key = code.split(' ').first; // e.g. "WEAK_PASSWORD : Password should..."
    switch (key) {
      case 'EMAIL_EXISTS':
        return ApiException('This email is already registered', statusCode: status);
      case 'EMAIL_NOT_FOUND':
      case 'INVALID_PASSWORD':
      case 'INVALID_LOGIN_CREDENTIALS':
        return ApiException('Incorrect email or password', statusCode: status);
      case 'WEAK_PASSWORD':
        return ApiException('Password is too weak (min 6 characters)', statusCode: status);
      case 'INVALID_EMAIL':
        return ApiException('Enter a valid email address', statusCode: status);
      case 'USER_DISABLED':
        return ApiException('This account has been disabled', statusCode: status);
      case 'TOO_MANY_ATTEMPTS_TRY_LATER':
        return ApiException('Too many attempts. Try again later', statusCode: status);
      case 'TOKEN_EXPIRED':
      case 'INVALID_REFRESH_TOKEN':
        return ApiException('Session expired. Please sign in again', statusCode: 401);
      case 'API_KEY_NOT_VALID.':
      case 'API_KEY_INVALID':
        return ApiException('Invalid Firebase API key in app configuration', statusCode: status);
      default:
        return ApiException('Authentication failed ($code)', statusCode: status);
    }
  }
}
