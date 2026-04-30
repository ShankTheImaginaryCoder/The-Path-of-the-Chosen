import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class AssessmentResultsScreen extends StatefulWidget {
  final Map<String, dynamic> result;
  final int tier;
  final String selectedLevel;

  const AssessmentResultsScreen({
    super.key,
    required this.result,
    required this.tier,
    required this.selectedLevel,
  });

  @override
  State<AssessmentResultsScreen> createState() =>
      _AssessmentResultsScreenState();
}

class _AssessmentResultsScreenState extends State<AssessmentResultsScreen>
    with TickerProviderStateMixin {
  static const String _latestAssessmentResultKey =
      'latest_assessment_result_json';
  static const String _latestAssessmentLevelKey =
      'latest_assessment_selected_level';
  static const String _latestAssessmentTierKey =
      'latest_assessment_tier';
  static const String _latestAssessmentDateKey =
      'latest_assessment_date';
  static const String _savedResultsKey = 'saved_assessment_results';

  late AnimationController _heroCtrl;
  late AnimationController _staggerCtrl;
  late AnimationController _arcCtrl;

  late Animation<double> _heroScale;
  late Animation<double> _heroOpacity;
  late Animation<double> _arcProgress;

  static const int _sectionCount = 8;
  final List<Animation<Offset>> _slideAnims = [];
  final List<Animation<double>> _fadeAnims = [];

  static const Color kViolet      = Color(0xFF8B5CF6);
  static const Color kVioletDeep  = Color(0xFF6D28D9);
  static const Color kVioletLight = Color(0xFFEDE9FE);
  static const Color kBg          = Color(0xFFF3F0FF);
  static const Color kText        = Color(0xFF1E1040);
  static const Color kMuted       = Color(0xFF7C6FA0);
  static const Color kEmerald     = Color(0xFF059669);
  static const Color kAmber       = Color(0xFFD97706);
  static const Color kSky         = Color(0xFF0EA5E9);
  static const Color kRed         = Color(0xFFDC2626);
  static const Color kTeal        = Color(0xFF0D9488);

  // ═══════════════════════════════════════════════════════════════════════════
  //  DATA ACCESSORS — handle both old and new schema key formats
  // ═══════════════════════════════════════════════════════════════════════════

  /// Unwrap common API envelope keys
  Map<String, dynamic> get _unwrapped {
    final r = widget.result;
    for (final key in ['data', 'recommendations', 'result', 'response']) {
      if (r[key] is Map<String, dynamic>) {
        return r[key] as Map<String, dynamic>;
      }
    }
    return r;
  }

  /// All possible keys for each level (new ___or_null and old format)
  static const _middleKeys = [
    'middle_school_recommendations___or_null',
    'middle_school_recommendations',
  ];
  static const _highKeys = [
    'high_school_recommendations___or_null',
    'high_school_recommendations',
  ];
  static const _undergradKeys = [
    'undergrad_recommendations___or_null',
    'undergrad_recommendations',
  ];

  Map<String, dynamic>? _findBlock(List<String> keys) {
    final r = _unwrapped;
    for (final k in keys) {
      if (r[k] is Map<String, dynamic>) return r[k] as Map<String, dynamic>;
    }
    return null;
  }

  String get _levelTypeFromSelection {
    final lvl = widget.selectedLevel.toLowerCase();
    if (lvl.contains('10') || lvl.contains('middle') ||
        lvl.contains('8')  || lvl.contains('9')) return 'middle';
    if (lvl.contains('12') || lvl.contains('high')) return 'high';
    return 'undergrad';
  }

  String get _levelType {
    // Check which recommendation block actually has data
    if (_findBlock(_middleKeys) != null) return 'middle';
    if (_findBlock(_highKeys) != null) return 'high';
    if (_findBlock(_undergradKeys) != null) return 'undergrad';

    // Check grade_level from API
    final gradeLevel = (_unwrapped['grade_level'] ?? '').toString().toUpperCase();
    if (gradeLevel.contains('MIDDLE')) return 'middle';
    if (gradeLevel.contains('HIGH')) return 'high';
    if (gradeLevel.contains('UNDER') || gradeLevel.contains('POST')) return 'undergrad';

    return _levelTypeFromSelection;
  }

  Map<String, dynamic> get _data {
    final blocks = {
      'middle': _middleKeys,
      'high': _highKeys,
      'undergrad': _undergradKeys,
    };
    // Try detected level first
    final primary = _findBlock(blocks[_levelType]!);
    if (primary != null) return primary;
    // Fallback: any non-null block
    for (final keys in blocks.values) {
      final b = _findBlock(keys);
      if (b != null) return b;
    }
    return _unwrapped;
  }

  Map<String, dynamic> get _commonInsights {
    return (widget.result['common_insights'] as Map<String, dynamic>?)
        ?? (_unwrapped['common_insights'] as Map<String, dynamic>?)
        ?? {};
  }

  /// Detect Tier 2 response format: has 'recommendations' as a List and 'analysis_summary'
  bool get _isTier2Format {
    final r = _unwrapped;
    return r['recommendations'] is List<dynamic> && r['analysis_summary'] is String;
  }

  /// Tier 2 data: the unwrapped response itself
  String get _tier2Summary => (_unwrapped['analysis_summary'] as String?) ?? '';
  List<dynamic> get _tier2Recommendations => (_unwrapped['recommendations'] as List<dynamic>?) ?? [];

  double get _heroScore {
    final d = _data;
    double maxScore = 0.0;

    void updateMax(List<dynamic> list) {
      if (list.isEmpty) return;
      final keysToCheck = [
        'match_score', 'opportunity_score', 'confidence_score',
        'favorability_percentage', 'match_percentage'
      ];
      for (final item in list) {
        if (item is Map) {
          for (final key in keysToCheck) {
            final rawVal = item[key];
            double val = 0.0;
            if (rawVal is num) {
              val = rawVal.toDouble();
            } else if (rawVal is String) {
              val = double.tryParse(rawVal) ?? 0.0;
            }
            if (val > maxScore) maxScore = val;
          }
        }
      }
    }

    if (_isTier2Format) {
      updateMax(_tier2Recommendations);
    }

    updateMax((d['stream_suggestions'] as List?) ?? []);
    updateMax((d['exam_suggestions'] as List?) ?? []);
    updateMax((d['recommended_careers'] as List?) ?? []);
    updateMax((d['career_cards'] as List?) ?? []);

    return maxScore > 0 ? maxScore : 78.0;
  }

  String get _levelLabel {
    switch (_levelType) {
      case 'middle': return 'Middle School';
      case 'high':   return 'High School';
      default:       return 'Undergraduate';
    }
  }

  String get _levelEmoji {
    switch (_levelType) {
      case 'middle': return '🌱';
      case 'high':   return '🚀';
      default:       return '💼';
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  LIFECYCLE
  // ═══════════════════════════════════════════════════════════════════════════

  @override
  void initState() {
    super.initState();
    _cacheLatestResultForHome();

    debugPrint('[ResultScreen] _levelType = $_levelType');
    debugPrint('[ResultScreen] _data keys = ${_data.keys.toList()}');

    _heroCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700));
    _heroScale = Tween<double>(begin: 0.82, end: 1.0).animate(
        CurvedAnimation(parent: _heroCtrl, curve: Curves.easeOutBack));
    _heroOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _heroCtrl, curve: Curves.easeOut));

    _arcCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1400));
    _arcProgress = Tween<double>(begin: 0, end: 1).animate(
        CurvedAnimation(parent: _arcCtrl, curve: Curves.easeInOutCubic));

    _staggerCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900));

    for (int i = 0; i < _sectionCount; i++) {
      final start = (i * 0.12).clamp(0.0, 1.0);
      final end   = (start + 0.40).clamp(0.0, 1.0);
      final interval = Interval(start, end, curve: Curves.easeOutCubic);
      _slideAnims.add(
        Tween<Offset>(begin: const Offset(0, 0.18), end: Offset.zero)
            .animate(CurvedAnimation(parent: _staggerCtrl, curve: interval)),
      );
      _fadeAnims.add(
        Tween<double>(begin: 0, end: 1)
            .animate(CurvedAnimation(parent: _staggerCtrl, curve: interval)),
      );
    }

    _heroCtrl.forward().then((_) {
      _arcCtrl.forward();
      _staggerCtrl.forward();
    });
  }

  Future<void> _cacheLatestResultForHome() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_latestAssessmentResultKey, jsonEncode(widget.result));
      await prefs.setString(_latestAssessmentLevelKey, widget.selectedLevel);
      await prefs.setInt(_latestAssessmentTierKey, widget.tier);
      await prefs.setString(_latestAssessmentDateKey, DateTime.now().toIso8601String());
    } catch (e) {
      debugPrint('Unable to cache latest assessment result: $e');
    }
  }

  Future<void> _saveAssessmentResult() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedEntry = {
        'timestamp': DateTime.now().toIso8601String(),
        'tier': widget.tier,
        'level': widget.selectedLevel,
        'result': widget.result,
        'display_name': _getDisplayName(),
      };
      final jsonString = prefs.getString(_savedResultsKey);
      List<dynamic> savedList = jsonString != null
          ? jsonDecode(jsonString) as List<dynamic>
          : [];
      savedList.insert(0, savedEntry);
      if (savedList.length > 20) savedList = savedList.sublist(0, 20);
      await prefs.setString(_savedResultsKey, jsonEncode(savedList));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Assessment saved successfully!'),
          duration: Duration(seconds: 2),
          backgroundColor: Color(0xFF10B981),
        ));
      }
    } catch (e) {
      debugPrint('Error saving assessment: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Failed to save assessment'),
          backgroundColor: Color(0xFFEF4444),
        ));
      }
    }
  }

  String _getDisplayName() {
    if (_findBlock(_middleKeys) != null) return 'Middle School Assessment';
    if (_findBlock(_highKeys) != null) return 'High School Assessment';
    if (_findBlock(_undergradKeys) != null) return 'Undergrad Assessment';
    return 'Assessment - Tier ${widget.tier}';
  }

  @override
  void dispose() {
    _heroCtrl.dispose();
    _arcCtrl.dispose();
    _staggerCtrl.dispose();
    super.dispose();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  BUILD
  // ═══════════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          _buildSliverAppBar(),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Builder(
                builder: (context) {
                  // ── Tier 2 has a completely different response shape ──
                  if (_isTier2Format) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 24),
                        if (_commonInsights.isNotEmpty) ...[
                          _staggered(0, _CommonInsightsSection(insights: _commonInsights)),
                          const SizedBox(height: 28),
                        ],
                        ..._buildTier2(),
                        const SizedBox(height: 52),
                      ],
                    );
                  }

                  // ── Tier 1 / Tier 3 level-specific blocks ──
                  List<Widget> levelSections = [];
                  if (_levelType == 'middle')    levelSections = _buildMiddle();
                  if (_levelType == 'high')      levelSections = _buildHigh();
                  if (_levelType == 'undergrad') levelSections = _buildUndergrad();

                  final bool hasContent = _commonInsights.isNotEmpty || levelSections.isNotEmpty;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 24),
                      if (_commonInsights.isNotEmpty) ...[
                        _staggered(0, _CommonInsightsSection(insights: _commonInsights)),
                        const SizedBox(height: 28),
                      ],
                      ...levelSections,
                      if (!hasContent) ...[
                        _staggered(0, _RawJsonDebugCard(json: widget.result)),
                      ],
                      const SizedBox(height: 52),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Sliver AppBar ──────────────────────────────────────────────────────────
  Widget _buildSliverAppBar() {
    return SliverAppBar(
      expandedHeight: 296,
      pinned: true,
      backgroundColor: kVioletDeep,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
        onPressed: () => Navigator.pop(context),
      ),
      title: Text(
        'Tier ${widget.tier} · $_levelLabel',
        style: const TextStyle(
          color: Colors.white, fontSize: 15,
          fontWeight: FontWeight.w600, letterSpacing: 0.3,
        ),
      ),
      centerTitle: true,
      actions: [
        IconButton(
          icon: const Icon(Icons.bookmark_outline_rounded, color: Colors.white, size: 24),
          tooltip: 'Save this assessment',
          onPressed: _saveAssessmentResult,
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(background: _buildHeroBanner()),
    );
  }

  Widget _buildHeroBanner() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF3B0764), Color(0xFF6D28D9), Color(0xFF8B5CF6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(top: -50, right: -50, child: _Orb(size: 200, opacity: 0.06)),
          Positioned(bottom: 10, left: -40, child: _Orb(size: 140, opacity: 0.05)),
          Positioned(top: 80, right: 40, child: _Orb(size: 60, opacity: 0.08)),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.only(top: 56, left: 24, right: 24),
              child: ScaleTransition(
                scale: _heroScale,
                child: FadeTransition(
                  opacity: _heroOpacity,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      AnimatedBuilder(
                        animation: _arcProgress,
                        builder: (_, __) => CustomPaint(
                          size: const Size(128, 128),
                          painter: _ArcDialPainter(
                              progress: _arcProgress.value, score: _heroScore),
                        ),
                      ),
                      const SizedBox(width: 24),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(_levelEmoji, style: const TextStyle(fontSize: 34)),
                            const SizedBox(height: 6),
                            const Text('Career Report',
                                style: TextStyle(
                                    color: Colors.white, fontSize: 20,
                                    fontWeight: FontWeight.w800, letterSpacing: -0.4)),
                            const SizedBox(height: 3),
                            Text(widget.selectedLevel,
                                style: TextStyle(
                                    color: Colors.white.withOpacity(0.65),
                                    fontSize: 13, fontWeight: FontWeight.w500)),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.14),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: Colors.white.withOpacity(0.22)),
                              ),
                              child: Text(
                                'AI Assessed · Tier ${widget.tier}',
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 11,
                                    fontWeight: FontWeight.w700, letterSpacing: 0.6),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  MIDDLE SCHOOL
  // ═══════════════════════════════════════════════════════════════════════════
  List<Widget> _buildMiddle() {
    final d = _data;
    final streams     = (d['stream_suggestions'] as List<dynamic>?) ?? [];
    final careers     = (d['career_cards']        as List<dynamic>?) ?? [];
    final actionItems = (d['action_items']        as List<dynamic>?) ?? [];
    final rationale   = d['rationale'] as String?;

    return [
      if (streams.isNotEmpty) ...[
        _staggered(1, const _SectionHeader(title: 'Best Stream Fit', icon: Icons.auto_graph_rounded, color: kViolet)),
        const SizedBox(height: 14),
        _staggered(1, Column(
          children: streams.map((s) => _StreamBar(
            name: s['stream'] as String? ?? '',
            pct:  (s['favorability_percentage'] as num?)?.toDouble() ?? 0,
            reason: s['reason'] as String?,
          )).toList(),
        )),
        const SizedBox(height: 28),
      ],
      if (careers.isNotEmpty) ...[
        _staggered(2, const _SectionHeader(title: 'Career Matches', icon: Icons.explore_rounded, color: kEmerald)),
        const SizedBox(height: 14),
        ...careers.map((c) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: _staggered(2, _CareerCard(card: c as Map<String, dynamic>)),
        )),
        const SizedBox(height: 14),
      ],
      if (actionItems.isNotEmpty) ...[
        _staggered(3, const _SectionHeader(title: 'Action Items', icon: Icons.checklist_rounded, color: kTeal)),
        const SizedBox(height: 14),
        _staggered(3, _ActionItemsList(items: actionItems.map((e) => e.toString()).toList())),
        const SizedBox(height: 28),
      ],
      if (rationale != null && rationale.isNotEmpty) ...[
        _staggered(4, const _SectionHeader(title: 'Expert Analysis', icon: Icons.psychology_rounded, color: kAmber)),
        const SizedBox(height: 14),
        _staggered(4, _RationaleCard(text: rationale)),
      ],
    ];
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  HIGH SCHOOL
  // ═══════════════════════════════════════════════════════════════════════════
  List<Widget> _buildHigh() {
    final d = _data;
    final pathways    = (d['pathway_suggestions']  as List<dynamic>?) ?? [];
    final exams       = (d['exam_suggestions']      as List<dynamic>?) ?? [];
    final careers     = (d['recommended_careers']   as List<dynamic>?) ?? [];
    final actionItems = (d['action_items']          as List<dynamic>?) ?? [];
    final rationale   = d['rationale'] as String?;

    return [
      if (exams.isNotEmpty) ...[
        _staggered(1, const _SectionHeader(title: 'Exam Readiness', icon: Icons.assignment_turned_in_rounded, color: kViolet)),
        const SizedBox(height: 14),
        _staggered(1, Column(
          children: exams.map((e) => _ExamCard(exam: e as Map<String, dynamic>)).toList(),
        )),
        const SizedBox(height: 28),
      ],
      if (pathways.isNotEmpty) ...[
        _staggered(2, const _SectionHeader(title: 'Recommended Pathways', icon: Icons.route_rounded, color: kSky)),
        const SizedBox(height: 14),
        _staggered(2, _PillGroup(items: pathways.map((p) => p.toString()).toList(), color: kSky)),
        const SizedBox(height: 28),
      ],
      if (careers.isNotEmpty) ...[
        _staggered(3, const _SectionHeader(title: 'Career Options', icon: Icons.work_history_rounded, color: kEmerald)),
        const SizedBox(height: 14),
        _staggered(3, _PillGroup(items: careers.map((c) => c.toString()).toList(), color: kEmerald)),
        const SizedBox(height: 28),
      ],
      if (actionItems.isNotEmpty) ...[
        _staggered(4, const _SectionHeader(title: 'Action Items', icon: Icons.checklist_rounded, color: kTeal)),
        const SizedBox(height: 14),
        _staggered(4, _ActionItemsList(items: actionItems.map((e) => e.toString()).toList())),
        const SizedBox(height: 28),
      ],
      if (rationale != null && rationale.isNotEmpty) ...[
        _staggered(5, const _SectionHeader(title: 'Expert Analysis', icon: Icons.psychology_rounded, color: kAmber)),
        const SizedBox(height: 14),
        _staggered(5, _RationaleCard(text: rationale)),
      ],
    ];
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  UNDERGRADUATE
  // ═══════════════════════════════════════════════════════════════════════════
  List<Widget> _buildUndergrad() {
    final d = _data;
    final domain         = d['domain_focus']         as String?;
    final careers        = (d['recommended_careers'] as List<dynamic>?) ?? [];
    final skills         = (d['skills_needed']       as List<dynamic>?) ?? [];
    final certifications = (d['certifications']      as List<dynamic>?) ?? [];
    final nextStep       = d['pathway_next_step']    as String?;
    final actionItems    = (d['action_items']        as List<dynamic>?) ?? [];
    final rationale      = d['rationale']            as String?;

    return [
      if (domain != null && domain.isNotEmpty) ...[
        _staggered(1, _DomainBanner(domain: domain)),
        const SizedBox(height: 28),
      ],
      if (careers.isNotEmpty) ...[
        _staggered(2, const _SectionHeader(title: 'Recommended Careers', icon: Icons.work_rounded, color: kEmerald)),
        const SizedBox(height: 14),
        _staggered(2, _PillGroup(items: careers.map((c) => c.toString()).toList(), color: kEmerald)),
        const SizedBox(height: 28),
      ],
      if (skills.isNotEmpty) ...[
        _staggered(3, const _SectionHeader(title: 'Skills to Build', icon: Icons.code_rounded, color: kViolet)),
        const SizedBox(height: 14),
        _staggered(3, _SkillsGrid(skills: skills.map((s) => s.toString()).toList())),
        const SizedBox(height: 28),
      ],
      if (certifications.isNotEmpty) ...[
        _staggered(4, const _SectionHeader(title: 'Certifications', icon: Icons.verified_rounded, color: kAmber)),
        const SizedBox(height: 14),
        _staggered(4, _PillGroup(items: certifications.map((c) => c.toString()).toList(), color: kAmber)),
        const SizedBox(height: 28),
      ],
      if (nextStep != null && nextStep.isNotEmpty) ...[
        _staggered(5, _NextStepBanner(text: nextStep)),
        const SizedBox(height: 28),
      ],
      if (actionItems.isNotEmpty) ...[
        _staggered(6, const _SectionHeader(title: 'Action Items', icon: Icons.checklist_rounded, color: kTeal)),
        const SizedBox(height: 14),
        _staggered(6, _ActionItemsList(items: actionItems.map((e) => e.toString()).toList())),
        const SizedBox(height: 28),
      ],
      if (rationale != null && rationale.isNotEmpty) ...[
        _staggered(7, const _SectionHeader(title: 'Expert Analysis', icon: Icons.psychology_rounded, color: kAmber)),
        const SizedBox(height: 14),
        _staggered(7, _RationaleCard(text: rationale)),
      ],
    ];
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  TIER 2 — flat recommendations array with analysis_summary
  // ═══════════════════════════════════════════════════════════════════════════
  List<Widget> _buildTier2() {
    final recs = _tier2Recommendations;
    final summary = _tier2Summary;

    return [
      // ── Analysis Summary ──────────────────────────────────────────────
      if (summary.isNotEmpty) ...[
        _staggered(0, const _SectionHeader(
            title: 'Analysis Summary', icon: Icons.analytics_rounded, color: kViolet)),
        const SizedBox(height: 14),
        _staggered(0, Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: kViolet.withOpacity(0.07), blurRadius: 12, offset: const Offset(0, 4))],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(color: kVioletLight, borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.lightbulb_outline_rounded, color: kViolet, size: 18),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(summary,
                    style: const TextStyle(fontSize: 13.5, color: kMuted, height: 1.6)),
              ),
            ],
          ),
        )),
        const SizedBox(height: 28),
      ],

      // ── Career Recommendations ─────────────────────────────────────────
      if (recs.isNotEmpty) ...[
        _staggered(1, const _SectionHeader(
            title: 'Career Recommendations', icon: Icons.explore_rounded, color: kEmerald)),
        const SizedBox(height: 14),
        ...recs.asMap().entries.map((entry) {
          final idx = entry.key;
          final rec = entry.value as Map<String, dynamic>;
          final staggerIdx = (2 + idx).clamp(0, _sectionCount - 1);
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: _staggered(staggerIdx, _Tier2CareerCard(rec: rec)),
          );
        }),
      ],
    ];
  }

  Widget _staggered(int index, Widget child) {
    final i = index.clamp(0, _sectionCount - 1);
    return SlideTransition(
      position: _slideAnims[i],
      child: FadeTransition(opacity: _fadeAnims[i], child: child),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  COMMON INSIGHTS SECTION
// ═══════════════════════════════════════════════════════════════════════════════
class _CommonInsightsSection extends StatelessWidget {
  final Map<String, dynamic> insights;
  const _CommonInsightsSection({required this.insights});

  static const Color kViolet      = Color(0xFF8B5CF6);
  static const Color kVioletLight = Color(0xFFEDE9FE);
  static const Color kMuted       = Color(0xFF7C6FA0);
  static const Color kRed         = Color(0xFFDC2626);

  @override
  Widget build(BuildContext context) {
    final summary    = insights['personality_summary'] as String?;
    final redFlags   = (insights['red_flags'] as List<dynamic>?) ?? [];
    final disclaimer = insights['disclaimer'] as String?;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (summary != null && summary.isNotEmpty) ...[
          const _SectionHeader(
            title: 'Personality Snapshot',
            icon: Icons.person_outline_rounded,
            color: kViolet,
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(color: kViolet.withOpacity(0.07), blurRadius: 12, offset: const Offset(0, 4)),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(color: kVioletLight, borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.lightbulb_outline_rounded, color: kViolet, size: 18),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(summary,
                      style: const TextStyle(fontSize: 13.5, color: kMuted, height: 1.6)),
                ),
              ],
            ),
          ),
        ],

        // ── Red Flags ───────────────────────────────────────
        if (redFlags.isNotEmpty) ...[
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: kRed.withOpacity(0.2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Icon(Icons.warning_amber_rounded, color: kRed, size: 18),
                  const SizedBox(width: 8),
                  Text('Areas of Concern',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: kRed)),
                ]),
                const SizedBox(height: 10),
                ...redFlags.map((flag) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('• ', style: TextStyle(color: kRed, fontWeight: FontWeight.w700)),
                      Expanded(child: Text(flag.toString(),
                          style: TextStyle(fontSize: 12.5, color: kRed.withOpacity(0.85), height: 1.5))),
                    ],
                  ),
                )),
              ],
            ),
          ),
        ],

        // ── Disclaimer ──────────────────────────────────────
        if (disclaimer != null && disclaimer.isNotEmpty) ...[
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF5F3FF),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: kViolet.withOpacity(0.15)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded, color: kViolet.withOpacity(0.5), size: 16),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(disclaimer,
                      style: TextStyle(fontSize: 11.5, color: kMuted.withOpacity(0.8), height: 1.5, fontStyle: FontStyle.italic)),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  SECTION HEADER
