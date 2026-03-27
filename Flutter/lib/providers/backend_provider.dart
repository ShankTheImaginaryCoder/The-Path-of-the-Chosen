import 'package:flutter/material.dart';
import 'package:career_app/services/backend_service.dart';

// ========================
// Backend State Classes
// ========================

class UserProfile {
  final String uid;
  final String email;
  final String? name;
  final String? education;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  UserProfile({
    required this.uid,
    required this.email,
    this.name,
    this.education,
    this.createdAt,
    this.updatedAt,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      uid: json['uid'] ?? '',
      email: json['email'] ?? '',
      name: json['name'],
      education: json['education'],
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'].toString())
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'].toString())
          : null,
    );
  }
}

class UserPreferences {
  final List<String> skills;
  final List<String> interests;

  UserPreferences({
    required this.skills,
    required this.interests,
  });

  factory UserPreferences.empty() {
    return UserPreferences(skills: [], interests: []);
  }

  factory UserPreferences.fromJson(Map<String, dynamic> json) {
    return UserPreferences(
      skills: List<String>.from(json['skills'] ?? []),
      interests: List<String>.from(json['interests'] ?? []),
    );
  }
}

class CareerRecommendation {
  final String id;
  final String title;
  final String field;
  final double score;

  CareerRecommendation({
    required this.id,
    required this.title,
    required this.field,
    required this.score,
  });

  factory CareerRecommendation.fromJson(Map<String, dynamic> json) {
    return CareerRecommendation(
      id: json['id'] ?? '',
      title: json['title'] ?? 'Unknown',
      field: json['field'] ?? '',
      score: (json['score'] ?? 0).toDouble(),
    );
  }
}

class RecommendationResult {
  final String source; // 'cache' or 'computed'
  final List<CareerRecommendation> results;

  RecommendationResult({
    required this.source,
    required this.results,
  });

  factory RecommendationResult.empty() {
    return RecommendationResult(source: 'unknown', results: []);
  }

  factory RecommendationResult.fromJson(Map<String, dynamic> json) {
    return RecommendationResult(
      source: json['source'] ?? 'unknown',
      results: (json['results'] as List?)
              ?.map(
                (r) => CareerRecommendation.fromJson(r as Map<String, dynamic>),
              )
              .toList() ??
          [],
    );
  }
}

class CareerInsight {
  final String career;
  final String reason;
  final List<String> matchedSkills;
  final List<String> matchedInterests;

  CareerInsight({
    required this.career,
    required this.reason,
    required this.matchedSkills,
    required this.matchedInterests,
  });

  factory CareerInsight.fromJson(Map<String, dynamic> json) {
    return CareerInsight(
      career: json['career'] ?? '',
      reason: json['reason'] ?? '',
      matchedSkills: List<String>.from(json['matchedSkills'] ?? []),
      matchedInterests: List<String>.from(json['matchedInterests'] ?? []),
    );
  }
}

// ========================
// Tiered ML Response Models
// ========================

class CommonInsights {
  final String personalitySummary;
  final List<String> redFlags;
  final String disclaimer;

  CommonInsights({
    required this.personalitySummary,
    required this.redFlags,
    required this.disclaimer,
  });

  factory CommonInsights.fromJson(Map<String, dynamic> json) {
    return CommonInsights(
      personalitySummary: json['personality_summary'] ?? '',
      redFlags: List<String>.from(json['red_flags'] ?? []),
      disclaimer: json['disclaimer'] ?? '',
    );
  }
}

class CareerPath {
  final String career;
  final double matchScore;
  final String reasoning;

  CareerPath({
    required this.career,
    required this.matchScore,
    required this.reasoning,
  });

  factory CareerPath.fromJson(Map<String, dynamic> json) {
    return CareerPath(
      career: json['career'] ?? '',
      matchScore: (json['match_score'] ?? 0).toDouble(),
      reasoning: json['reasoning'] ?? '',
    );
  }
}

class GradeLevelRecommendations {
  final List<CareerPath> careerPaths;
  final List<String> nextSteps;
  final List<String> resources;

  GradeLevelRecommendations({
    required this.careerPaths,
    required this.nextSteps,
    required this.resources,
  });

  factory GradeLevelRecommendations.fromJson(Map<String, dynamic> json) {
    return GradeLevelRecommendations(
      careerPaths: (json['career_paths'] as List?)
              ?.map((c) => CareerPath.fromJson(c as Map<String, dynamic>))
              .toList() ??
          [],
      nextSteps: List<String>.from(json['next_steps'] ?? []),
      resources: List<String>.from(json['resources'] ?? []),
    );
  }
}

class TieredRecommendationResult {
  final String source;
  final String userId;
  final String gradeLevel;
  final CommonInsights? commonInsights;
  final GradeLevelRecommendations? recommendations;

  TieredRecommendationResult({
    required this.source,
    required this.userId,
    required this.gradeLevel,
    this.commonInsights,
    this.recommendations,
  });

