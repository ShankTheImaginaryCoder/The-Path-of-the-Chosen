# Quick Reference: Backend Integration

A quick cheat sheet for developers integrating frontend with backend.

## Start the Backend

```bash
cd Backend
npm install  # first time only
node server.js
# Runs on http://localhost:5000
```

## Test Backend Health

```bash
curl http://localhost:5000/api/health
# Expected: { "status": "ok" }
```

## Common Provider Patterns

### Pattern 1: Fetch Data on Widget Load
```dart
@override
void initState() {
  super.initState();
  WidgetsBinding.instance.addPostFrameCallback((_) {
    Provider.of<BackendProvider>(context, listen: false)
      .fetchUserProfile();
  });
}
```

### Pattern 2: Display Data with Loading State
```dart
Consumer<BackendProvider>(
  builder: (context, provider, _) {
    if (provider.isUserLoading) return CircularProgressIndicator();
    if (provider.userHasError) return Text('Error: ${provider.userError}');
    return Text('Name: ${provider.userProfile?.name}');
  },
)
```

### Pattern 3: Perform Action and Show Result
```dart
onPressed: () async {
  final provider = Provider.of<BackendProvider>(context, listen: false);
  await provider.updateUserProfile(name: 'John');
  
  if (provider.userHasError) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Error: ${provider.userError}')),
    );
  } else {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Updated!')),
    );
  }
}
```

## API Endpoints Summary

| Operation | Method | Endpoint | Auth |
|-----------|--------|----------|------|
| Create User | POST | `/api/create-user` | ✓ |
| Get Profile | GET | `/api/user` | ✓ |
| Update Profile | PUT | `/api/user` | ✓ |
| Save Preferences | POST | `/api/preferences` | ✓ |
| Get Preferences | GET | `/api/preferences` | ✓ |
| Get Recommendations | GET | `/api/recommendations` | ✓ |
| Verify Token | POST | `/api/auth/verify-token` | ✓ |
| Health Check | GET | `/api/health` | ✗ |

## Provider State Properties

```dart
// Properties for user data
backendProvider.userProfile          // UserProfile?
backendProvider.isUserLoading        // bool
backendProvider.userHasError         // bool
backendProvider.userError            // String?

// Properties for preferences
backendProvider.preferences          // UserPreferences?
backendProvider.isPreferencesLoading // bool
backendProvider.preferencesHasError  // bool
backendProvider.preferencesError     // String?

// Properties for recommendations
backendProvider.recommendations      // RecommendationResult?
backendProvider.isRecommendationsLoading
backendProvider.recommendationsHasError
backendProvider.recommendationsError
```

## Provider Methods

```dart
// User operations
provider.createUserProfile()
provider.fetchUserProfile()
provider.updateUserProfile({String? name, String? education})

// Preferences
provider.fetchPreferences()
provider.savePreferences({required List<String> skills, required List<String> interests})

// Recommendations
provider.fetchRecommendations()

// Utilities
provider.clearAll()           // Clear all cached data
provider.clearUserData()      // Clear only user profile
provider.clearPreferences()   // Clear only preferences
provider.clearRecommendations() // Clear only recommendations
```

## Backend Configuration

**File**: `Backend/.env`

```env
PORT=5000
NODE_ENV=development
ALLOWED_ORIGINS=http://10.0.2.2:5000,http://localhost:3000
RATE_WINDOW_MS=60000
RATE_MAX=100
REC_TTL_SECONDS=86400
```

## Frontend Base URL

**File**: `Flutter/lib/services/backend_service.dart`

```dart
// Android Emulator
static const String baseUrl = "http://10.0.2.2:5000/api";

// Physical Device (replace with your IP)
// static const String baseUrl = "http://192.168.1.100:5000/api";
```

## Common Errors & Fixes

| Error | Cause | Fix |
|-------|-------|-----|
| CORS Error | Backend not running or wrong URL | Check backend is on `localhost:5000` |
| 401 Unauthorized | Token invalid or expired | Ensure user is logged in with Firebase |
| Network Failed | Wrong URL or device not connected | Use `10.0.2.2` for emulator, IP for device |
| State Not Updating | Using `listen: false` or not in Consumer | Use `Consumer<BackendProvider>` widget |
| Preferences Not Saved | Validation failed on backend | Check skills/interests are lists of strings |

## Getting Started Checklist

- [ ] Backend running: `node Backend/server.js`
- [ ] Health check passes: `curl http://localhost:5000/api/health`
- [ ] Firebase configured in Flutter
- [ ] `serviceAccountKey.json` in `Backend/config/`
- [ ] `.env` file in `Backend/` with correct settings
- [ ] `BackendProvider` provided in `main.dart`
- [ ] Screens importing and using provider

## Data Models Quick Reference

```dart
// User profile
class UserProfile {
  final String uid;
  final String email;
  final String? name;
  final String? education;
  final DateTime? createdAt;
  final DateTime? updatedAt;
}

// Preferences
class UserPreferences {
  final List<String> skills;
  final List<String> interests;
}

// Single recommendation
class CareerRecommendation {
  final String id;
  final String title;
  final String field;
  final double score;
}

// Full recommendation result
class RecommendationResult {
  final String source; // 'cache' or 'computed'
  final List<CareerRecommendation> results;
}
```

## Testing API Endpoints

### Create/Get User Profile
```bash
# Assuming you have a valid Firebase token
curl -H "Authorization: Bearer YOUR_TOKEN" \
  http://localhost:5000/api/user
```

### Save Preferences
```bash
curl -X POST \
  -H "Authorization: Bearer YOUR_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"skills":["JavaScript"],"interests":["Web Dev"]}' \
  http://localhost:5000/api/preferences
```

### Get Recommendations
```bash
curl -H "Authorization: Bearer YOUR_TOKEN" \
  http://localhost:5000/api/recommendations
```

## Need More Details?

See `BACKEND_INTEGRATION.md` for full documentation with examples and troubleshooting.