// ═══════════════════════════════════════════════════════════════════════════════
class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  const _SectionHeader({required this.title, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: color, size: 18),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Text(title,
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: const Color(0xFF1E1040))),
      ),
    ]);
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  STREAM BAR (middle school) — with optional reason
// ═══════════════════════════════════════════════════════════════════════════════
class _StreamBar extends StatelessWidget {
  final String name;
  final double pct;
  final String? reason;
  const _StreamBar({required this.name, required this.pct, this.reason});

  @override
  Widget build(BuildContext context) {
    final fraction = (pct / 100).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: const Color(0xFF8B5CF6).withOpacity(0.06), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(child: Text(name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF1E1040)))),
                Text('${pct.toStringAsFixed(0)}%',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800,
                        color: pct >= 70 ? const Color(0xFF059669) : const Color(0xFFD97706))),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: fraction,
                minHeight: 7,
                backgroundColor: const Color(0xFFEDE9FE),
                valueColor: AlwaysStoppedAnimation(
                    pct >= 70 ? const Color(0xFF059669) : const Color(0xFFD97706)),
              ),
            ),
            if (reason != null && reason!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(reason!,
                  style: const TextStyle(fontSize: 12, color: Color(0xFF7C6FA0), height: 1.4)),
            ],
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  CAREER CARD (middle school) — with growth_potential & market_demand
// ═══════════════════════════════════════════════════════════════════════════════
class _CareerCard extends StatelessWidget {
  final Map<String, dynamic> card;
  const _CareerCard({required this.card});

