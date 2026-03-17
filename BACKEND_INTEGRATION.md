# Backend Integration Guide

This document provides a comprehensive guide on how the Flutter frontend is integrated with the Node.js/Express backend API.

## Table of Contents
1. [Architecture Overview](#architecture-overview)
2. [Backend API Endpoints](#backend-api-endpoints)
3. [Frontend Integration](#frontend-integration)
4. [Using the Backend Provider](#using-the-backend-provider)
5. [Authentication Flow](#authentication-flow)
6. [Examples](#examples)
7. [Configuration](#configuration)
8. [Troubleshooting](#troubleshooting)

---

## Architecture Overview

The application uses a **Client-Server Architecture**:

```
┌─────────────────────────┐
│   Flutter Frontend      │
│  (Android/iOS/Web)      │
│                         │
│  ┌─────────────────┐   │
│  │ Firebase Auth   │   │
│  └────────┬────────┘   │
│           │            │
│           ▼            │
│  ┌─────────────────┐   │
│  │ BackendProvider │   │
│  │ (State Mgmt)    │   │
│  └────────┬────────┘   │
│           │            │
│           ▼            │
│  ┌─────────────────┐   │
│  │BackendService   │   │
│  │(HTTP Requests)  │   │
│  └────────┬────────┘   │
└───────────┼────────────┘
            │
            ▼ (HTTP/REST)
┌─────────────────────────┐
│  Node.js/Express Backend│
│  (http://localhost:5000)│
│                         │
│  ┌─────────────────┐   │
│  │ Auth Routes     │   │
│  │ User Routes     │   │
│  │ Preference Rts  │   │
│  │ Recommend Rts   │   │
│  └────────┬────────┘   │
│           │            │
│           ▼            │
│  ┌─────────────────┐   │
│  │ Firebase/Store  │   │
│  │ (Data Layer)    │   │
│  └─────────────────┘   │
└─────────────────────────┘
```

### Key Components

1. **Firebase Authentication**: Handles user login/signup with Firebase
2. **BackendService**: Low-level HTTP client for API communication
3. **BackendProvider**: State management for backend data (using Provider pattern)
4. **Backend API**: Express.js REST API with protected endpoints

---

## Backend API Endpoints

### Base URL
- **Local Development**: `http://10.0.2.2:5000/api` (Android Emulator)
- **Production**: `http://your-server.com:5000/api`

### Authentication Routes (`/api/auth`)

#### Verify Token
- **Endpoint**: `POST /api/auth/verify-token`
- **Authentication**: ✅ Required (Bearer Token)
- **Description**: Verify Firebase ID token and sync user session
- **Request Headers**:
  ```
  Authorization: Bearer {firebase_id_token}
  Content-Type: application/json
  ```
- **Response**:
  ```json
  {
    "success": true,
    "uid": "user-uid",
    "email": "user@example.com"
  }
  ```

### User Routes (`/api`)

#### Create User
- **Endpoint**: `POST /api/create-user`
- **Authentication**: ✅ Required (Bearer Token)
- **Description**: Create user profile on backend after Firebase signup
- **Request Body**: None (uses authenticated user info)
- **Response**:
  ```json
  {
    "message": "User created or exists"
  }
  ```

#### Get User Profile
- **Endpoint**: `GET /api/user`
- **Authentication**: ✅ Required (Bearer Token)
- **Description**: Fetch current user's profile
- **Response**:
  ```json
  {
    "uid": "user-uid",
    "email": "user@example.com",
    "name": "John Doe",
    "education": "Bachelor's",
    "createdAt": "2024-01-15T10:30:00Z",
    "updatedAt": "2024-01-15T10:30:00Z"
  }
  ```

#### Update User Profile
- **Endpoint**: `PUT /api/user`
- **Authentication**: ✅ Required (Bearer Token)
- **Description**: Update user profile information
- **Request Body**:
  ```json
  {
    "name": "Jane Doe",
    "education": "Master's"
  }
  ```
- **Response**:
  ```json
  {
    "message": "Profile updated"
  }
  ```

### Preferences Routes (`/api`)

#### Save Preferences
- **Endpoint**: `POST /api/preferences`
- **Authentication**: ✅ Required (Bearer Token)
- **Description**: Save user skills and interests
- **Request Body**:
  ```json
  {
    "skills": ["JavaScript", "React", "Node.js"],
    "interests": ["Web Development", "AI"]
  }
  ```
- **Response**:
  ```json
  {
    "message": "Preferences saved successfully"
  }
  ```

#### Get Preferences
- **Endpoint**: `GET /api/preferences`
- **Authentication**: ✅ Required (Bearer Token)
- **Description**: Fetch user's saved preferences
- **Response**:
  ```json
  {
    "skills": ["JavaScript", "React", "Node.js"],
    "interests": ["Web Development", "AI"],
    "updatedAt": "2024-01-15T10:30:00Z"
  }
  ```

### Recommendations Routes (`/api`)

#### Get Recommendations
- **Endpoint**: `GET /api/recommendations`
- **Authentication**: ✅ Required (Bearer Token)
- **Rate Limit**: 10 requests per minute per IP
- **Description**: Get AI-generated career recommendations based on skills and interests
- **Response**:
  ```json
  {
    "source": "cache",
    "results": [
      {
        "id": "career-1",
        "title": "Software Engineer",
        "field": "Technology",
        "score": 95
      },
      {
        "id": "career-2",
        "title": "Full Stack Developer",
        "field": "Technology",
        "score": 90
      }
    ]
  }
  ```

---

## Frontend Integration

### 1. BackendService (Low-level HTTP Client)
Located in: `lib/services/backend_service.dart`

**Purpose**: Handles raw HTTP communication with the backend

**Key Methods**:
```dart
// User operations
static Future<void> createUserOnBackend()
static Future<Map<String, dynamic>> getUserProfile()
static Future<void> updateUserProfile(Map<String, dynamic> changes)

// Preferences operations
static Future<void> savePreferences(List<String> skills, List<String> interests)
static Future<Map<String, dynamic>> getPreferences()

// Recommendations
static Future<Map<String, dynamic>> getRecommendations()
```

### 2. BackendProvider (State Management)
Located in: `lib/providers/backend_provider.dart`

**Purpose**: Manages app state for backend data with loading, error, and success states

**Key Classes**:
```dart
// Data models
class UserProfile { ... }
class UserPreferences { ... }
class CareerRecommendation { ... }
class RecommendationResult { ... }

// State management
class BackendProvider extends ChangeNotifier { ... }
```

**Key Methods**:
```dart
// User operations
Future<void> createUserProfile()
Future<void> fetchUserProfile()
Future<void> updateUserProfile({String? name, String? education})

// Preferences
Future<void> fetchPreferences()
Future<void> savePreferences({required List<String> skills, required List<String> interests})

// Recommendations
Future<void> fetchRecommendations()

// Utilities
void clearAll()
void clearUserData()
void clearPreferences()
void clearRecommendations()
```

---

## Using the Backend Provider

### Setup
The `BackendProvider` is already registered in `lib/main.dart`:

```dart
MultiProvider(
  providers: [
    ChangeNotifierProvider(create: (_) => AppSettingsProvider()),
    ChangeNotifierProvider(create: (_) => BackendProvider()),
  ],
  child: ...
)
```

### Basic Usage Pattern

```dart
import 'package:provider/provider.dart';
import 'package:career_app/providers/backend_provider.dart';

// In your widget
@override
Widget build(BuildContext context) {
  return Consumer<BackendProvider>(
    builder: (context, backendProvider, child) {
      // Access state
      if (backendProvider.isUserLoading) {
        return const CircularProgressIndicator();
      }
      
      if (backendProvider.userHasError) {
        return Text('Error: ${backendProvider.userError}');
      }
      
      final userProfile = backendProvider.userProfile;
      return Text('Welcome ${userProfile?.name ?? 'User'}');
    },
  );
}
```

### Calling Operations

```dart
// Get provider reference
final backendProvider = Provider.of<BackendProvider>(context, listen: false);

// Fetch user profile
await backendProvider.fetchUserProfile();

// Update user profile
await backendProvider.updateUserProfile(
  name: 'Jane Doe',
  education: 'Master\'s',
);

// Save preferences
await backendProvider.savePreferences(
  skills: ['JavaScript', 'React'],
  interests: ['Web Dev', 'AI'],
);

// Fetch preferences
await backendProvider.fetchPreferences();

// Get recommendations
await backendProvider.fetchRecommendations();
```

---

## Authentication Flow

```
1. User enters credentials
   ↓
2. Firebase Authentication (FirebaseAuth)
   - Creates user or signs in
   - Returns Firebase ID Token
   ↓
3. Backend Provider creates user
   - Calls BackendService.createUserOnBackend()
   - Sends Firebase token to backend
   ↓
4. Backend verifies token
   - Uses Firebase Admin SDK
   - Creates user record in Firestore
   ↓
5. User logged in successfully
   - Stored in Firebase Auth
   - Backend profile created
   - Ready to use app
```

### Implementation in Login/Signup Screens

```dart
// In login_screen.dart
await FirebaseAuth.instance.signInWithEmailAndPassword(
  email: email,
  password: password,
);

// Create user profile on backend
final backendProvider = Provider.of<BackendProvider>(context, listen: false);
await backendProvider.createUserProfile();

// Navigate to home
Navigator.pushReplacementNamed(context, '/home');
```

---

## Examples

### Example 1: Fetch and Display User Profile

```dart
class ProfileScreen extends StatefulWidget {
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  void initState() {
    super.initState();
    // Fetch profile when screen loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<BackendProvider>(context, listen: false)
          .fetchUserProfile();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<BackendProvider>(
      builder: (context, backendProvider, _) {
        if (backendProvider.isUserLoading) {
          return const CircularProgressIndicator();
        }

        if (backendProvider.userHasError) {
          return ErrorWidget(
            message: backendProvider.userError ?? 'Unknown error',
          );
        }

        final profile = backendProvider.userProfile;
        return Column(
          children: [
            Text('Name: ${profile?.name ?? 'N/A'}'),
            Text('Email: ${profile?.email ?? 'N/A'}'),
            Text('Education: ${profile?.education ?? 'N/A'}'),
          ],
        );
      },
    );
  }
}
```

### Example 2: Save Preferences and Get Recommendations

```dart
class AssessmentScreen extends StatefulWidget {
  @override
  State<AssessmentScreen> createState() => _AssessmentScreenState();
}

class _AssessmentScreenState extends State<AssessmentScreen> {
  future<void> _submitAssessment(List<String> skills, List<String> interests) async {
    final backendProvider = 
        Provider.of<BackendProvider>(context, listen: false);

    // Save preferences
    await backendProvider.savePreferences(
      skills: skills,
      interests: interests,
    );

    // Get recommendations
    await backendProvider.fetchRecommendations();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Preferences saved!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<BackendProvider>(
      builder: (context, backendProvider, _) {
        return Column(
          children: [
            // Preferences saving
            ElevatedButton(
              onPressed: () => _submitAssessment([...], [...]),
              child: backendProvider.isPreferencesLoading
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(),
                    )
                  : const Text('Save Preferences'),
            ),
            const SizedBox(height: 20),
            // Display recommendations
            if (backendProvider.recommendations != null)
              ListView.builder(
                itemCount: backendProvider.recommendations!.results.length,
                itemBuilder: (context, index) {
                  final rec = backendProvider.recommendations!.results[index];
                  return ListTile(
                    title: Text(rec.title),
                    subtitle: Text('${rec.field} - Score: ${rec.score.toStringAsFixed(1)}'),
                  );
                },
              )
            else
              const Text('No recommendations yet'),
          ],
        );
      },
    );
  }
}
```

### Example 3: Update User Profile

```dart
Future<void> updateProfile(String name, String education) async {
  final backendProvider = 
      Provider.of<BackendProvider>(context, listen: false);

  try {
    await backendProvider.updateUserProfile(
      name: name,
      education: education,
    );

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile updated successfully')),
    );
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Error: $e')),
    );
  }
}
```

---

## Configuration

### Environment Setup

#### Backend (.env file)
Located at `Backend/.env`

```env
# Server Configuration
PORT=5000
NODE_ENV=development

# CORS Configuration
ALLOWED_ORIGINS=http://10.0.2.2:5000,http://localhost:3000

# Rate Limiting
RATE_WINDOW_MS=60000
RATE_MAX=100

# Recommendations Cache TTL (24 hours)
REC_TTL_SECONDS=86400
```

#### Frontend Configuration
Located in `lib/services/backend_service.dart`

```dart
class BackendService {
  static const String baseUrl = "http://10.0.2.2:5000/api";
  // For device: Change to your machine's IP
  // static const String baseUrl = "http://192.168.x.x:5000/api";
}
```

### Running Locally

#### Backend
```bash
cd Backend
npm install
node server.js
# Server runs on http://localhost:5000
```

#### Flutter
```bash
cd Flutter
flutter pub get
flutter run
# For emulator: Uses http://10.0.2.2:5000
```

### Connecting Physical Device

1. Get your machine's IP address:
   ```bash
   # Windows PowerShell
   ipconfig
   # Look for IPv4 Address (e.g., 192.168.1.100)
   ```

2. Update `baseUrl` in `backend_service.dart`:
   ```dart
   static const String baseUrl = "http://192.168.1.100:5000/api";
   ```

3. Ensure both devices are on the same network

---

## Troubleshooting

### Issue: CORS Error

**Error**: `Access to XMLHttpRequest at 'http://10.0.2.2:5000/api/...' has been blocked by CORS policy`

**Solution**:
1. Check backend is running: `http://localhost:5000/api/health`
2. Verify `ALLOWED_ORIGINS` in `.env` includes your client
3. Restart backend after updating `.env`

### Issue: 401 Unauthorized

**Error**: `401 Unauthorized` when calling API

**Solution**:
1. Ensure user is logged in with Firebase
2. Check Firebase ID token is valid
3. Verify serviceAccountKey.json is in `Backend/config/`
4. Check token expiration (tokens expire after 1 hour)

### Issue: Network Connection Failed

**Error**: `Network error. Check your connection.` or `Cannot reach server`

**Solution**:
1. For emulator: Verify using `http://10.0.2.2:5000` (not localhost)
2. Check backend is running: `http://localhost:5000/api/health`
3. For physical device: Use actual IP instead of 10.0.2.2
4. Check firewall allows port 5000
5. Verify both client and backend are on same network

### Issue: State Not Updating

**Error**: UI doesn't update when BackendProvider data changes

**Solution**:
1. Use `Consumer<BackendProvider>` to rebuild on changes
2. Avoid using `listen: false` if you need reactive updates
3. Check `notifyListeners()` is called in provider methods
4. Verify `Provider.of()` usage:
   ```dart
   // ✅ Correct - rebuilds on change
   Consumer<BackendProvider>(
     builder: (context, provider, _) => ...
   )

   // ✅ Correct - one-time access
   Provider.of<BackendProvider>(context, listen: false)

   // ❌ Wrong - won't rebuild
   Provider.of<BackendProvider>(context, listen: true)
     .fetchUserProfile()
   ```

### Issue: Lost Backend Connection After Sign Out

**Error**: App crashes or shows unexpected errors after sign out

**Solution**:
1. Clear backend state when user signs out:
   ```dart
   await FirebaseAuth.instance.signOut();
   Provider.of<BackendProvider>(context, listen: false).clearAll();
   Navigator.pushReplacementNamed(context, '/login');
   ```

---

## API Response Formats

### Success Response
```json
{
  "success": true,
  "message": "Operation successful",
  "data": { ... }
}
```

### Error Response
```json
{
  "success": false,
  "message": "Error description"
}
```

### Status Codes
- `200` - OK
- `201` - Created
- `400` - Bad Request
- `401` - Unauthorized
- `429` - Rate Limited
- `500` - Server Error

---

## Performance Tips

1. **Cache Data**: Use BackendProvider's cached data to avoid unnecessary API calls
2. **Rate Limiting**: Recommendations endpoint limited to 10 req/min
3. **Pagination**: Consider implementing pagination for large data sets
4. **Error Handling**: Always display errors to users clearly
5. **Loading States**: Show loading indicators during operations

---

## Security Notes

✅ **What's Protected**:
- All endpoints require Firebase ID token
- Token verified server-side using Firebase Admin SDK
- User can only access their own data
- Rate limiting prevents abuse

⚠️ **Best Practices**:
- Never expose Firebase config in logs
- Use environment variables for sensitive data
- Validate all user inputs server-side
- Keep tokens secure in app storage

---

## Need Help?

- Test health endpoint: `http://localhost:5000/api/health`
- Check backend logs for errors
- Verify Firebase credentials are correct
- Review [Backend README](./Backend) for server setup
- Review [Flutter README](./Flutter) for app setup

Happy coding! 🚀
