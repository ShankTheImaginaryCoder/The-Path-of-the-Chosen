import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'dart:async';
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'settings_screen.dart';
import '/providers/events_service.dart';
import '/providers/notification_service.dart'; // 👈 import new service

class _AppLifecycleObserver extends WidgetsBindingObserver {
  final Function() onResumed;
  _AppLifecycleObserver({required this.onResumed});

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) onResumed();
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  int _selectedIndex = 0;
  late Future<User?> _userFuture;
  late AnimationController _animationController;
  late AnimationController _pulseController;
  late _AppLifecycleObserver _lifecycleObserver;
  final PageController _pageController = PageController();
  int _currentQuotePage = 0;

  // ── Notifications ─────────────────────────────
  List<AppNotification> _notifications = [];
  bool _isLoadingNotifications = false;

  // Realtime unread count from Firestore stream
  int _unreadCount = 0;

  // ── Events ────────────────────────────────────
  List<Map<String, dynamic>> _upcomingEvents = [];
  bool _isLoadingEvents = true;
  double? userLat;
  double? userLng;

  // ── Career Recommendations ────────────────────
  List<Map<String, dynamic>> _careerRecommendations = [];
  bool _isLoadingCareerRecommendations = false;
  bool _hasCompletedAssessment = false;
  String? _selectedLevel;

  final List<Map<String, dynamic>> _trendingCareerSpotlights = const [
    {
      'title': 'Data Analyst',
      'subtitle': 'Business + analytics',
      'salary': '4-10 LPA',
      'growth': 'High Demand',
      'spotlight': 'Hiring surged in product and fintech teams.',
      'icon': Icons.bar_chart_rounded,
      'color': Color(0xFF3B82F6),
    },
    {
      'title': 'UI/UX Designer',
      'subtitle': 'Design + research',
      'salary': '5-14 LPA',
      'growth': 'Fast Growth',
      'spotlight': 'Digital-first brands are expanding design squads.',
      'icon': Icons.design_services_rounded,
      'color': Color(0xFF8B5CF6),
    },
    {
      'title': 'Cloud Engineer',
      'subtitle': 'Infra + devops',
      'salary': '6-16 LPA',
      'growth': 'Very High',
      'spotlight': 'Cloud migration projects are opening new roles.',
      'icon': Icons.cloud_rounded,
      'color': Color(0xFF10B981),
    },
    {
      'title': 'Cybersecurity Analyst',
      'subtitle': 'Security + risk',
      'salary': '6-15 LPA',
      'growth': 'Strong Outlook',
      'spotlight': 'Security hiring stays resilient across industries.',
      'icon': Icons.security_rounded,
      'color': Color(0xFFF59E0B),
    },
  ];

  final List<Map<String, dynamic>> _motivationalQuotes = [
    {
      'quote': 'A new journey begins with the right choice.',
      'subtext': 'Let AI guide your career path',
      'icon': Icons.auto_awesome_rounded,
    },
    {
      'quote': 'Your future is created by what you do today.',
      'subtext': 'Take the first step now',
      'icon': Icons.rocket_launch_rounded,
    },
    {
      'quote': 'Success is the sum of small efforts repeated.',
      'subtext': 'Build your skills daily',
      'icon': Icons.trending_up_rounded,
    },
  ];

  @override
  void initState() {
    super.initState();
    _fetchEventsFallback();
    _loadAllNotifications();
    _subscribeToUnreadCount();
    _loadCareerRecommendations();
    _userFuture = _getCurrentUser();

    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..forward();

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    Future.delayed(const Duration(seconds: 3), _autoScrollQuotes);

    _lifecycleObserver = _AppLifecycleObserver(onResumed: _refreshUserData);
    WidgetsBinding.instance.addObserver(_lifecycleObserver);
  }

  // ── Notification helpers ──────────────────────

  /// Listens to Firestore for realtime unread badge count
  void _subscribeToUnreadCount() {
    NotificationService.unreadCountStream().listen((count) {
      if (mounted) setState(() => _unreadCount = count);
    });
  }

  /// Loads career recommendations from cached assessment result
  Future<void> _loadCareerRecommendations() async {
    if (!mounted) return;
    setState(() => _isLoadingCareerRecommendations = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final resultJson = prefs.getString('latest_assessment_result_json');
      _selectedLevel = prefs.getString('latest_assessment_selected_level');
      final tier = prefs.getInt('latest_assessment_tier');
      final dateStr = prefs.getString('latest_assessment_date');
      final hasAssessment = resultJson != null && resultJson.isNotEmpty;
      
      if (hasAssessment) {
        final result = jsonDecode(resultJson) as Map<String, dynamic>;
        final recommendations = <Map<String, dynamic>>[];

        // Parse based on the selected level
        if (_selectedLevel == 'middle_school') {
          final middleRecs =
              result['middle_school_recommendations'] as Map<String, dynamic>?;
          final cards = middleRecs?['career_cards'] as List? ?? [];
          recommendations.addAll(
            cards.map(
              (card) => {
                'title': card['title'] ?? 'Career',
                'subtitle': card['description'] ?? '',
                'matchPercentage': card['match_percentage'] ?? 0,
                'salary': card['salary_range'] ?? 'N/A',
                'growth': card['growth_potential'] ?? 'N/A',
              },
            ),
          );
        } else if (_selectedLevel == 'high_school') {
          final highRecs =
              result['high_school_recommendations'] as Map<String, dynamic>?;
          final careers = highRecs?['recommended_careers'] as List? ?? [];
          recommendations.addAll(
            careers.map(
              (career) => {
                'title': career['title'] ?? 'Career',
                'subtitle': career['field'] ?? '',
                'matchPercentage': career['match_score'] ?? 0,
                'salary': career['salary_range'] ?? 'N/A',
                'growth': career['growth_trend'] ?? 'N/A',
              },
            ),
          );
        } else if (_selectedLevel == 'undergrad') {
          final undergradRecs =
              result['undergrad_recommendations'] as Map<String, dynamic>?;
          final careers = undergradRecs?['recommended_careers'] as List? ?? [];
          recommendations.addAll(
            careers.map(
              (career) => {
                'title': career['title'] ?? 'Career',
                'subtitle': career['field'] ?? '',
                'matchPercentage': career['match_score'] ?? 0,
                'salary': career['salary_range'] ?? 'N/A',
                'growth': career['growth_trend'] ?? 'N/A',
              },
            ),
          );
        }

        if (mounted) {
          setState(() {
            _hasCompletedAssessment = true;
            _careerRecommendations = recommendations;
            _isLoadingCareerRecommendations = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _hasCompletedAssessment = false;
            _careerRecommendations = [];
            _isLoadingCareerRecommendations = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _hasCompletedAssessment = false;
          _careerRecommendations = [];
          _isLoadingCareerRecommendations = false;
        });
      }
    }
  }

  /// Loads event notifications + global announcements, merges and sorts them
  Future<void> _loadAllNotifications() async {
    if (!mounted) return;
    setState(() => _isLoadingNotifications = true);

    try {
      final results = await Future.wait([
        NotificationService.fetchUserNotifications(),
        NotificationService.fetchAnnouncementsWithReadState(),
      ]);

      final userNotifs = results[0];
      final announcements = results[1];

      // merge & sort newest first
      final merged = [...userNotifs, ...announcements]
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

      if (mounted) {
        setState(() {
          _notifications = merged;
          _isLoadingNotifications = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading notifications: $e');
      if (mounted) setState(() => _isLoadingNotifications = false);
    }
  }

  /// Called when user taps "Mark all as read"
  Future<void> _markAllAsRead() async {
    await NotificationService.markAllAsRead();
    setState(() {
      _notifications =
          _notifications.map((n) => n.copyWith(isRead: true)).toList();
    });
  }

  /// Called when user taps a single notification
  Future<void> _handleNotificationTap(AppNotification notif) async {
    await _openNotification(notif, closeSheet: true);
  }

  Future<void> _openNotification(
    AppNotification notif, {
    bool closeSheet = false,
  }) async {
    // Mark as read in Firestore
    if (!notif.isRead) {
      if (notif.type == NotificationType.announcement) {
        await NotificationService.markAnnouncementRead(notif.id);
      } else {
        await NotificationService.markAsRead(notif.id);
      }
      setState(() {
        final idx = _notifications.indexWhere((n) => n.id == notif.id);
        if (idx != -1) {
          _notifications[idx] = _notifications[idx].copyWith(isRead: true);
        }
      });
    }

    // Navigate based on type
    if (!mounted) return;
    if (notif.route != null && notif.route!.isNotEmpty) {
      if (closeSheet && Navigator.canPop(context)) {
        Navigator.pop(context);
      }
      Navigator.pushNamed(context, notif.route!);
      return;
    }

    switch (notif.type) {
      case NotificationType.announcement:
        if (closeSheet && Navigator.canPop(context)) {
          Navigator.pop(context);
        }
        // No dedicated route — stays on home, already shown in sheet
        break;
      case NotificationType.event:
      case NotificationType.newEvent:
      case NotificationType.eventReminder:
        // Scroll to events section (tab stays on home)
        if (closeSheet && Navigator.canPop(context)) {
          Navigator.pop(context);
        }
        setState(() => _selectedIndex = 0);
        break;
    }
  }

  // ── Events helpers ────────────────────────────

  Future<void> _fetchEventsFallback() async {
    try {
      final events = await EventService.fetchEvents(20.5937, 78.9629);
      if (!mounted) return;

      // sync to Firestore notifications
      await NotificationService.syncEventNotifications(events);
      await _loadAllNotifications(); // refresh notification list

      setState(() {
        _upcomingEvents = events;
        _isLoadingEvents = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingEvents = false);
    }
  }

  // ── Misc helpers ──────────────────────────────

  void _autoScrollQuotes() {
    if (!mounted) return;
    setState(() {
      _currentQuotePage = (_currentQuotePage + 1) % _motivationalQuotes.length;
    });
    _pageController.animateToPage(
      _currentQuotePage,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
    );
    Future.delayed(const Duration(seconds: 5), _autoScrollQuotes);
  }

  @override
  void dispose() {
    _animationController.dispose();
    _pulseController.dispose();
    _pageController.dispose();
    WidgetsBinding.instance.removeObserver(_lifecycleObserver);
    super.dispose();
  }

  void _refreshUserData() {
    if (mounted) setState(() => _userFuture = _getCurrentUser());
  }

  Future<User?> _getCurrentUser() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) await user.reload();
      return FirebaseAuth.instance.currentUser;
    } catch (e) {
      debugPrint('Error fetching user: $e');
      return null;
    }
  }

  void _onTabSelected(int index) => setState(() => _selectedIndex = index);

  // ── AppBar ────────────────────────────────────

  PreferredSizeWidget _buildTopAppBar(User? user) {
    return AppBar(
      backgroundColor: const Color(0xFF163BB6),
      elevation: 0,
      automaticallyImplyLeading: false,
      titleSpacing: 16,
      toolbarHeight: 80,
      title: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [Color(0xFF4A90E2), Color(0xFF50C9FF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.white.withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: CircleAvatar(
              radius: 26,
              backgroundColor: Colors.transparent,
              child: IconButton(
                onPressed: () async {
                  final result = await Navigator.pushNamed(context, '/profile');
                  if (result == true) _refreshUserData();
                },
                icon: const Icon(Icons.person, size: 24, color: Colors.white),
                padding: EdgeInsets.zero,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  "Welcome back,",
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  user?.displayName ?? 'Guest',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        Stack(
          children: [
            Container(
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: IconButton(
                onPressed: _showNotificationsBottomSheet,
                icon: const Icon(
                  Icons.notifications_rounded,
                  color: Colors.white,
                ),
              ),
            ),
            if (_unreadCount > 0)
              Positioned(
                right: 12,
                top: 8,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    _unreadCount > 9 ? '9+' : '$_unreadCount',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  // ── Notifications Bottom Sheet ─────────────────

  void _showNotificationsBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder:
          (context) => DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.6,
            minChildSize: 0.4,
            maxChildSize: 0.92,
            builder:
                (context, scrollController) => StatefulBuilder(
                  builder:
                      (context, setModalState) => Column(
                        children: [
                          // ── Header ──
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 16, 12, 0),
                            child: Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Notifications',
                                    style: TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                if (_notifications.any((n) => !n.isRead))
                                  Flexible(
                                    child: TextButton(
                                      onPressed: () async {
                                        await _markAllAsRead();
                                        setModalState(() {});
                                      },
                                      style: TextButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                        ),
                                        minimumSize: const Size(0, 36),
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      child: const Text(
                                        'Mark all as read',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: Color(0xFF8B5CF6),
                                        ),
                                      ),
                                    ),
                                  ),
                                IconButton(
                                  onPressed: () => Navigator.pop(context),
                                  constraints: const BoxConstraints(
                                    minWidth: 36,
                                    minHeight: 36,
                                  ),
                                  padding: const EdgeInsets.all(8),
                                  icon: const Icon(Icons.close_rounded),
                                ),
                              ],
                            ),
                          ),

                          // ── Filter chips ──
                          _buildNotificationFilterChips(setModalState),

                          const Divider(height: 1),

                          // ── Body ──
                          Expanded(
                            child:
                                _isLoadingNotifications
                                    ? const Center(
                                      child: CircularProgressIndicator(
                                        color: Color(0xFF8B5CF6),
                                      ),
                                    )
                                    : _filteredNotifications.isEmpty
                                    ? _buildEmptyNotifications()
                                    : ListView.separated(
                                      controller: scrollController,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 8,
                                      ),
                                      itemCount: _filteredNotifications.length,
                                      separatorBuilder:
                                          (_, __) => const Divider(
                                            height: 1,
                                            indent: 72,
                                          ),
                                      itemBuilder: (context, index) {
                                        final notif =
                                            _filteredNotifications[index];
                                        return _buildNotificationTile(
                                          notif: notif,
                                          onTap: () async {
                                            await _handleNotificationTap(notif);
                                            setModalState(() {});
                                          },
                                        );
                                      },
                                    ),
                          ),
                        ],
                      ),
                ),
          ),
    );
  }

  // active filter for the chip row
  NotificationType? _activeFilter;

  Widget _buildNotificationFilterChips(StateSetter setModalState) {
    final chips = [
      {'label': 'All', 'type': null},
      {'label': 'Events', 'type': NotificationType.event},
      {'label': 'Reminders', 'type': NotificationType.eventReminder},
      {'label': 'Announcements', 'type': NotificationType.announcement},
    ];

    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        children:
            chips.map((chip) {
              final type = chip['type'] as NotificationType?;
              final isActive = _activeFilter == type;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  onTap: () {
                    setState(() => _activeFilter = type);
                    setModalState(() {});
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color:
                          isActive
                              ? const Color(0xFF8B5CF6)
                              : const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      chip['label'] as String,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color:
                            isActive ? Colors.white : const Color(0xFF6B7280),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
      ),
    );
  }

  List<AppNotification> get _filteredNotifications {
    if (_activeFilter == null) return _notifications;
    return _notifications.where((n) => n.type == _activeFilter).toList();
  }

  Widget _buildEmptyNotifications() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.notifications_none_rounded,
            size: 64,
            color: Colors.grey[300],
          ),
          const SizedBox(height: 12),
          const Text(
            "You're all caught up!",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Color(0xFF6B7280),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'No notifications right now.',
            style: TextStyle(fontSize: 13, color: Color(0xFF9CA3AF)),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationTile({
    required AppNotification notif,
    required VoidCallback onTap,
  }) {
    final color = _colorForType(notif.type);
    final icon = _iconForType(notif.type);

    return InkWell(
      onTap: onTap,
      child: Container(
        color: notif.isRead ? Colors.transparent : color.withOpacity(0.04),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon container
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color:
                    notif.isRead
                        ? color.withOpacity(0.08)
                        : color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 12),

            // Text
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          notif.title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight:
                                notif.isRead
                                    ? FontWeight.w500
                                    : FontWeight.w700,
                            color: const Color(0xFF111827),
                          ),
                        ),
                      ),
                      if (!notif.isRead)
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Color(0xFFEF4444),
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    notif.message,
                    style: TextStyle(
                      fontSize: 12,
                      color:
                          notif.isRead
                              ? const Color(0xFF6B7280)
                              : const Color(0xFF374151),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.access_time_rounded,
                        size: 11,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          notif.time,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey[400],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _buildTypeChip(notif.type),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeChip(NotificationType type) {
    final label = _labelForType(type);
    final color = _colorForType(type);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  // ── Type helpers ──────────────────────────────

  Color _colorForType(NotificationType type) {
    switch (type) {
      case NotificationType.event:
        return const Color(0xFF3B82F6);
      case NotificationType.announcement:
        return const Color(0xFF8B5CF6);
      case NotificationType.newEvent:
        return const Color(0xFF10B981);
      case NotificationType.eventReminder:
        return const Color(0xFFF59E0B);
    }
  }

  IconData _iconForType(NotificationType type) {
    switch (type) {
      case NotificationType.event:
        return Icons.event_rounded;
      case NotificationType.announcement:
        return Icons.campaign_rounded;
      case NotificationType.newEvent:
        return Icons.fiber_new_rounded;
      case NotificationType.eventReminder:
        return Icons.alarm_rounded;
    }
  }

  String _labelForType(NotificationType type) {
    switch (type) {
      case NotificationType.event:
        return 'Event';
      case NotificationType.announcement:
        return 'Announcement';
      case NotificationType.newEvent:
        return 'New Event';
      case NotificationType.eventReminder:
        return 'Reminder';
    }
  }

  // ── Tier 3 dialog ─────────────────────────────

  void _showTier3ChoiceDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder:
          (context) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Proceed with Tier 3',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Proceed with the full questionnaire to complete the comprehensive Tier 3 assessment.',
                    style: TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF8B5CF6).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.question_answer_rounded,
                        color: Color(0xFF8B5CF6),
                      ),
                    ),
                    title: const Text('Continue with Questionnaire'),
                    subtitle: const Text(
                      'Proceed to the Tier 3 assessment questions.',
                    ),
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(context, '/assessment_tier3');
                    },
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
    );
  }

  // ── Build ─────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<User?>(
      future: _userFuture,
      builder: (context, snapshot) {
        final user = snapshot.data;

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        return Scaffold(
          backgroundColor: const Color(0xFFF8F9FD),
          appBar: _buildTopAppBar(user),
          floatingActionButton: Padding(
            padding: const EdgeInsets.only(bottom: 50.0),
            child: FloatingActionButton.small(
              onPressed: () => Navigator.pushNamed(context, '/chat'),
              backgroundColor: const Color(0xFF163BB6),
              elevation: 6,
              child: const Icon(
                Icons.chat_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
          floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
          body: SafeArea(
            child: Column(
              children: [
                Expanded(child: _buildContentForIndex(_selectedIndex, user)),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 10,
                        offset: const Offset(0, -5),
                      ),
                    ],
                  ),
                  child: BottomNavigationBar(
                    currentIndex: _selectedIndex,
                    onTap: _onTabSelected,
                    selectedItemColor: const Color(0xFF163BB6),
                    unselectedItemColor: const Color(0xFF9CA3AF),
                    backgroundColor: Colors.white,
                    elevation: 0,
                    type: BottomNavigationBarType.fixed,
                    selectedLabelStyle: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                    items: const [
                      BottomNavigationBarItem(
                        icon: Icon(Icons.home_rounded),
                        label: 'Home',
                      ),
                      BottomNavigationBarItem(
                        icon: Icon(Icons.assignment_rounded),
                        label: 'Assessment',
                      ),
                      BottomNavigationBarItem(
                        icon: Icon(Icons.settings_rounded),
                        label: 'Settings',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildContentForIndex(int index, User? user) {
    switch (index) {
      case 1:
        return _buildAssessmentScreen();
      case 2:
        return const SettingsScreen();
      default:
        return SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildQuoteCarousel(),
                const SizedBox(height: 20),
                _buildQuickActions(),
                const SizedBox(height: 20),
                _buildStatsCard(),
                const SizedBox(height: 20),
                _buildRecommendationsSection(),
                const SizedBox(height: 20),
                _buildUpcomingEvents(),
              ],
            ),
          ),
        );
    }
  }

  // ─────────────────────────────────────────────
  // All original widgets below — unchanged
  // ─────────────────────────────────────────────

  Widget _buildQuoteCarousel() {
    final textScale = MediaQuery.of(context).textScaleFactor;
    final cardHeight = (190 * textScale).clamp(160.0, 320.0);

    return Container(
      height: cardHeight,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF163BB6), Color(0xFF3B5FD8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF163BB6).withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            onPageChanged: (index) => setState(() => _currentQuotePage = index),
            itemCount: _motivationalQuotes.length,
            itemBuilder: (context, index) {
              final quote = _motivationalQuotes[index];
              return Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            quote['icon'] as IconData,
                            color: Colors.white.withOpacity(0.9),
                            size: 28,
                          ),
                          const SizedBox(height: 12),
                          Flexible(
                            child: Text(
                              quote['quote'] as String,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                height: 1.5,
                                color: Colors.white,
                              ),
                              softWrap: true,
                              maxLines: 4,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            quote['subtext'] as String,
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.white.withOpacity(0.8),
                              fontWeight: FontWeight.w400,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.asset(
                        'assets/splash1.png',
                        height: math.min(100.0, cardHeight * 0.5),
                        width: math.min(100.0, cardHeight * 0.5),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          Positioned(
            bottom: 16,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _motivationalQuotes.length,
                (index) => Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: _currentQuotePage == index ? 24 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color:
                        _currentQuotePage == index
                            ? Colors.white
                            : Colors.white.withOpacity(0.4),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quick Actions',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1F2937),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildQuickActionCard(
                icon: Icons.assessment_rounded,
                title: 'Take Assessment',
                subtitle: 'Find your path',
                color: const Color(0xFF3B82F6),
                onTap: () => setState(() => _selectedIndex = 1),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildQuickActionCard(
                icon: Icons.chat_rounded,
                title: 'AI Advisor',
                subtitle: 'Get guidance',
                color: const Color(0xFFF59E0B),
                onTap: () => Navigator.pushNamed(context, '/chat'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickActionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 24),
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1F2937),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFF6B7280),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUpcomingEvents() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF163BB6).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.event_rounded,
                      color: Color(0xFF163BB6),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'Upcoming Events',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1F2937),
                    ),
                  ),
                ],
              ),
              TextButton(
                onPressed: () async {
                  setState(() => _isLoadingEvents = true);
                  try {
                    final events = await EventService.fetchEvents(
                      userLat ?? 20.5937,
                      userLng ?? 78.9629,
                      zoom: "7z",
                    );
                    if (!mounted) return;
                    await NotificationService.syncEventNotifications(events);
                    await _loadAllNotifications();
                    setState(() {
                      _upcomingEvents = events;
                      _isLoadingEvents = false;
                    });
                    _showAllEventsBottomSheet(events);
                  } catch (_) {
                    if (!mounted) return;
                    setState(() => _isLoadingEvents = false);
                  }
                },
                child: const Text('View All'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_isLoadingEvents)
            const Center(child: CircularProgressIndicator()),
          if (!_isLoadingEvents && _upcomingEvents.isEmpty)
            const Text("No events found nearby"),
          ..._upcomingEvents
              .take(3)
              .map(
                (event) => Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8F9FD),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFF163BB6).withOpacity(0.1),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF163BB6).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Builder(
                          builder: (context) {
                            final parts = (event['date'] ?? 'N/A').split(' ');
                            return Column(
                              children: [
                                Text(
                                  parts.isNotEmpty ? parts[0] : '--',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF163BB6),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  parts.length > 1 ? parts[1] : '--',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    color: Color(0xFF163BB6),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              event['title'] ?? 'No Title',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                const Icon(
                                  Icons.access_time_rounded,
                                  size: 12,
                                  color: Color(0xFF6B7280),
                                ),
                                Text(
                                  event['time'] ?? 'No Time',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF6B7280),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(
                                      0xFF10B981,
                                    ).withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    event['type'] ?? 'Event',
                                    style: const TextStyle(
                                      fontSize: 10,
                                      color: Color(0xFF10B981),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 16,
                        color: Color(0xFF9CA3AF),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }

  void _showAllEventsBottomSheet(List<Map<String, dynamic>> events) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder:
          (context) => DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.75,
            minChildSize: 0.45,
            maxChildSize: 0.95,
            builder:
                (context, scrollController) => Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'All Upcoming Events',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${events.length} events found',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF6B7280),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Divider(height: 1),
                      const SizedBox(height: 8),
                      Expanded(
                        child:
                            events.isEmpty
                                ? const Center(
                                  child: Text(
                                    'No events available right now.',
                                    style: TextStyle(color: Color(0xFF6B7280)),
                                  ),
                                )
                                : ListView.separated(
                                  controller: scrollController,
                                  itemCount: events.length,
                                  separatorBuilder:
                                      (_, __) => const SizedBox(height: 10),
                                  itemBuilder: (context, index) {
                                    final event = events[index];
                                    final title =
                                        (event['title'] ?? 'No Title')
                                            .toString();
                                    final date =
                                        (event['date'] ?? 'N/A').toString();
                                    final venue =
                                        (event['venue'] ?? 'Venue TBA')
                                            .toString();
                                    final time =
                                        (event['time'] ?? 'No Time').toString();

                                    return Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFF8F9FD),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(
                                          color: const Color(
                                            0xFF163BB6,
                                          ).withOpacity(0.1),
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            title,
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF1F2937),
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Row(
                                            children: [
                                              const Icon(
                                                Icons.calendar_today_rounded,
                                                size: 14,
                                                color: Color(0xFF6B7280),
                                              ),
                                              const SizedBox(width: 6),
                                              Expanded(
                                                child: Text(
                                                  '$date • $time',
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    color: Color(0xFF6B7280),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 6),
                                          Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              const Icon(
                                                Icons.location_on_rounded,
                                                size: 14,
                                                color: Color(0xFF6B7280),
                                              ),
                                              const SizedBox(width: 6),
                                              Expanded(
                                                child: Text(
                                                  venue,
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    color: Color(0xFF6B7280),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                      ),
                    ],
                  ),
                ),
          ),
    );
  }

  Widget _buildAssessmentScreen() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 40),
          const Text(
            'Select Your Assessment Tier',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: Color(0xFF163BB6),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 40),
          _buildAssessmentTier(
            title: 'Tier 1',
            description: 'Basic assessment for beginners',
            color: const Color(0xFF3B82F6),
            onTap: () => Navigator.pushNamed(context, '/assessment_tier1'),
          ),
          const SizedBox(height: 20),
          _buildAssessmentTier(
            title: 'Tier 2',
            description: 'Intermediate assessment for career growth',
            color: const Color(0xFF8B5CF6),
            onTap: () => Navigator.pushNamed(context, '/assessment_tier2'),
          ),
          const SizedBox(height: 20),
          _buildAssessmentTier(
            title: 'Tier 3',
            description: 'Advanced assessment for professionals',
            color: const Color(0xFF10B981),
            onTap: () => _showTier3ChoiceDialog(),
          ),
        ],
      ),
    );
  }

  Widget _buildAssessmentTier({
    required String title,
    required String description,
    required Color color,
    required VoidCallback onTap,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          splashColor: color.withOpacity(0.2),
          highlightColor: color.withOpacity(0.1),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [color.withOpacity(0.05), color.withOpacity(0.15)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: color.withOpacity(0.3), width: 2),
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: color,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        description,
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFF6B7280),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.arrow_forward_ios_rounded, color: color, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatsCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF163BB6).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.star_rounded,
                    color: Color(0xFF163BB6),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Project Success',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1F2937),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: _buildStatItem(
                    icon: Icons.download_rounded,
                    label: 'Downloads',
                    value: '1.2K',
                    color: const Color(0xFF3B82F6),
                    progress: 0.9,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildStatItem(
                    icon: Icons.check_circle_rounded,
                    label: 'Successful Recommendations',
                    value: '950',
                    color: const Color(0xFF10B981),
                    progress: 0.8,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildStatItem(
                    icon: Icons.thumb_up_rounded,
                    label: 'Positive Feedback',
                    value: '85%',
                    color: const Color(0xFFF59E0B),
                    progress: 0.85,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildStatItem(
                    icon: Icons.star_rate_rounded,
                    label: 'Average Rating',
                    value: '4.7/5',
                    color: const Color(0xFF8B5CF6),
                    progress: 0.94,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    required double progress,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.1), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const Spacer(),
              Text(
                value,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF6B7280),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: color.withOpacity(0.1),
              valueColor: AlwaysStoppedAnimation<Color>(color),
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendationsSection() {
    final hasPersonalizedMatches =
        _hasCompletedAssessment && _careerRecommendations.isNotEmpty;
    final sectionTitle =
        hasPersonalizedMatches ? 'Top Matches for You' : 'Trending Careers';
    final sectionSubtitle =
        hasPersonalizedMatches
            ? 'Based on your latest assessment insights'
            : 'Industry spotlights while you start your assessment';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF163BB6).withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.lightbulb_rounded,
                color: Color(0xFF163BB6),
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              sectionTitle,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1F2937),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          sectionSubtitle,
          style: const TextStyle(
            fontSize: 12,
            color: Color(0xFF6B7280),
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 16),
        if (_isLoadingCareerRecommendations)
          SizedBox(
            height: 240,
            child: Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation(Colors.blue.shade400),
              ),
            ),
          )
        else if (hasPersonalizedMatches)
          SizedBox(
            height: 240,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _careerRecommendations.length,
              itemBuilder: (context, index) {
                final career = _careerRecommendations[index];
                final colors = [
                  const Color(0xFF3B82F6),
                  const Color(0xFF8B5CF6),
                  const Color(0xFF10B981),
                  const Color(0xFFF59E0B),
                ];
                final icons = [
                  Icons.analytics_rounded,
                  Icons.code_rounded,
                  Icons.assignment_rounded,
                  Icons.palette_rounded,
                ];
                final color = colors[index % colors.length];
                final icon = icons[index % icons.length];

                return Row(
                  children: [
                    _buildCareerTile(
                      title: career['title'] ?? 'Career',
                      subtitle: career['subtitle'] ?? '',
                      matchPercentage: career['matchPercentage'] ?? 0,
                      salary: career['salary'] ?? 'N/A',
                      growth: career['growth'] ?? 'N/A',
                      color: color,
                      icon: icon,
                    ),
                    if (index < _careerRecommendations.length - 1)
                      const SizedBox(width: 12),
                  ],
                );
              },
            ),
          )
        else
          SizedBox(
            height: 240,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _trendingCareerSpotlights.length,
              itemBuilder: (context, index) {
                final spotlight = _trendingCareerSpotlights[index];

                return Row(
                  children: [
                    _buildTrendingSpotlightTile(
                      title: spotlight['title'] as String,
                      subtitle: spotlight['subtitle'] as String,
                      salary: spotlight['salary'] as String,
                      growth: spotlight['growth'] as String,
                      spotlight: spotlight['spotlight'] as String,
                      color: spotlight['color'] as Color,
                      icon: spotlight['icon'] as IconData,
                    ),
                    if (index < _trendingCareerSpotlights.length - 1)
                      const SizedBox(width: 12),
                  ],
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildCareerTile({
    required String title,
    required String subtitle,
    required int matchPercentage,
    required String salary,
    required String growth,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      width: 280,
      margin: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {},
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icon, color: color, size: 28),
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1F2937),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF6B7280),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _buildInfoChip(
                      icon: Icons.attach_money_rounded,
                      text: salary,
                      color: color,
                    ),
                    const SizedBox(width: 8),
                    _buildInfoChip(
                      icon: Icons.trending_up_rounded,
                      text: growth,
                      color: color,
                    ),
                  ],
                ),
                const Spacer(),
                Center(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 50,
                        height: 50,
                        child: CircularProgressIndicator(
                          value: matchPercentage / 100,
                          strokeWidth: 4,
                          backgroundColor: color.withOpacity(0.1),
                          valueColor: AlwaysStoppedAnimation<Color>(color),
                        ),
                      ),
                      Text(
                        '$matchPercentage%',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: color,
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
    );
  }

  Widget _buildTrendingSpotlightTile({
    required String title,
    required String subtitle,
    required String salary,
    required String growth,
    required String spotlight,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      width: 280,
      margin: const EdgeInsets.only(right: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => setState(() => _selectedIndex = 1),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icon, color: color, size: 24),
                ),
                const SizedBox(height: 10),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1F2937),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF6B7280),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    _buildInfoChip(
                      icon: Icons.attach_money_rounded,
                      text: salary,
                      color: color,
                    ),
                    const SizedBox(width: 8),
                    _buildInfoChip(
                      icon: Icons.trending_up_rounded,
                      text: growth,
                      color: color,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  spotlight,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF374151),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF163BB6).withOpacity(0.08),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'Take assessment for personalized matches',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF163BB6),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoChip({
    required IconData icon,
    required String text,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 11,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