  static const Color kViolet  = Color(0xFF8B5CF6);
  static const Color kEmerald = Color(0xFF059669);
  static const Color kMuted   = Color(0xFF7C6FA0);

  Color _badgeColor(String? level) {
    switch (level?.toUpperCase()) {
      case 'HIGH':   return kEmerald;
      case 'MEDIUM': return const Color(0xFFD97706);
      default:       return const Color(0xFFEF4444);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title       = card['title'] as String? ?? '';
    final salary      = card['salary_estimate'] as String? ?? '';
    final desc        = card['description'] as String? ?? '';
    final alignment   = card['skills_alignment'] as String? ?? '';
    final compat      = (card['family_compatibility_score'] as num?)?.toInt();
    final growth      = card['growth_potential'] as String?;
    final demand      = card['market_demand'] as String?;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: kViolet.withOpacity(0.07), blurRadius: 14, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title & salary
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: const Color(0xFFEDE9FE), borderRadius: BorderRadius.circular(10)),
                child: const Icon(Icons.work_rounded, color: kViolet, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFF1E1040))),
                    if (salary.isNotEmpty)
                      Text(salary, style: TextStyle(fontSize: 12, color: kEmerald, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ],
          ),
          if (desc.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(desc, style: const TextStyle(fontSize: 13, color: kMuted, height: 1.5)),
          ],
          if (alignment.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F3FF),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.psychology_alt_rounded, color: kViolet, size: 16),
                  const SizedBox(width: 8),
                  Expanded(child: Text(alignment, style: const TextStyle(fontSize: 12, color: kMuted, height: 1.4))),
                ],
              ),
            ),
          ],
          // Badges row: compatibility, growth, demand
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (compat != null)
                _Badge(label: 'Family Fit', value: '$compat%',
                    color: compat >= 70 ? kEmerald : const Color(0xFFD97706)),
              if (growth != null)
                _Badge(label: 'Growth', value: growth, color: _badgeColor(growth)),
              if (demand != null)
                _Badge(label: 'Demand', value: demand, color: _badgeColor(demand)),
            ],
          ),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _Badge({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$label: ', style: TextStyle(fontSize: 11, color: color.withOpacity(0.7), fontWeight: FontWeight.w500)),
          Text(value, style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  EXAM CARD (high school)
// ═══════════════════════════════════════════════════════════════════════════════
class _ExamCard extends StatelessWidget {
  final Map<String, dynamic> exam;
  const _ExamCard({required this.exam});

  @override
  Widget build(BuildContext context) {
    final name  = exam['exam_name'] as String? ?? '';
    final score = (exam['confidence_score'] as num?)?.toDouble() ?? 0;
    final note  = exam['note'] as String? ?? '';
    final frac  = (score / 100).clamp(0.0, 1.0);
    final color = score >= 75 ? const Color(0xFF059669) : score >= 50 ? const Color(0xFFD97706) : const Color(0xFFEF4444);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: const Color(0xFF8B5CF6).withOpacity(0.06), blurRadius: 10, offset: const Offset(0, 3))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(child: Text(name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF1E1040)))),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(8)),
                  child: Text('${score.toStringAsFixed(0)}%', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(value: frac, minHeight: 6, backgroundColor: const Color(0xFFEDE9FE), valueColor: AlwaysStoppedAnimation(color)),
            ),
            if (note.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(note, style: const TextStyle(fontSize: 12, color: Color(0xFF7C6FA0), height: 1.4)),
            ],
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  PILL GROUP — chips for pathways / careers / certifications
// ═══════════════════════════════════════════════════════════════════════════════
class _PillGroup extends StatelessWidget {
  final List<String> items;
  final Color color;
  const _PillGroup({required this.items, required this.color});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 9,
      runSpacing: 9,
      children: items.map((item) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.25)),
        ),
        child: Text(item, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: color)),
      )).toList(),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  ACTION ITEMS LIST — numbered checklist
