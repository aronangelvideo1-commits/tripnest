import 'package:shared_preferences/shared_preferences.dart';

import '../remote/api_exception.dart';
import '../remote/firebase_auth_api.dart';
import '../remote/session.dart';

/// Keeps the signed-in session on the device so the app still opens
/// (and works offline) after a restart without any network.
class AuthRepository {
  AuthRepository(this._api, this._prefs);

  final FirebaseAuthApi _api;
  final SharedPreferences _prefs;
  static const _key = 'session';

  Session? _current;

  Session? loadSession() {
    final raw = _prefs.getString(_key);
    if (raw == null) return null;
    try {
      return _current = Session.fromJson(raw);
    } catch (_) {
      _prefs.remove(_key);
      return null;
    }
  }

  Future<Session> register(String email, String password) async =>
      _store(await _api.signUp(email.trim(), password));

  Future<Session> login(String email, String password) async =>
      _store(await _api.signIn(email.trim(), password));

  /// Returns a token that is valid now, refreshing it when needed.
  /// Throws [ApiException] (isNetwork == true) when refresh is impossible offline.
  Future<Session> validSession({bool forceRefresh = false}) async {
    final s = _current ?? loadSession();
    if (s == null) throw const ApiException('Not signed in', statusCode: 401);
    if (!forceRefresh && !s.isExpired()) return s;
    return _store(await _api.refresh(s));
  }

  Future<void> logout() async {
    _current = null;
    await _prefs.remove(_key);
  }

  Future<Session> _store(Session s) async {
    _current = s;
    await _prefs.setString(_key, s.toJson());
    return s;
  }
}
