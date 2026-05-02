import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Handles persistent session storage for login/logout.
/// Stores user session as JSON in SharedPreferences under 'user_session'.
class SessionManager {
  static const String _sessionKey = 'user_session';

  /// Save session data (userId, email, token) as JSON string.
  static Future<void> saveSession({
    required String userId,
    required String email,
    String? token,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final session = {
      'userId': userId,
      'email': email,
      if (token != null) 'token': token,
    };
    await prefs.setString(_sessionKey, jsonEncode(session));
  }

  /// Load session data from SharedPreferences. Returns null if not found.
  static Future<Map<String, dynamic>?> loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_sessionKey);
    if (jsonStr == null) return null;
    return jsonDecode(jsonStr) as Map<String, dynamic>;
  }

  /// Clear session data from SharedPreferences.
  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionKey);
  }
}