  factory TieredRecommendationResult.fromJson(
      Map<String, dynamic> json, String gradeLevel) {
    final source = json['source'] ?? 'unknown';
    final data = json['data'] as Map<String, dynamic>? ?? {};

    // Pick the correct recommendation block based on grade level
    final gradeKeyMap = {
      'MIDDLE_SCHOOL': 'middle_school_recommendations',
      'HIGH_SCHOOL': 'high_school_recommendations',
      'UNDERGRAD': 'undergrad_recommendations',
    };
    final recKey = gradeKeyMap[gradeLevel];
    final recData = recKey != null ? data[recKey] : null;

    return TieredRecommendationResult(
      source: source,
      userId: data['user_id'] ?? '',
      gradeLevel: data['grade_level'] ?? gradeLevel,
      commonInsights: data['common_insights'] != null
          ? CommonInsights.fromJson(
              data['common_insights'] as Map<String, dynamic>)
          : null,
      recommendations: recData != null
          ? GradeLevelRecommendations.fromJson(
              recData as Map<String, dynamic>)
          : null,
    );
  }
}

// ========================
// Backend Provider State Classes
// ========================

class BackendState {
  final bool isLoading;
  final String? error;
  final bool isSuccess;

  BackendState({
    this.isLoading = false,
    this.error,
    this.isSuccess = false,
  });

  BackendState copyWith({
    bool? isLoading,
    String? error,
    bool? isSuccess,
  }) {
    return BackendState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      isSuccess: isSuccess ?? this.isSuccess,
    );
  }
}

// ========================
// Backend API Provider
// ========================

class BackendProvider extends ChangeNotifier {
  // State
  BackendState _userState = BackendState();
  BackendState _preferencesState = BackendState();
  BackendState _recommendationsState = BackendState();
  BackendState _insightsState = BackendState();

  UserProfile? _userProfile;
  UserPreferences? _preferences;
  RecommendationResult? _recommendations;
  List<CareerInsight>? _insights;

  // Getters
  BackendState get userState => _userState;
  BackendState get preferencesState => _preferencesState;
  BackendState get recommendationsState => _recommendationsState;
  BackendState get insightsState => _insightsState;

  UserProfile? get userProfile => _userProfile;
  UserPreferences? get preferences => _preferences;
  RecommendationResult? get recommendations => _recommendations;
  List<CareerInsight>? get insights => _insights;

  bool get isUserLoading => _userState.isLoading;
  bool get userHasError => _userState.error != null;
  String? get userError => _userState.error;

  bool get isPreferencesLoading => _preferencesState.isLoading;
  bool get preferencesHasError => _preferencesState.error != null;
  String? get preferencesError => _preferencesState.error;

  bool get isRecommendationsLoading => _recommendationsState.isLoading;
  bool get recommendationsHasError => _recommendationsState.error != null;
  String? get recommendationsError => _recommendationsState.error;

  bool get isInsightsLoading => _insightsState.isLoading;
  bool get insightsHasError => _insightsState.error != null;
  String? get insightsError => _insightsState.error;

  // ========================
  // User Profile Methods
  // ========================

  Future<void> createUserProfile() async {
    _setUserState(BackendState(isLoading: true));
    try {
      await BackendService.createUserOnBackend();
      _setUserState(BackendState(isSuccess: true));
    } catch (e) {
      _setUserState(BackendState(error: e.toString()));
    }
  }

  Future<void> fetchUserProfile() async {
    _setUserState(BackendState(isLoading: true));
    try {
      final profile = await BackendService.getUserProfile();
      _userProfile = UserProfile.fromJson(profile);
      _setUserState(BackendState(isSuccess: true));
    } catch (e) {
      _setUserState(BackendState(error: e.toString()));
    }
  }

  Future<void> updateUserProfile({
    String? name,
    String? education,
  }) async {
    _setUserState(BackendState(isLoading: true));
    try {
      final updates = <String, dynamic>{};
      if (name != null) updates['name'] = name;
      if (education != null) updates['education'] = education;

      await BackendService.updateUserProfile(updates);

      // Update local cache
      if (_userProfile != null) {
        _userProfile = UserProfile(
          uid: _userProfile!.uid,
          email: _userProfile!.email,
          name: name ?? _userProfile!.name,
          education: education ?? _userProfile!.education,
          createdAt: _userProfile!.createdAt,
          updatedAt: DateTime.now(),
        );
      }

      _setUserState(BackendState(isSuccess: true));
    } catch (e) {
      _setUserState(BackendState(error: e.toString()));
    }
  }

  void _setUserState(BackendState state) {
    _userState = state;
    notifyListeners();
  }

  // ========================
  // Preferences Methods
  // ========================

