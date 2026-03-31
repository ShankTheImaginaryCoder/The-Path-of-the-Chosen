# Running Backend & Flutter App Together

A step-by-step guide to run both the Node.js backend and Flutter app simultaneously.

## Prerequisites

Ensure you have installed:
- ✅ **Node.js** (v14+) - [Download](https://nodejs.org/)
- ✅ **Flutter SDK** (v3.7+) - [Download](https://flutter.dev/docs/get-started/install)
- ✅ **Android SDK** or **iOS SDK** or **Web SDK**
- ✅ **Firebase Project** with credentials
- ✅ **serviceAccountKey.json** in `Backend/config/`

## Quick Start (Recommended: Using 2 Terminals)

### Terminal 1: Start Backend

```bash
# Navigate to backend folder
cd Backend

# Install dependencies (first time only)
npm install

# Start the server
node server.js
```

**Expected Output:**
```
🔥 SERVER.JS LOADED 🔥
🚀 Server running on port 5000
💓 Server heartbeat...
```

✅ **Backend is ready**: `http://localhost:5000/api`

---

### Terminal 2: Start Flutter App

```bash
# Navigate to flutter folder (new terminal)
cd Flutter

# Get dependencies
flutter pub get

# Run on Android Emulator
flutter run

# OR for iOS Simulator (macOS only)
# flutter run -d all

# OR for Web
# flutter run -d chrome
```

**Expected Output:**
```
Running "flutter pub get" in Flutter...
Launching lib/main.dart on Android Emulator in debug mode...
✓ Built build/app/outputs/flutter-app.apk
✓ Installed build/app/outputs/app.apk
✓ App started on Android Emulator
```

✅ **App is running** and connected to backend

---

## Full Setup & Run (Detailed Steps)

### Step 1: Verify Prerequisites

#### Check Node.js
```bash
node --version
npm --version
# Expected: v14.0.0 or higher
```

#### Check Flutter
```bash
flutter --version
flutter doctor
# Expected: All checks should pass (except maybe some optional ones)
```

#### Android Emulator (if using Android)
```bash
# Start Android Emulator
emulator -avd YourAVDName
# OR use Android Studio > Device Manager
```

---

### Step 2: Setup Backend

#### 2.1 Install Backend Dependencies
```bash
cd Backend
npm install
```

Dependencies installed:
- `express` - Web framework
- `firebase-admin` - Firebase SDK
- `cors` - Cross-origin requests
- `helmet` - Security
- `express-rate-limit` - Rate limiting
- `dotenv` - Environment variables

#### 2.2 Configure Environment Variables

Verify `.env` file exists in `Backend/` with:

```env
PORT=5000
NODE_ENV=development
ALLOWED_ORIGINS=http://10.0.2.2:5000,http://localhost:3000,http://127.0.0.1:3000
RATE_WINDOW_MS=60000
RATE_MAX=100
REC_TTL_SECONDS=86400
```

#### 2.3 Verify Firebase Configuration

Ensure `Backend/config/serviceAccountKey.json` exists:
```bash
# Check if file exists
ls Backend/config/serviceAccountKey.json

# Should see: serviceAccountKey.json
```

✅ File should have your Firebase credentials

#### 2.4 Start Backend Server

```bash
# In Backend folder
node server.js
```

Watch for:
```
🔥 SERVER.JS LOADED 🔥
🚀 Server running on port 5000
💓 Server heartbeat...
```

#### 2.5 Test Backend Health

In a new terminal:
```bash
curl http://localhost:5000/api/health
```

Expected response:
```json
{"status":"ok"}
```

---

### Step 3: Setup Flutter App

#### 3.1 Get Dependencies
```bash
cd Flutter
flutter pub get
```

#### 3.2 Verify Firebase Setup

Check `Flutter/lib/firebase_options.dart` is properly configured with your Firebase project credentials.

#### 3.3 Start Device/Emulator

**For Android Emulator:**
```bash
# Start emulator (or use Android Studio)
emulator -avd YourAVDName

# Verify emulator is ready
adb devices
# Should show: emulator-5554 device
```

**For iOS Simulator (macOS):**
```bash
open -a Simulator
```

**For Web:**
```bash
# No need to start anything, Flutter will launch it
```

#### 3.4 Run Flutter App
```bash
# In Flutter folder
flutter run

# It will ask which device, select one:
# [1] Android Emulator / emulator-5554
# [2] iPhone Simulator / ios
# [3] Chrome (web)
```

**First run takes longer** (1-3 minutes) as it compiles.

After successful run:
```
✓ Built build/app/outputs/flutter-app.apk
✓ Installed build/app/outputs/app.apk
✓ App started
```

---

## Monitoring Both Services

### Check Backend Health
```bash
# In any new terminal
curl http://localhost:5000/api/health
```

### Check Flutter Logs
```bash
# Terminal running flutter automatically shows logs
# Look for keywords: "Creating app package", "Launching", "[✓] Widget built"
```

### Check Backend Logs
```bash
# Terminal running Node shows:
# 💓 Server heartbeat...  (every 30 seconds)
# Request logs when app makes API calls
```

---

## Network Configuration

### For Android Emulator

The emulator can reach your host machine via `10.0.2.2:5000`

**Already configured in**: `Flutter/lib/services/backend_service.dart`
```dart
static const String baseUrl = "http://10.0.2.2:5000/api";
```

✅ No changes needed!

### For Physical Android Device

Replace with your machine's IP:

1. Get your IP address:
   ```bash
   # Windows PowerShell
   ipconfig
   # Look for: IPv4 Address (e.g., 192.168.1.100)
   
   # macOS/Linux
   ifconfig
   ```

2. Update `Flutter/lib/services/backend_service.dart`:
   ```dart
   static const String baseUrl = "http://192.168.1.100:5000/api";
   ```

3. Ensure:
   - Device and backend machine on same network
   - Firewall allows port 5000 (Windows: Add exception)
   - Backend not bound to localhost only

### For iOS Simulator

Uses `localhost` directly - **no changes needed**

```dart
// iOS can reach backend on host machine
static const String baseUrl = "http://localhost:5000/api";
```

### For Web

Uses `localhost` or deployed URL - **no changes needed**

```dart
// Web development
static const String baseUrl = "http://localhost:5000/api";

// Production
static const String baseUrl = "https://api.yourserver.com/api";
```

---

## Complete Workflow (Visual)

### Terminal 1: Backend
```
$ cd Backend
$ npm install
$ node server.js

🔥 SERVER.JS LOADED 🔥
🚀 Server running on port 5000
💓 Server heartbeat...
💓 Server heartbeat...
```

### Terminal 2: Flutter
```
$ cd Flutter
$ flutter pub get
$ flutter run

Launching lib/main.dart on Android Emulator...
✓ Built build/app/outputs/flutter-app.apk
✓ Installed build/app/outputs/app.apk
✓ Connected
Launching the application on emulator-5554...
✓ Done
Application finished run.
```

### Terminal 3 (Optional): Monitoring
```
$ curl http://localhost:5000/api/health
{"status":"ok"}

$ cd Backend && npm test
# Running tests...
```

---

## Testing the Integration

Once both are running:

### Test 1: Splash Screen
- App should show splash screen for 4 seconds
- Transitions to login screen

### Test 2: Firebase Login
1. Go to signup screen
2. Create account with email/password
3. Account created in Firebase
4. Automatically creates user profile on backend
5. Navigates to home screen

### Test 3: Backend API
```bash
# In new terminal, replace TOKEN with real Firebase token
curl -H "Authorization: Bearer TOKEN" \
  http://localhost:5000/api/user
```

Expected response:
```json
{
  "uid": "user-uid",
  "email": "user@example.com",
  "name": "",
  "education": "",
  "createdAt": "2024-03-14T...",
  "updatedAt": "2024-03-14T..."
}
```

---

## Common Issues & Solutions

### Issue: "Connection refused" on port 5000

```
Error: connect ECONNREFUSED 127.0.0.1:5000
```

**Solution:**
```bash
# Make sure backend is running in Terminal 1
# Check if process is listening
netstat -ano | findstr :5000  # Windows
lsof -i :5000                  # macOS/Linux

# If port is busy, kill it
taskkill /PID <PID> /F         # Windows
kill -9 <PID>                  # macOS/Linux

# Then restart backend
node Backend/server.js
```

---

### Issue: "No devices found" when running flutter run

```
No supported devices connected.
```

**Solution:**
```bash
# Check if emulator is running
adb devices

# If not, start it
emulator -avd YourAVDName &

# Or use Android Studio Device Manager
```

---

### Issue: CORS Error in Flutter App

```
Access to XMLHttpRequest blocked by CORS policy
```

**Solution:**
1. Verify backend is running: `curl http://localhost:5000/api/health`
2. Check `.env` has correct ALLOWED_ORIGINS
3. Ensure Flutter is using correct base URL (10.0.2.2 for emulator)
4. Restart backend after changing `.env`

---

### Issue: Firebase Authentication Fails

```
Error: Failed to verify ID token
```

**Solution:**
1. Verify `serviceAccountKey.json` exists in `Backend/config/`
2. Check Firebase project ID matches in both files
3. Ensure Firebase is initialized in main.dart
4. Check internet connection on device

---

### Issue: Emulator Very Slow

```bash
# Run emulator with GPU acceleration
emulator -avd YourAVDName -gpu on

# Or check if you need to increase RAM
# Android Studio > Device Manager > Edit > Advanced Settings > RAM
```

---

## Development Workflow

### During Development

1. **Backend changes**:
   ```bash
   # Press Ctrl+C in Terminal 1
   # Make changes
   node server.js  # Restart
   ```

2. **Frontend changes**:
   ```bash
   # Hot reload works automatically
   # Press 'r' in Terminal 2 to hot reload
   # Press 'R' for full restart
   ```

3. **Full reset**:
   ```bash
   # Terminal 1: Ctrl+C
   # Terminal 2: Ctrl+C
   flutter clean
   node Backend/server.js
   flutter run
   ```

---

### Debugging

#### Backend Logs
```bash
# Add logging to server.js
console.log('DEBUG:', variableName);
// Output shows in Terminal 1
```

#### Flutter Logs
```bash
# Logs show automatically in Terminal 2
// Use print() or debugPrint()
debugPrint('Hello from Flutter');
```

#### Network Requests
```bash
# Monitor HTTP traffic
# Terminal 1 shows incoming requests
// App requests show in logs
```

---

## Performance Tips

1. **Close unnecessary apps** - More RAM for backend & emulator
2. **Backend**: Node is lightweight, usually fine even on slow machines
3. **Emulator**: Use `-gpu on` flag for better performance
4. **Hot reload**: Much faster than full rebuild (use 'r')
5. **Profile mode**: `flutter run --profile` for performance testing

---

## Architecture Diagram

```
┌─────────────────────────────────────────────┐
│         Your Machine                         │
│                                              │
│  ┌──────────────────┐  ┌──────────────────┐ │
│  │  Terminal 1      │  │   Terminal 2     │ │
│  │  (Backend)       │  │   (Frontend)     │ │
│  │                  │  │                  │ │
│  │ node server.js   │  │ flutter run      │ │
│  │ :5000            │  │ :emulator        │ │
│  └────────┬─────────┘  └────────┬─────────┘ │
│           │ HTTP/REST           │           │
│           └───────────┬──────────┘           │
│                       │                      │
│              [Backend ←→ App]               │
│                       │                      │
│  ┌────────────────────▼──────────────────┐ │
│  │   Firebase (Cloud)                    │ │
│  │   - Authentication                    │ │
│  │   - Firestore Database                │ │
│  └───────────────────────────────────────┘ │
└─────────────────────────────────────────────┘
```

---

## Quick Command Reference

```bash
# Backend
cd Backend && npm install && node server.js    # Full setup + start
node Backend/server.js                         # Just start
curl http://localhost:5000/api/health          # Health check

# Frontend
cd Flutter && flutter pub get && flutter run   # Full setup + start
flutter run                                    # Just start
flutter clean && flutter run                   # Full rebuild

# Verification
netstat -ano | findstr :5000                   # Check port 5000 (Windows)
lsof -i :5000                                  # Check port 5000 (Mac/Linux)
adb devices                                    # List Android devices
```

---

## Success Checklist

- [ ] Backend running on `http://localhost:5000`
- [ ] Health check returns `{"status":"ok"}`
- [ ] Flutter app is open in emulator/device
- [ ] Can navigate screens without errors
- [ ] Firebase login works
- [ ] Backend receives user creation request
- [ ] No CORS errors in console
- [ ] Logs show request/response activity

## Next Steps

1. ✅ Both running? Great!
2. 📱 Test login/signup workflow
3. 📊 Check preferences and recommendations
4. 🐛 Debug any issues using provided tools
5. 📚 Refer to [BACKEND_INTEGRATION.md](./BACKEND_INTEGRATION.md) for detailed API docs

---

## Need Help?

- 📖 Full integration guide: `BACKEND_INTEGRATION.md`
- 🔍 Quick reference: `QUICK_REFERENCE.md`
- 🐛 Troubleshooting section above
- 📝 Check terminal output for error messages
- 🔗 Verify connections: `curl http://localhost:5000/api/health`

Happy coding! 🚀
