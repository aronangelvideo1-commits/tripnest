import 'dart:convert';

class Session {
  final String uid;
  final String email;
  final String idToken;
  final String refreshToken;
  final int expiresAt; // epoch millis

  const Session({
    required this.uid,
    required this.email,
    required this.idToken,
    required this.refreshToken,
    required this.expiresAt,
  });

  /// Treat the token as expired 60 s early to avoid races.
  bool isExpired([int? nowMs]) => (nowMs ?? DateTime.now().millisecondsSinceEpoch) >= expiresAt - 60000;

  Map<String, dynamic> toMap() => {
        'uid': uid,
        'email': email,
        'idToken': idToken,
        'refreshToken': refreshToken,
        'expiresAt': expiresAt,
      };

  String toJson() => jsonEncode(toMap());

  factory Session.fromMap(Map<String, dynamic> m) => Session(
        uid: m['uid'] as String,
        email: m['email'] as String,
        idToken: m['idToken'] as String,
        refreshToken: m['refreshToken'] as String,
        expiresAt: m['expiresAt'] as int,
      );

  factory Session.fromJson(String s) => Session.fromMap(jsonDecode(s) as Map<String, dynamic>);
}