// ═══════════════════════════════════════════════════════════════════════════════
class _ActionItemsList extends StatelessWidget {
  final List<String> items;
  const _ActionItemsList({required this.items});

  static const Color kTeal = Color(0xFF0D9488);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: kTeal.withOpacity(0.07), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Column(
        children: items.asMap().entries.map((entry) {
          final idx = entry.key;
          final item = entry.value;
          return Padding(
            padding: EdgeInsets.only(bottom: idx < items.length - 1 ? 12 : 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 24, height: 24,
                  decoration: BoxDecoration(
                    color: kTeal.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Text('${idx + 1}',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: kTeal)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(item,
                      style: const TextStyle(fontSize: 13, color: Color(0xFF1E1040), height: 1.5)),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  SKILLS GRID (undergrad)
// ═══════════════════════════════════════════════════════════════════════════════
class _SkillsGrid extends StatelessWidget {
  final List<String> skills;
  const _SkillsGrid({required this.skills});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: skills.map((s) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF8B5CF6).withOpacity(0.2)),
          boxShadow: [BoxShadow(color: const Color(0xFF8B5CF6).withOpacity(0.05), blurRadius: 6, offset: const Offset(0, 2))],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.bolt_rounded, color: Color(0xFF8B5CF6), size: 16),
            const SizedBox(width: 6),
            Flexible(child: Text(s, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF1E1040)))),
          ],
        ),
      )).toList(),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  DOMAIN BANNER (undergrad)
