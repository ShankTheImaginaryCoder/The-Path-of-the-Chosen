import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// Assessment Service for Tier 1, 2, and 3 submissions.
/// 
/// This service handles posting tier assessment data to the backend
/// and retrieving career recommendations from the ML pipeline.
/// 
/// Flow:
/// 1. User completes Tier 1 → submitTier1()
/// 2. User completes Tier 2 → submitTier2() (requires Tier 1)
/// 3. User completes Tier 3 → submitTier3() (requires Tier 1 + 2)
/// 
/// Get recommendations:
/// - getLatestRecommendations() → Most recent tier result
class AssessmentService {
  static const String baseUrl = "http://10.0.2.2:5000/api";

  static Future<String?> _getToken() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    return await user.getIdToken();
  }

  /// Log API requests for debugging
  static void _logRequest(String method, String endpoint, [dynamic body]) {
    debugPrint('[ASSESSMENT API REQUEST] $method $endpoint');
    if (body != null) debugPrint('[ASSESSMENT REQUEST BODY] ${jsonEncode(body)}');
  }

  /// Log API responses for debugging
  static void _logResponse(String method, String endpoint, http.Response resp) {
    debugPrint('[ASSESSMENT API RESPONSE] $method $endpoint (${resp.statusCode})');
    debugPrint('[ASSESSMENT RESPONSE BODY] ${resp.body}');
  }

  /// Make an authorized POST request
  static Future<http.Response> _authorizedPost(
      String endpoint, Map<String, dynamic> body) async {
    final token = await _getToken();
    final url = Uri.parse("$baseUrl$endpoint");
    _logRequest('POST', endpoint, body);
    
    final resp = await http.post(
      url,
      headers: {
        if (token != null) "Authorization": "Bearer $token",
        "Content-Type": "application/json",
      },
      body: jsonEncode(body),
    );
    
    _logResponse('POST', endpoint, resp);
    return resp;
  }

  /// Make an authorized GET request
  static Future<http.Response> _authorizedGet(String endpoint) async {
    final token = await _getToken();
    final url = Uri.parse("$baseUrl$endpoint");
    _logRequest('GET', endpoint);
    
    final resp = await http.get(
      url,
      headers: {
        if (token != null) "Authorization": "Bearer $token",
        "Content-Type": "application/json",
      },
    );
    
    _logResponse('GET', endpoint, resp);
    return resp;
  }

  /// Parse a response that follows the standard format:
  /// {
  ///   "success": true|false,
  ///   "data": {...},
  ///   "error": {...}
  /// }
  static Map<String, dynamic> _parseResponse(http.Response resp) {
    if (resp.body.isEmpty) {
      throw Exception('Empty response from server');
    }
    
    try {
      return jsonDecode(resp.body) as Map<String, dynamic>;
    } catch (e) {
      throw Exception('Failed to parse response: $e');
    }
  }

  // ========================
  // Tier Submissions
  // ========================

  /// Submit Tier 1 Assessment (Foundational)
  /// 
  /// @param gradeLevel - One of: MIDDLE_SCHOOL, HIGH_SCHOOL, UNDERGRAD
  /// @param tier1Data - User answers for tier 1 questions
  /// @returns Recommendations with career paths and insights
  /// @throws Exception with error code and message if submission fails
  static Future<Map<String, dynamic>> submitTier1({
    required String gradeLevel,
    required Map<String, dynamic> tier1Data,
  }) async {
    final body = {
      "grade_level": gradeLevel,
      "tier_1_data": tier1Data,
    };

    try {
      final resp = await _authorizedPost("/assessments/tier/1", body);
      final parsed = _parseResponse(resp);

      if (resp.statusCode == 200 && parsed['success'] == true) {
        return parsed['data'] as Map<String, dynamic>;
      } else {
        // Handle error response
        final error = parsed['error'] as Map<String, dynamic>;
        final errorCode = error['code'] ?? 'UNKNOWN_ERROR';
        final errorMsg = error['message'] ?? 'Failed to submit Tier 1 assessment';
        throw Exception('[$errorCode] $errorMsg');
      }
    } on http.ClientException catch (e) {
      throw Exception('Network error: ${e.message}');
    } catch (e) {
      rethrow;
    }
  }

  /// Submit Tier 2 Assessment (Advanced)
  /// 
  /// REQUIRES: Tier 1 must be completed first
  /// 
  /// @param gradeLevel - One of: MIDDLE_SCHOOL, HIGH_SCHOOL, UNDERGRAD
  /// @param tier2Data - User answers for tier 2 questions
  /// @returns Updated recommendations based on Tier 1 + Tier 2 data
  /// @throws Exception with error code if prerequisites not met
  static Future<Map<String, dynamic>> submitTier2({
    required String gradeLevel,
    required Map<String, dynamic> tier2Data,
  }) async {
    final body = {
      "grade_level": gradeLevel,
      "tier_2_data": tier2Data,
    };

    try {
      final resp = await _authorizedPost("/assessments/tier/2", body);
      final parsed = _parseResponse(resp);

      if (resp.statusCode == 200 && parsed['success'] == true) {
        return parsed['data'] as Map<String, dynamic>;
      } else {
        final error = parsed['error'] as Map<String, dynamic>;
        final errorCode = error['code'] ?? 'UNKNOWN_ERROR';
        final errorMsg = error['message'] ?? 'Failed to submit Tier 2 assessment';
        throw Exception('[$errorCode] $errorMsg');
      }
    } on http.ClientException catch (e) {
      throw Exception('Network error: ${e.message}');
    } catch (e) {
      rethrow;
    }
  }

  /// Submit Tier 3 Assessment (Clarifications & Refinement)
  /// 
  /// REQUIRES: Both Tier 1 and Tier 2 must be completed first
  /// 
  /// @param gradeLevel - One of: MIDDLE_SCHOOL, HIGH_SCHOOL, UNDERGRAD
  /// @param tier3Data - Clarification questions and final refinements
  /// @returns Final comprehensive recommendations
  /// @throws Exception with error code if prerequisites not met
  static Future<Map<String, dynamic>> submitTier3({
    required String gradeLevel,
    required Map<String, dynamic> tier3Data,
  }) async {
    final body = {
      "grade_level": gradeLevel,
      "tier_3_data": tier3Data,
    };

    try {
      final resp = await _authorizedPost("/assessments/tier/3", body);
      final parsed = _parseResponse(resp);

      if (resp.statusCode == 200 && parsed['success'] == true) {
        return parsed['data'] as Map<String, dynamic>;
      } else {
        final error = parsed['error'] as Map<String, dynamic>;
        final errorCode = error['code'] ?? 'UNKNOWN_ERROR';
        final errorMsg = error['message'] ?? 'Failed to submit Tier 3 assessment';
        throw Exception('[$errorCode] $errorMsg');
      }
    } on http.ClientException catch (e) {
      throw Exception('Network error: ${e.message}');
    } catch (e) {
      rethrow;
    }
  }

  // ========================
  // Retrieve Recommendations
  // ========================

  /// Get the latest recommendations from any completed tier assessment
  /// 
  /// Returns the most recent successful tier assessment result.
  /// Can be called after any tier submission (1, 2, or 3).
  /// 
  /// @returns Recommendations with career paths and insights
  /// @throws Exception if no assessments have been completed
  static Future<Map<String, dynamic>> getLatestRecommendations() async {
    try {
      final resp = await _authorizedGet("/assessments/recommendations");
      final parsed = _parseResponse(resp);

      if (resp.statusCode == 200 && parsed['success'] == true) {
        return parsed['data'] as Map<String, dynamic>;
      } else if (resp.statusCode == 404) {
        throw Exception('[NO_RECOMMENDATIONS_FOUND] You must complete at least Tier 1 to see recommendations');
      } else {
        final error = parsed['error'] as Map<String, dynamic>;
        final errorCode = error['code'] ?? 'UNKNOWN_ERROR';
        final errorMsg = error['message'] ?? 'Failed to retrieve recommendations';
        throw Exception('[$errorCode] $errorMsg');
      }
    } on http.ClientException catch (e) {
      throw Exception('Network error: ${e.message}');
    } catch (e) {
      rethrow;
    }
  }

  // ========================
  // Helper: Extract Error Code
  // ========================

  /// Extract error code from exception message
  /// 
  /// Exceptions are thrown as: Exception('[ERROR_CODE] error message')
  /// This extracts just the ERROR_CODE part.
  /// 
  /// @param exceptionMessage - Exception message containing error code
  /// @returns Error code, or 'UNKNOWN_ERROR' if not found
  static String getErrorCode(String exceptionMessage) {
    final match = RegExp(r'\[([A-Z_]+)\]').firstMatch(exceptionMessage);
    return match?.group(1) ?? 'UNKNOWN_ERROR';
  }

  /// Extract error message from exception
  /// Removes the [ERROR_CODE] prefix
  static String getErrorMessage(String exceptionMessage) {
    return exceptionMessage.replaceFirst(RegExp(r'\[[A-Z_]+\]\s*'), '');
  }
}
