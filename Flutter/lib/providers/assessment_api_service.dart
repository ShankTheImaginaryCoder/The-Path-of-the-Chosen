import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class AssessmentApiService {
  static const String _baseUrl =
      'https://the-path-of-the-chosen.onrender.com/api';

  // ── Key used to persist the latest recommendations locally ──────────────
  static const String _recommendationsCacheKey =
      'cached_recommendations_json';

  // ── Grade level string → backend enum ───────────────────────────────────
  static String _mapGradeLevel(String selectedLevel) {
    switch (selectedLevel.trim().toLowerCase()) {
      case '10th grade':
      case '11th grade':
      case '12th grade':
      case 'high school':
        return 'HIGH_SCHOOL';
      case 'undergraduate':
      case 'college':
        return 'UNDERGRADUATE';
      case 'postgraduate':
      case 'graduate':
        return 'POSTGRADUATE';
      default:
        // Fallback: upper-snake-case whatever was passed
        return selectedLevel.toUpperCase().replaceAll(' ', '_');
    }
  }

  // ── Build the tier-specific data key & value ─────────────────────────────
  //
  // The backend expects one of:
  //   tier_1_data, tier_2_data, tier_3_data
  //
  // The inner shape is kept flexible — we convert your QA list into a
  // structured map that the backend accepts.
  static Map<String, dynamic> _buildTierData({
    required int tier,
    required List<Map<String, dynamic>> qa,
  }) {
    // Convert the QA list into named fields the backend understands.
    // Tier 1 → favorite_subjects + hobbies (derived from answers)
    // Tier 2 → preferred_work_environment + other answers
    // Tier 3 → clarifications (free-text / last answer used as summary)
    switch (tier) {
      case 1:
        return {
          'tier_1_data': {
            'qa': qa, // full QA kept for backend validation
            'favorite_subjects': _extractAnswers(qa, from: 0, count: 3),
            'hobbies': _extractAnswers(qa, from: 3, count: 3),
          },
        };
      case 2:
        return {
          'tier_2_data': {
            'qa': qa,
            'preferred_work_environment':
                qa.isNotEmpty ? (qa.first['answer'] ?? '') : '',
          },
        };
      case 3:
        return {
          'tier_3_data': {
            'qa': qa,
            'clarifications':
                qa.isNotEmpty ? (qa.last['answer'] ?? '') : '',
          },
        };
      default:
        throw AssessmentApiException(
          statusCode: 0,
          message: 'Invalid tier: $tier. Must be 1, 2, or 3.',
        );
    }
  }

  // Safely extracts a slice of answers from the QA list.
  static List<String> _extractAnswers(
    List<Map<String, dynamic>> qa, {
    required int from,
    required int count,
  }) {
    final end = (from + count).clamp(0, qa.length);
    return qa
        .sublist(from.clamp(0, qa.length), end)
        .map((e) => e['answer']?.toString() ?? '')
        .where((a) => a.isNotEmpty)
        .toList();
  }

  // ── Resolves the Firebase ID token ──────────────────────────────────────
  static Future<String?> _getToken() async {
    final user = FirebaseAuth.instance.currentUser;
    return user?.getIdToken();
  }

  // ── Shared header builder ────────────────────────────────────────────────
  static Future<Map<String, String>> _buildHeaders() async {
    final token = await _getToken();
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  // ═══════════════════════════════════════════════════════════════════════
  //  PUBLIC: Submit Assessment (Tier 1 / 2 / 3)
  // ═══════════════════════════════════════════════════════════════════════

  /// Sends completed assessment data to the backend.
  ///
  /// [tier]            : 1, 2, or 3
  /// [selectedLevel]   : "10th Grade" / "12th Grade" / "Undergraduate" etc.
  /// [answers]         : Map of question index → selected answer string
  /// [questions]       : Full question list (to map index → question text)
  ///
  /// Returns the decoded response body as a Map, or throws [AssessmentApiException].
  static Future<Map<String, dynamic>> submitAssessment({
    required int tier,
    required String selectedLevel,
    required Map<int, String> answers,
    required List<Map<String, dynamic>> questions,
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    // ── Build QA list ──────────────────────────────────────────────────
    final List<Map<String, dynamic>> qa = answers.entries.map((entry) {
      final index = entry.key;
      final question = index < questions.length ? questions[index] : null;
      final options = question?['options'];
      return {
        'question': question?['question'] ?? '',
        'type': question?['type'] ?? 'mcq',
        'category': question?['category'] ?? '',
        'options': options is List ? options : const <dynamic>[],
        'answer': entry.value,
      };
    }).toList();

    // ── Build final payload ────────────────────────────────────────────
    //
    // Requested shape:
    // {
    //   "tier": 1,
    //   "selected_level": "Undergraduate",
    //   "uid": "...",
    //   "timestamp": "...",
    //   "qa": [ ... ]
    // }
    final Map<String, dynamic> payload = {
      'tier': tier,
      'grade_level': _mapGradeLevel(selectedLevel),
      'uid': user?.uid ?? 'anonymous',
      'timestamp': DateTime.now().toUtc().toIso8601String(),
      'qa': qa,
    };

    _logPayload(tier, payload);

    // ── Endpoint: POST /api/assessments/tier/{tier} ────────────────────
    final uri = Uri.parse('$_baseUrl/assessments/tier/$tier');
    final headers = await _buildHeaders();

    print('[AssessmentApiService] Sending assessment data to: $uri');

    final response = await http.post(
      uri,
      headers: headers,
      body: jsonEncode(payload),
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      _logJsonChunks('Received response (Tier $tier)', decoded);
      debugPrint('[AssessmentApiService] Tier $tier submitted successfully.');
      return decoded;
    } else {
      final errorBody = response.body;
      debugPrint('[AssessmentApiService] ❌ Tier $tier failed:');
      debugPrint('[AssessmentApiService]   Status: ${response.statusCode}');
      debugPrint('[AssessmentApiService]   Body: $errorBody');
      throw AssessmentApiException(
        statusCode: response.statusCode,
        message: _parseError(errorBody),
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════════════
  //  PUBLIC: Get Latest Recommendations
  // ═══════════════════════════════════════════════════════════════════════

  /// Fetches the latest validated recommendations from the backend.
  ///
  /// The response JSON is also persisted locally via SharedPreferences so
  /// your UI can load it instantly on the next cold start (replacing
  /// whatever dummy data you had before).
  ///
  /// Returns the decoded recommendations map, or throws [AssessmentApiException].
  static Future<Map<String, dynamic>> getRecommendations() async {
    final uri = Uri.parse('$_baseUrl/assessments/recommendations');
    final headers = await _buildHeaders();

    print('[AssessmentApiService] Fetching recommendations from: $uri');

    final response = await http.get(uri, headers: headers);

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      _logJsonChunks('Received recommendations', decoded);

      // ── Persist to local cache (replaces dummy data) ─────────────────
      await _saveRecommendationsLocally(decoded);
      debugPrint('[AssessmentApiService] Recommendations fetched & cached.');

      return decoded;
    } else {
      print('[AssessmentApiService] Recommendations fetch failed with status ${response.statusCode}: ${response.body}');
      throw AssessmentApiException(
        statusCode: response.statusCode,
        message: _parseError(response.body),
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════════════
  //  PUBLIC: Load Cached Recommendations (offline / first paint)
  // ═══════════════════════════════════════════════════════════════════════

  /// Returns the last recommendations JSON saved locally.
  /// Returns `null` if nothing has been cached yet.
  ///
  /// Use this to populate your UI immediately while a fresh
  /// [getRecommendations()] call is in-flight.
  static Future<Map<String, dynamic>?> getCachedRecommendations() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_recommendationsCacheKey);
      if (raw == null || raw.isEmpty) return null;
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (e) {
      debugPrint('[AssessmentApiService] Cache read error: $e');
      return null;
    }
  }

  // ── Persist JSON to SharedPreferences ───────────────────────────────────
  static Future<void> _saveRecommendationsLocally(
      Map<String, dynamic> data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_recommendationsCacheKey, jsonEncode(data));
    } catch (e) {
      debugPrint('[AssessmentApiService] Cache write error: $e');
    }
  }

  // ── Error parser ─────────────────────────────────────────────────────────
  static String _parseError(String body) {
    try {
      final decoded = jsonDecode(body);
      return decoded['message'] ?? decoded['error'] ?? 'Unknown error';
    } catch (_) {
      return body.isNotEmpty ? body : 'Server error';
    }
  }

  // ── Payload logger (debug only, chunked to avoid truncation) ─────────────
  static void _logPayload(int tier, Map<String, dynamic> payload) {
    if (!kDebugMode) return;
    final pretty = const JsonEncoder.withIndent('  ').convert(payload);
    debugPrint('--- Tier $tier Payload Start ---');
    const chunkSize = 900;
    for (var i = 0; i < pretty.length; i += chunkSize) {
      final end =
          (i + chunkSize < pretty.length) ? i + chunkSize : pretty.length;
      debugPrint(pretty.substring(i, end));
    }
    debugPrint('--- Tier $tier Payload End ---');
  }

  static void _logJsonChunks(String label, Map<String, dynamic> data) {
    final pretty = const JsonEncoder.withIndent('  ').convert(data);
    print('--- $label Start ---');
    const chunkSize = 900;
    for (var i = 0; i < pretty.length; i += chunkSize) {
      final end = (i + chunkSize < pretty.length) ? i + chunkSize : pretty.length;
      print(pretty.substring(i, end));
    }
    print('--- $label End ---');
  }
}

// ── Custom exception ──────────────────────────────────────────────────────
class AssessmentApiException implements Exception {
  final int statusCode;
  final String message;

  const AssessmentApiException({
    required this.statusCode,
    required this.message,
  });

  @override
  String toString() => 'AssessmentApiException [$statusCode]: $message';
}