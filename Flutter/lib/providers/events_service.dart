import 'dart:convert';
import 'package:http/http.dart' as http;

class EventService {
  static const String apiKey =
      "99e253e30b16b6cdae2c9b837c7db007f6c86352ec77dbfb8d76c240281ae39f";

  static Future<List<Map<String, dynamic>>> fetchEvents(
    double lat,
    double lng, {
    String zoom = "10z",
  }) async {
    final url = Uri.https(
      'serpapi.com',
      '/search.json',
      {
        'q': 'upcoming career events india',
        'engine': 'google_events',
        'hl': 'en',
        'gl': 'in',
        'api_key': apiKey,
      },
    );

    final response = await http.get(url);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      List events = data["events_results"] ?? [];

      List<Map<String, dynamic>> parsedEvents = events.map<Map<String, dynamic>>((event) {
        final rawAddress = event["address"];
        String venue = "Venue TBA";

        if (rawAddress is List && rawAddress.isNotEmpty) {
          venue = rawAddress.whereType<String>().join(', ');
        } else if (rawAddress is String && rawAddress.isNotEmpty) {
          venue = rawAddress;
        } else if (event["venue"] is String &&
            (event["venue"] as String).isNotEmpty) {
          venue = event["venue"] as String;
        }

        final rawDate = (event["date"]?["start_date"] ?? "").toString();
        final rawTime = (event["date"]?["when"] ?? "").toString();

        final normalizedDate = _englishOrFallback(
          rawDate,
          fallback: "Date to be announced",
        );
        final normalizedTime = _englishOrFallback(
          rawTime,
          fallback: "Time to be announced",
        );
        final normalizedVenue = _englishOrFallback(
          venue,
          fallback: "Venue details available soon",
        );

        return {
          "title": event["title"] ?? "No Title",
          "date": normalizedDate,
          "time": normalizedTime,
          "venue": normalizedVenue,
          "type": "Event",
        };
      }).toList();

      final now = DateTime.now();

      // Filter out events that have already passed
      parsedEvents.removeWhere((event) {
        final dateStr = (event['date'] as String).toLowerCase();
        final months = {
          'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'may': 5, 'jun': 6,
          'jul': 7, 'aug': 8, 'sep': 9, 'oct': 10, 'nov': 11, 'dec': 12
        };

        int eventMonth = 0;
        for (final entry in months.entries) {
          if (dateStr.contains(entry.key)) {
            eventMonth = entry.value;
            break;
          }
        }

        if (eventMonth != 0) {
          int monthDiff = eventMonth - now.month;
          if (monthDiff < 0) monthDiff += 12; 

          // If the difference is extremely large (e.g. 9-11 months), 
          // it's highly likely a past event from 1-3 months ago, not an event a year away.
          if (monthDiff > 9) return true;

          // If it's the current month, check if the day has already passed
          if (monthDiff == 0) {
            final digits = RegExp(r'\d+').firstMatch(dateStr);
            if (digits != null) {
              int eventDay = int.tryParse(digits.group(0) ?? '0') ?? 0;
              // Provide a 1-day grace period
              if (eventDay != 0 && eventDay < now.day - 1) {
                return true; 
              }
            }
          }
        }
        return false;
      });

      parsedEvents.sort((a, b) {
        final dateA = (a['date'] as String).toLowerCase();
        final dateB = (b['date'] as String).toLowerCase();
        
        final months = {
          'jan': 1, 'feb': 2, 'mar': 3, 'apr': 4, 'may': 5, 'jun': 6,
          'jul': 7, 'aug': 8, 'sep': 9, 'oct': 10, 'nov': 11, 'dec': 12
        };

        int getScore(String dateStr) {
           int m = 13; 
           int d = 32; 
           for (final entry in months.entries) {
             if (dateStr.contains(entry.key)) {
               m = entry.value;
               // Adjust month to be relative to current month so upcoming year wraps properly
               if (m < now.month) m += 12;
               break;
             }
           }
           final digits = RegExp(r'\d+').firstMatch(dateStr);
           if (digits != null) {
              d = int.tryParse(digits.group(0) ?? '32') ?? 32;
           }
           return (m * 100) + d;
        }

        return getScore(dateA).compareTo(getScore(dateB));
      });

      return parsedEvents;
    } else {
      throw Exception("Failed to load events");
    }
  }

  static String _englishOrFallback(String value, {required String fallback}) {
    final trimmed = value.trim();
    if (trimmed.isEmpty || trimmed == 'N/A') return fallback;

    // Keep values that already look English/Latin (letters or digits).
    if (RegExp(r'[A-Za-z0-9]').hasMatch(trimmed)) {
      return trimmed;
    }

    return fallback;
  }
}
