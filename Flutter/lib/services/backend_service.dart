import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';

class BackendService {
  static const String baseUrl = "http://10.0.2.2:5000/api";

  static Future<String?> _getToken() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    return await user.getIdToken();
  }

  static Future<http.Response> _authorizedGet(String path) async {
    final token = await _getToken();
    final url = Uri.parse("$baseUrl$path");
    return await http.get(
      url,
      headers: {
        if (token != null) "Authorization": "Bearer $token",
        "Content-Type": "application/json",
      },
    );
  }

  static Future<http.Response> _authorizedPost(String path, Map<String, dynamic> body) async {
    final token = await _getToken();
    final url = Uri.parse("$baseUrl$path");
    return await http.post(
      url,
      headers: {
        if (token != null) "Authorization": "Bearer $token",
        "Content-Type": "application/json",
      },
      body: jsonEncode(body),
    );
  }

  static Future<http.Response> _authorizedPut(String path, Map<String, dynamic> body) async {
    final token = await _getToken();
    final url = Uri.parse("$baseUrl$path");
    return await http.put(
      url,
      headers: {
        if (token != null) "Authorization": "Bearer $token",
        "Content-Type": "application/json",
      },
      body: jsonEncode(body),
    );
  }

  // ========================
  // User (legacy endpoints)
  // ========================

  static Future<void> createUserOnBackend() async {
    final token = await _getToken();
    if (token == null) return;
    await http.post(
      Uri.parse("$baseUrl/create-user"),
      headers: {
        "Authorization": "Bearer $token",
        "Content-Type": "application/json",
      },
    );
  }

  static Future<Map<String, dynamic>> getUserProfile() async {
    final resp = await _authorizedGet("/user");
    if (resp.statusCode == 200) {
      return jsonDecode(resp.body) as Map<String, dynamic>;
    } else if (resp.statusCode == 401) {
      throw Exception("unauthorized");
    } else {
      throw Exception("Failed to get user profile: ${resp.statusCode}");
    }
  }

  static Future<void> updateUserProfile(Map<String, dynamic> changes) async {
    final resp = await _authorizedPut("/user", changes);
    if (resp.statusCode >= 400) {
      throw Exception("Failed to update profile: ${resp.statusCode} ${resp.body}");
    }
  }

  // ========================
  // Profile (new endpoints)
  // ========================

  /// POST /api/profile — Create profile
  static Future<Map<String, dynamic>> createProfile(Map<String, dynamic> data) async {
    final resp = await _authorizedPost("/profile", data);
    if (resp.statusCode == 200 || resp.statusCode == 201) {
      final body = jsonDecode(resp.body);
      return body['data'] as Map<String, dynamic>;
    } else if (resp.statusCode == 401) {
      throw Exception("unauthorized");
    } else {
      throw Exception("Failed to create profile: ${resp.statusCode}");
    }
  }

  /// GET /api/profile/:id — Fetch profile by ID
  static Future<Map<String, dynamic>> getProfile(String id) async {
    final resp = await _authorizedGet("/profile/$id");
    if (resp.statusCode == 200) {
      final body = jsonDecode(resp.body);
      return body['data'] as Map<String, dynamic>;
    } else if (resp.statusCode == 404) {
      throw Exception("profile_not_found");
    } else if (resp.statusCode == 401) {
      throw Exception("unauthorized");
    } else {
      throw Exception("Failed to get profile: ${resp.statusCode}");
    }
  }

  /// PUT /api/profile/:id — Update profile by ID
  static Future<void> updateProfile(String id, Map<String, dynamic> changes) async {
    final resp = await _authorizedPut("/profile/$id", changes);
    if (resp.statusCode >= 400) {
      throw Exception("Failed to update profile: ${resp.statusCode} ${resp.body}");
    }
  }

  // ========================
  // Preferences
  // ========================

  static Future<void> savePreferences(List<String> skills, List<String> interests) async {
    final resp = await _authorizedPost("/preferences", {
      "skills": skills,
      "interests": interests,
    });

    if (resp.statusCode >= 400) {
      throw Exception("Failed to save preferences: ${resp.statusCode} ${resp.body}");
    }
  }

  static Future<Map<String, dynamic>> getPreferences() async {
    final resp = await _authorizedGet("/preferences");
    if (resp.statusCode == 200) {
      final data = jsonDecode(resp.body);
      return {
        "skills": (data["skills"] ?? []).cast<String>(),
        "interests": (data["interests"] ?? []).cast<String>(),
      };
    } else if (resp.statusCode == 401) {
      throw Exception("unauthorized");
    } else {
      throw Exception("Failed to fetch preferences: ${resp.statusCode}");
    }
  }

  // ========================
  // Recommendations (legacy GET)
  // ========================

  static Future<Map<String, dynamic>> getRecommendations() async {
    final resp = await _authorizedGet("/recommendations");
    if (resp.statusCode == 200) {
      final data = jsonDecode(resp.body);
      if (data is List) {
        return {"source": "unknown", "results": data};
      } else if (data is Map && data.containsKey("results")) {
        return {
          "source": data["source"] ?? "unknown",
          "results": (data["results"] as List).cast<Map<String, dynamic>>()
        };
      } else {
        return {"source": "unknown", "results": []};
      }
    } else if (resp.statusCode == 401) {
      throw Exception("unauthorized");
    } else if (resp.statusCode == 429) {
      throw Exception("rate_limited");
    } else {
      throw Exception("Failed to get recommendations: ${resp.statusCode}");
    }
  }

  // ========================
  // Recommendations (new POST)
  // ========================

  /// POST /api/recommend — Generate recommendations from provided input
  static Future<Map<String, dynamic>> postRecommendation({
    required List<String> skills,
    required List<String> interests,
    String education = '',
    List<String> preferences = const [],
  }) async {
    final resp = await _authorizedPost("/recommend", {
      "skills": skills,
      "interests": interests,
      "education": education,
      "preferences": preferences,
    });

    if (resp.statusCode == 200) {
      final data = jsonDecode(resp.body);
      return {
        "source": data["source"] ?? "unknown",
        "recommendations": (data["recommendations"] as List?)
                ?.cast<Map<String, dynamic>>() ??
            []
      };
    } else if (resp.statusCode == 401) {
      throw Exception("unauthorized");
    } else if (resp.statusCode == 429) {
      throw Exception("rate_limited");
    } else {
      throw Exception("Failed to post recommendation: ${resp.statusCode}");
    }
  }

  // ========================
  // Insights
  // ========================

  /// GET /api/insights — Get explanation behind recommendations
  static Future<List<Map<String, dynamic>>> getInsights() async {
    final resp = await _authorizedGet("/insights");
    if (resp.statusCode == 200) {
      final data = jsonDecode(resp.body);
      final insights = data["insights"] as List?;
      return insights?.cast<Map<String, dynamic>>() ?? [];
    } else if (resp.statusCode == 401) {
      throw Exception("unauthorized");
    } else {
      throw Exception("Failed to get insights: ${resp.statusCode}");
    }
  }
}
