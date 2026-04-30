import 'dart:async';

enum NotificationType { event, announcement, newEvent, eventReminder }

class AppNotification {
  final String id;
  final String title;
  final String message;
  final String time;
  final NotificationType type;
  final DateTime createdAt;
  final bool isRead;
  final String? route;

  const AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.time,
    required this.type,
    required this.createdAt,
    required this.isRead,
    this.route,
  });

  AppNotification copyWith({
    String? id,
    String? title,
    String? message,
    String? time,
    NotificationType? type,
    DateTime? createdAt,
    bool? isRead,
    String? route,
  }) {
    return AppNotification(
      id: id ?? this.id,
      title: title ?? this.title,
      message: message ?? this.message,
      time: time ?? this.time,
      type: type ?? this.type,
      createdAt: createdAt ?? this.createdAt,
      isRead: isRead ?? this.isRead,
      route: route ?? this.route,
    );
  }
}

class NotificationService {
  static final StreamController<int> _unreadCountController =
      StreamController<int>.broadcast();

  static final List<AppNotification> _eventNotifications = <AppNotification>[];

  static final List<AppNotification> _announcementsSeed = <AppNotification>[
    AppNotification(
      id: 'announcement-welcome',
      title: 'Welcome to Career App',
      message:
          'Explore assessments and discover the right career path for you.',
      time: 'Now',
      type: NotificationType.announcement,
      createdAt: DateTime.parse('2026-03-26T08:00:00.000'),
      isRead: false,
      route: null,
    ),
  ];

  static final Set<String> _readAnnouncementIds = <String>{};

  static Stream<int> unreadCountStream() {
    Future.microtask(_emitUnreadCount);
    return _unreadCountController.stream.distinct();
  }

  static Future<List<AppNotification>> fetchUserNotifications() async {
    return List<AppNotification>.from(_eventNotifications)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  static Future<List<AppNotification>> fetchAnnouncementsWithReadState() async {
    return _announcementsSeed
        .map((n) => n.copyWith(isRead: _readAnnouncementIds.contains(n.id)))
        .toList(growable: false);
  }

  static Future<void> markAllAsRead() async {
    for (var i = 0; i < _eventNotifications.length; i++) {
      _eventNotifications[i] = _eventNotifications[i].copyWith(isRead: true);
    }

    for (final n in _announcementsSeed) {
      _readAnnouncementIds.add(n.id);
    }

    _emitUnreadCount();
  }

  static Future<void> markAsRead(String id) async {
    final idx = _eventNotifications.indexWhere((n) => n.id == id);
    if (idx != -1) {
      _eventNotifications[idx] = _eventNotifications[idx].copyWith(
        isRead: true,
      );
      _emitUnreadCount();
    }
  }

  static Future<void> markAnnouncementRead(String id) async {
    _readAnnouncementIds.add(id);
    _emitUnreadCount();
  }

  static Future<void> syncEventNotifications(
    List<Map<String, dynamic>> events,
  ) async {
    final existingReadById = <String, bool>{
      for (final n in _eventNotifications) n.id: n.isRead,
    };

    final now = DateTime.now();
    final mapped = <AppNotification>[];

    for (var i = 0; i < events.length; i++) {
      final event = events[i];
      final title = (event['title'] ?? 'Career Event').toString();
      final date = (event['date'] ?? 'Date to be announced').toString();
      final time = (event['time'] ?? 'Upcoming').toString();
      final id =
          'event-${_normalize(title)}-${_normalize(date)}-${_normalize(time)}';

      NotificationType type;
      if (i == 0) {
        type = NotificationType.newEvent;
      } else if (i < 3) {
        type = NotificationType.eventReminder;
      } else {
        type = NotificationType.event;
      }

      mapped.add(
        AppNotification(
          id: id,
          title: title,
          message: 'Happening on $date',
          time: time,
          type: type,
          createdAt: now.subtract(Duration(minutes: i * 7)),
          isRead: existingReadById[id] ?? false,
          route: null,
        ),
      );
    }

    _eventNotifications
      ..clear()
      ..addAll(mapped);

    _emitUnreadCount();
  }

  static String _normalize(String value) {
    final lower = value.toLowerCase();
    final safe = lower.replaceAll(RegExp(r'[^a-z0-9]+'), '-');
    return safe.replaceAll(RegExp(r'-+'), '-').replaceAll(RegExp(r'^-|-$'), '');
  }

  static void _emitUnreadCount() {
    if (_unreadCountController.isClosed) return;
    final eventUnread = _eventNotifications.where((n) => !n.isRead).length;
    final announcementUnread =
        _announcementsSeed
            .where((n) => !_readAnnouncementIds.contains(n.id))
            .length;
    _unreadCountController.add(eventUnread + announcementUnread);
  }
}