  Future<void> fetchPreferences() async {
    _setPreferencesState(BackendState(isLoading: true));
    try {
      final prefs = await BackendService.getPreferences();
      _preferences = UserPreferences.fromJson(prefs);
      _setPreferencesState(BackendState(isSuccess: true));
    } catch (e) {
      _setPreferencesState(BackendState(error: e.toString()));
    }
  }

  Future<void> savePreferences({
    required List<String> skills,
    required List<String> interests,
  }) async {
    _setPreferencesState(BackendState(isLoading: true));
    try {
      await BackendService.savePreferences(skills, interests);
      _preferences = UserPreferences(skills: skills, interests: interests);
      _setPreferencesState(BackendState(isSuccess: true));
    } catch (e) {
      _setPreferencesState(BackendState(error: e.toString()));
    }
  }

  void _setPreferencesState(BackendState state) {
    _preferencesState = state;
    notifyListeners();
  }

  // ========================
  // Recommendations Methods
  // ========================

  Future<void> fetchRecommendations() async {
    _setRecommendationsState(BackendState(isLoading: true));
    try {
      final result = await BackendService.getRecommendations();
      _recommendations = RecommendationResult.fromJson(result);
      _setRecommendationsState(BackendState(isSuccess: true));
    } catch (e) {
      _setRecommendationsState(BackendState(error: e.toString()));
    }
  }

  /// POST /api/recommend — Generate recommendations from explicit input
  Future<void> postRecommendation({
    required List<String> skills,
    required List<String> interests,
    String education = '',
    List<String> preferences = const [],
  }) async {
    _setRecommendationsState(BackendState(isLoading: true));
    try {
      final result = await BackendService.postRecommendation(
        skills: skills,
        interests: interests,
        education: education,
        preferences: preferences,
      );
      final recs = (result['recommendations'] as List?)
              ?.map((r) =>
                  CareerRecommendation.fromJson(r as Map<String, dynamic>))
              .toList() ??
          [];
      _recommendations = RecommendationResult(
        source: result['source'] ?? 'unknown',
        results: recs,
      );
      _setRecommendationsState(BackendState(isSuccess: true));
    } catch (e) {
      _setRecommendationsState(BackendState(error: e.toString()));
    }
  }

  /// POST /api/recommend — Tiered ML recommendation
  TieredRecommendationResult? _tieredRecommendations;
  TieredRecommendationResult? get tieredRecommendations => _tieredRecommendations;

  Future<void> postTieredRecommendation({
    required String gradeLevel,
    required int currentTierCompleted,
    required Map<String, dynamic> tierData,
  }) async {
    _setRecommendationsState(BackendState(isLoading: true));
    try {
      final result = await BackendService.postTieredRecommendation(
        gradeLevel: gradeLevel,
        currentTierCompleted: currentTierCompleted,
        tierData: tierData,
      );
      _tieredRecommendations =
          TieredRecommendationResult.fromJson(result, gradeLevel);
      _setRecommendationsState(BackendState(isSuccess: true));
    } catch (e) {
      final msg = e.toString();
      String userError;
      if (msg.contains('validation_error:')) {
        userError = msg.split('validation_error:').last;
      } else if (msg.contains('ml_service_error:')) {
        userError = 'Service temporarily unavailable. Please try again later.';
      } else if (msg.contains('ml_timeout:')) {
        userError = 'Request timed out. Please try again.';
      } else {
        userError = 'Something went wrong. Please try again.';
      }
      _setRecommendationsState(BackendState(error: userError));
    }
  }

  void _setRecommendationsState(BackendState state) {
    _recommendationsState = state;
    notifyListeners();
  }

  // ========================
  // Insights Methods
  // ========================

  Future<void> fetchInsights() async {
    _setInsightsState(BackendState(isLoading: true));
    try {
      final result = await BackendService.getInsights();
      _insights =
          result.map((r) => CareerInsight.fromJson(r)).toList();
      _setInsightsState(BackendState(isSuccess: true));
    } catch (e) {
      _setInsightsState(BackendState(error: e.toString()));
    }
  }

  void _setInsightsState(BackendState state) {
    _insightsState = state;
    notifyListeners();
  }

  // ========================
  // Utility Methods
  // ========================

  /// Clear all cached data
  void clearAll() {
    _userProfile = null;
    _preferences = null;
    _recommendations = null;
    _insights = null;
    _userState = BackendState();
    _preferencesState = BackendState();
    _recommendationsState = BackendState();
    _insightsState = BackendState();
    notifyListeners();
  }

  /// Clear user data specifically
  void clearUserData() {
    _userProfile = null;
    _userState = BackendState();
    notifyListeners();
  }

  /// Clear preferences data
  void clearPreferences() {
    _preferences = null;
    _preferencesState = BackendState();
    notifyListeners();
  }

  /// Clear recommendations data
  void clearRecommendations() {
    _recommendations = null;
    _recommendationsState = BackendState();
    notifyListeners();
  }

  /// Clear insights data
  void clearInsights() {
    _insights = null;
    _insightsState = BackendState();
    notifyListeners();
  }
}