// ═══════════════════════════════════════════════════════════════════════════════
class _DomainBanner extends StatelessWidget {
  final String domain;
  const _DomainBanner({required this.domain});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6D28D9), Color(0xFF8B5CF6)],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: const Color(0xFF8B5CF6).withOpacity(0.25), blurRadius: 16, offset: const Offset(0, 6))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.18),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text('Domain Focus',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white70, letterSpacing: 0.5)),
          ),
          const SizedBox(height: 12),
          Text(domain,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: -0.3)),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  NEXT STEP BANNER (undergrad)
// ═══════════════════════════════════════════════════════════════════════════════
class _NextStepBanner extends StatelessWidget {
  final String text;
  const _NextStepBanner({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDFA),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF0D9488).withOpacity(0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF0D9488).withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.trending_up_rounded, color: Color(0xFF0D9488), size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Next Step (3-6 months)',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF0D9488))),
                const SizedBox(height: 6),
                Text(text, style: const TextStyle(fontSize: 13, color: Color(0xFF1E1040), height: 1.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  RATIONALE CARD — expert analysis
// ═══════════════════════════════════════════════════════════════════════════════
class _RationaleCard extends StatelessWidget {
  final String text;
  const _RationaleCard({required this.text});

  static const Color kViolet      = Color(0xFF8B5CF6);
  static const Color kVioletLight = Color(0xFFEDE9FE);
  static const Color kMuted       = Color(0xFF7C6FA0);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: kViolet.withOpacity(0.07), blurRadius: 14, offset: const Offset(0, 5))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('\u201C',
            style: TextStyle(fontSize: 56, height: 0.7, color: kViolet.withOpacity(0.18), fontWeight: FontWeight.w900)),
        const SizedBox(height: 8),
        Text(text, style: const TextStyle(fontSize: 14, color: kMuted, height: 1.65)),
        const SizedBox(height: 16),
        Row(children: [
          Container(
            width: 30, height: 30,
            decoration: BoxDecoration(color: kVioletLight, shape: BoxShape.circle),
            child: const Icon(Icons.psychology_rounded, color: kViolet, size: 16),
          ),
          const SizedBox(width: 8),
          const Text('AI Career Counsellor',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: kViolet)),
        ]),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  ORB — decorative gradient circle
// ═══════════════════════════════════════════════════════════════════════════════
class _Orb extends StatelessWidget {
  final double size;
  final double opacity;
  const _Orb({required this.size, required this.opacity});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size, height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [Colors.white.withOpacity(opacity), Colors.white.withOpacity(0)],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  ARC DIAL PAINTER — hero score gauge
// ═══════════════════════════════════════════════════════════════════════════════
class _ArcDialPainter extends CustomPainter {
  final double progress;
  final double score;
  _ArcDialPainter({required this.progress, required this.score});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 10;
    const startAngle = math.pi * 0.75;
    const sweep = math.pi * 1.5;

    final bgPaint = Paint()
      ..color = Colors.white.withOpacity(0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(Rect.fromCircle(center: center, radius: radius), startAngle, sweep, false, bgPaint);

    final fgPaint = Paint()
      ..shader = const LinearGradient(colors: [Color(0xFF22D3EE), Color(0xFF8B5CF6)]).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(Rect.fromCircle(center: center, radius: radius), startAngle, sweep * progress * (score / 100), false, fgPaint);

    final textPainter = TextPainter(
      text: TextSpan(
        text: '${(score * progress).toStringAsFixed(0)}',
        style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    textPainter.paint(canvas, center - Offset(textPainter.width / 2, textPainter.height / 2 + 4));

    final labelPainter = TextPainter(
      text: TextSpan(
        text: 'Score',
        style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 11, fontWeight: FontWeight.w600),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    labelPainter.paint(canvas, Offset(center.dx - labelPainter.width / 2, center.dy + textPainter.height / 2 - 2));
  }

  @override
  bool shouldRepaint(covariant _ArcDialPainter old) => old.progress != progress;
}

// ═══════════════════════════════════════════════════════════════════════════════
//  TIER 2 CAREER CARD — rich card with opportunity score, skills, path
// ═══════════════════════════════════════════════════════════════════════════════
class _Tier2CareerCard extends StatelessWidget {
  final Map<String, dynamic> rec;
  const _Tier2CareerCard({required this.rec});

  static const Color kViolet  = Color(0xFF8B5CF6);
  static const Color kEmerald = Color(0xFF059669);
  static const Color kMuted   = Color(0xFF7C6FA0);
  static const Color kSky     = Color(0xFF0EA5E9);
  static const Color kAmber   = Color(0xFFD97706);

  @override
  Widget build(BuildContext context) {
    final title      = rec['career_title'] as String? ?? '';
    final desc       = rec['description'] as String? ?? '';
    final reasoning  = rec['match_reasoning'] as String? ?? '';
    final cluster    = rec['cluster_insights'] as String? ?? '';
    
    double resolveScore() {
      final keys = ['confidence_score', 'opportunity_score', 'match_score', 'match_percentage'];
      for (final k in keys) {
        if (rec[k] != null) {
          if (rec[k] is num) return (rec[k] as num).toDouble();
          if (rec[k] is String) return double.tryParse(rec[k] as String) ?? 0.0;
        }
      }
      return 0.0;
    }
    final score      = resolveScore();
    final path       = (rec['career_path_progression'] as List<dynamic>?) ?? [];
    final skillGap   = rec['skill_gap_analysis'] as Map<String, dynamic>?;
    final strengths  = (skillGap?['existing_strengths'] as List<dynamic>?) ?? [];
    final toAcquire  = (skillGap?['skills_to_acquire'] as List<dynamic>?) ?? [];

    final scoreFrac  = (score / 100).clamp(0.0, 1.0);
    final scoreColor = score >= 80 ? kEmerald : score >= 60 ? kAmber : const Color(0xFFEF4444);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: kViolet.withOpacity(0.08), blurRadius: 16, offset: const Offset(0, 6))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Title + Score ──────────────────────────────────────
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDE9FE),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.work_rounded, color: kViolet, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(title,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF1E1040))),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: scoreColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: scoreColor.withOpacity(0.3)),
                ),
                child: Text('${score.toStringAsFixed(0)}%',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: scoreColor)),
              ),
            ],
          ),

          // ── Confidence score bar ──────────────────────────────
          const SizedBox(height: 14),
          Row(
            children: [
              const Text('Confidence Score', style: TextStyle(fontSize: 11, color: kMuted, fontWeight: FontWeight.w500)),
              const Spacer(),
              Text('${score.toStringAsFixed(0)}/100', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: scoreColor)),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: scoreFrac,
              minHeight: 7,
              backgroundColor: const Color(0xFFEDE9FE),
              valueColor: AlwaysStoppedAnimation(scoreColor),
            ),
          ),

          // ── Description ────────────────────────────────────────
          if (desc.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(desc, style: const TextStyle(fontSize: 13, color: kMuted, height: 1.55)),
          ],

          // ── Match Reasoning ─────────────────────────────────────
          if (reasoning.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F3FF),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.psychology_alt_rounded, color: kViolet, size: 16),
                  const SizedBox(width: 10),
                  Expanded(child: Text(reasoning,
                      style: const TextStyle(fontSize: 12.5, color: kMuted, height: 1.45))),
                ],
              ),
            ),
          ],

          // ── Cluster Insights ────────────────────────────────────
          if (cluster.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: kSky.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: kSky.withOpacity(0.2)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.hub_rounded, color: kSky, size: 15),
                  const SizedBox(width: 8),
                  Expanded(child: Text(cluster,
                      style: TextStyle(fontSize: 12, color: kSky.withOpacity(0.9), height: 1.4))),
                ],
              ),
            ),
          ],

          // ── Career Path Progression ─────────────────────────────
          if (path.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text('Career Path', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF1E1040))),
            const SizedBox(height: 8),
            Row(
              children: path.asMap().entries.map((entry) {
                final idx = entry.key;
                final step = entry.value.toString();
                final isLast = idx == path.length - 1;
                return Expanded(
                  child: Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                          decoration: BoxDecoration(
                            color: kViolet.withOpacity((0.06 + idx * 0.04).clamp(0.0, 1.0)),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(step,
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: kViolet.withOpacity((0.7 + idx * 0.1).clamp(0.0, 1.0)))),
                        ),
                      ),
                      if (!isLast)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: Icon(Icons.chevron_right_rounded, color: kViolet.withOpacity(0.3), size: 16),
                        ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ],

          // ── Skill Gap Analysis ──────────────────────────────────
          if (strengths.isNotEmpty || toAcquire.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text('Skill Gap Analysis', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF1E1040))),
            const SizedBox(height: 10),

            // Strengths
            if (strengths.isNotEmpty) ...[
              Row(
                children: [
                  Icon(Icons.check_circle_rounded, color: kEmerald, size: 14),
                  const SizedBox(width: 6),
                  Text('Your Strengths', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: kEmerald)),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: strengths.map((s) => Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: kEmerald.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: kEmerald.withOpacity(0.2)),
                  ),
                  child: Text(s.toString(),
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: kEmerald)),
                )).toList(),
              ),
              const SizedBox(height: 10),
            ],

            // Skills to acquire
            if (toAcquire.isNotEmpty) ...[
              Row(
                children: [
                  Icon(Icons.arrow_upward_rounded, color: kAmber, size: 14),
                  const SizedBox(width: 6),
                  Text('Skills to Acquire', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: kAmber)),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: toAcquire.map((s) => Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: kAmber.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: kAmber.withOpacity(0.2)),
                  ),
                  child: Text(s.toString(),
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: kAmber)),
                )).toList(),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  DEBUG: Raw JSON card — shown when no recognized sections render
// ═══════════════════════════════════════════════════════════════════════════════
class _RawJsonDebugCard extends StatelessWidget {
  final Map<String, dynamic> json;
  const _RawJsonDebugCard({required this.json});

  @override
  Widget build(BuildContext context) {
    final pretty = const JsonEncoder.withIndent('  ').convert(json);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFBBF24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(children: [
            Icon(Icons.bug_report_rounded, color: Color(0xFFD97706), size: 20),
            SizedBox(width: 8),
            Text('Debug: Raw API Response',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF92400E))),
          ]),
          const SizedBox(height: 8),
          const Text(
            'No recognized sections found. The API response keys don\'t match the expected structure.',
            style: TextStyle(fontSize: 12, color: Color(0xFF78350F), height: 1.4),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
            child: SelectableText(pretty,
                style: const TextStyle(fontSize: 11, fontFamily: 'monospace', color: Color(0xFF1F2937), height: 1.4)),
          ),
        ],
      ),
    );
  }
}