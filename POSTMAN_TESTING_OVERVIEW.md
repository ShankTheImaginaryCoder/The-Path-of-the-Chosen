# 📊 POSTMAN TESTING - VISUAL SUMMARY

## 🎯 What You Can Test - Complete Overview

```
┌─────────────────────────────────────────────────────────────────────┐
│                    TIER ASSESSMENT PIPELINE                         │
│                                                                       │
│  ✅ 4 SUCCESS TESTS        ❌ 5 VALIDATION TESTS       🔐 3 AUTH TESTS
│  ├─ Tier 1                 ├─ Missing field           ├─ No token
│  ├─ Tier 2                 ├─ Invalid grade           ├─ Bad token
│  ├─ Tier 3                 ├─ Bad JSON                └─ Rate limit
│  └─ Get Results            ├─ Extra fields
│                             └─ Missing grade           
│
│  🚫 3 PREREQUISITE TESTS   🧪 6+ SPECIAL TESTS
│  ├─ Tier 2 no Tier 1       ├─ Different grades
│  ├─ Tier 3 no Tier 1       ├─ ML timeout
│  └─ Tier 3 no Tier 2       ├─ ML unavailable
│                             ├─ No recommendations
│                             ├─ Data persistence
│                             └─ Grade mismatch
│
│  TOTAL: 21+ DISTINCT TEST SCENARIOS
└─────────────────────────────────────────────────────────────────────┘
```

---

## 📍 QUICK NAVIGATION

| Test Type | Count | Time | Files |
|-----------|-------|------|-------|
| **Success Paths** | 4 | 20 sec | Cheat Sheet |
| **Validation Errors** | 5 | 5 sec | Quick Ref |
| **Prerequisites** | 3 | 5 sec | Quick Ref |
| **Authentication** | 3 | 5 sec | Cheat Sheet |
| **Special Cases** | 6+ | 15 sec | Testing Guide |
| **Performance** | - | Varies | Testing Guide |

---

## 🎭 TEST EXECUTION FLOW

```
START
 │
 ├─→ SETUP (10 min)
 │   ├─ Start Backend
 │   ├─ Start ML Service
 │   ├─ Create Postman Environment
 │   └─ Get Firebase Token
 │
 ├─→ PHASE 1: SUCCESS PATH (5 min) ✅
 │   ├─ POST /tier/1 → 200
 │   ├─ POST /tier/2 → 200
 │   ├─ POST /tier/3 → 200
 │   └─ GET /recommendations → 200
 │
 ├─→ PHASE 2: VALIDATION (5 min) ❌
 │   ├─ Missing field → 400
 │   ├─ Invalid grade → 400
 │   ├─ Bad JSON → 400
 │   ├─ Extra fields → 200 (accepted)
 │   └─ Missing grade → 400
 │
 ├─→ PHASE 3: PREREQUISITES (10 min) 🚫
 │   ├─ New user: Tier 2 → 400 (TIER_1_NOT_COMPLETED)
 │   ├─ New user: Tier 3 → 400 (TIER_1_NOT_COMPLETED)
 │   ├─ Do Tier 1
 │   ├─ Delete Tier 2 from DB
 │   ├─ Try Tier 3 → 400 (TIER_2_NOT_COMPLETED)
 │   ├─ Do Tier 2
 │   └─ Try Tier 3 → 200
 │
 ├─→ PHASE 4: AUTHENTICATION (5 min) 🔐
 │   ├─ No token → 401
 │   ├─ Bad token → 401
 │   └─ Rate limit (10 requests) → 429
 │
 ├─→ PHASE 5: SPECIAL CASES (10 min) 🧪
 │   ├─ Each grade level: MIDDLE_SCHOOL, HIGH_SCHOOL, UNDERGRAD
 │   ├─ Stop ML service → 504
 │   ├─ Kill backend → Connection error
 │   ├─ No assessments yet → 404
 │   ├─ Grade mismatch → Check handling
 │   └─ Data persistence → Verify no duplicates
 │
 └─→ DONE! Total: 40 min ✨
```

---

## 📚 DOCUMENTATION FILES

```
Root of Your Project:

├─ POSTMAN_CHEAT_SHEET.md ⭐ START HERE
│  └─ Quick copy-paste commands
│  └─ Common scenarios in 5 lines each
│  └─ Status matrix
│  └─ Pro tips
│
├─ POSTMAN_QUICK_REFERENCE.md
│  └─ Success scenarios (copy-paste ready)
│  └─ Error scenarios (copy-paste ready)
│  └─ Testing execution order
│  └─ Debugging techniques
│
├─ POSTMAN_TESTING_GUIDE.md (MOST DETAILED)
│  └─ 13 scenarios with full details
│  └─ Expected responses (JSON)
│  └─ Environment setup
│  └─ Complete test collection JSON
│  └─ Testing checklist
│  └─ Performance benchmarks
│
└─ WHAT_TO_TEST_IN_POSTMAN.md
   └─ 21+ test scenarios
   └─ Complete test matrix
   └─ Execution phases
```

---

## 🎯 QUICK START (5 MINUTES)

```bash
# Terminal 1: Start Backend
cd Backend
npm start

# Terminal 2: Start ML Service  
cd ML
uvicorn app.main:app --reload --port 8000
```

Then in Postman:

```
1. Set Environment:
   baseUrl: http://localhost:5000/api
   token: YOUR_JWT_TOKEN

2. Copy from POSTMAN_CHEAT_SHEET.md:
   - TEST 1: Tier 1 Success
   - TEST 2: Tier 2 Success (after Tier 1)
   - TEST 3: Tier 3 Success (after Tier 1+2)
   - TEST 4: Get Recommendations

3. Click Send on each
   All should return 200 ✅
```

Done! You've tested the happy path in 5 minutes.

---

## 🔍 WHAT EACH TEST VERIFIES

### SUCCESS TESTS (Should return 200)
```
✅ Input validation works (accepts valid data)
✅ Tier prerequisites enforced (can do tiers in order)
✅ ML service integration works (gets recommendations)
✅ Response format is correct (has success, data, etc)
✅ Data is saved to Firestore (persisted)
✅ Response contains career paths with scores
```

### VALIDATION TESTS (Should return 400)
```
❌ Missing required fields are caught
❌ Invalid data is rejected
❌ Malformed JSON is detected
❌ Each error includes details for fixing
❌ Invalid grade levels rejected
❌ Extra fields stripped (safety)
```

### PREREQUISITE TESTS (Should return 400)
```
🚫 Can't skip from Tier 1 to Tier 3
🚫 Can't do Tier 2 without Tier 1
🚫 Can't do Tier 3 without Tier 1+2
🚫 Prevents sequence violations
🚫 Error message clearly states what's needed
```

### AUTHENTICATION TESTS (Should return 401/429)
```
🔐 No token is rejected (401)
🔐 Invalid token is rejected (401)
🔐 Rate limiting works (429)
🔐 Token verification is working
🔐 Rate limiter protects backend
```

### SPECIAL TESTS (Various)
```
🧪 Each grade level gets correct recommendations
🧪 ML timeout is handled gracefully (504 after retries)
🧪 ML being down doesn't crash backend (502)
🧪 Data is persisted correctly (no duplicates)
🧪 Empty assessment is detected (404)
🧪 Different response times depending on tier
```

---

## 🎬 BEFORE YOU TEST

### Checklist
- [ ] Backend is running (npm start)
- [ ] ML Service is running (uvicorn)
- [ ] Postman is open
- [ ] You have a Firebase JWT token
- [ ] Postman environment has `baseUrl` and `token` variables
- [ ] You have a test user in Firebase
- [ ] Firestore is accessible
- [ ] Backend can reach ML Service (network OK)

### Get JWT Token
```bash
Option 1: From Flutter app
- Open your Flutter app
- After login, print the token from currentUser.getIdToken()

Option 2: Firebase CLI
firebase auth export users.json --anonymize

Option 3: Firebase Console
- Go to Authentication
- Copy a user's custom token
```

---

## 📋 TEST PHASES IN DETAIL

### PHASE 1: SUCCESS ✅ (5 min)
You're testing: Does the happy path work?

```
1. POST /tier/1 + data        → 200, has recommendations
2. POST /tier/2 + data        → 200, recommendations updated
3. POST /tier/3 + data        → 200, recommendations finalized
4. GET /recommendations       → 200, returns same as Tier 3

If all pass: ✅ Pipeline works!
```

### PHASE 2: VALIDATION ❌ (5 min)
You're testing: Are invalid requests rejected?

```
1. POST /tier/1 without grade_level     → 400 ❌
2. POST /tier/1 without tier_1_data     → 400 ❌
3. POST /tier/1 with invalid grade      → 400 ❌
4. POST /tier/1 with bad JSON           → 400 ❌
5. POST /tier/1 without grade_level     → 400 ❌

If all fail as expected: ✅ Validation works!
```

### PHASE 3: PREREQUISITES 🚫 (10 min)
You're testing: Can't users skip tiers?

```
1. NEW USER: POST /tier/2               → 400 (TIER_1_NOT_COMPLETED)
2. NEW USER: POST /tier/3               → 400 (TIER_1_NOT_COMPLETED)
3. POST /tier/1                         → 200
4. DELETE tier_2 from Firestore
5. POST /tier/3                         → 400 (TIER_2_NOT_COMPLETED)
6. POST /tier/2                         → 200
7. POST /tier/3                         → 200

If enforcement works: ✅ Prerequisites enforced!
```

### PHASE 4: AUTHENTICATION 🔐 (5 min)
You're testing: Is auth working?

```
1. Remove auth header, POST any        → 401 ❌
2. Use "invalid_token_xyz", POST       → 401 ❌
3. Send 10+ requests in 10 sec         → 429 (rate limited)

If auth blocks: ✅ Security works!
```

### PHASE 5: SPECIAL TESTS 🧪 (15 min)
You're testing: Edge cases and reliability

```
1. Try MIDDLE_SCHOOL and UNDERGRAD     → 200, correct grades
2. Stop ML Service (kill port 8000)
   POST /tier/1                         → 504 (ML_TIMEOUT)
3. Kill backend completely
   POST /tier/1                         → Connection error
4. Start backend, do Tier 1
   Call GET /recommendations twice      → Same data (persistence)
5. Stop/start backend, call GET         → Same data persists
```

---

## 💾 SAVE YOUR WORK

After testing, save:

```
Your findings in:
├─ Screenshots of each test
├─ Response times
├─ Any errors encountered
├─ Firestore data before/after
├─ Backend logs for each phase
└─ Notes on what worked/didn't
```

---

## 🎓 WHAT YOU'LL LEARN

After testing all scenarios:

```
✅ How the tier prerequisite system works
✅ How validation protects the backend
✅ How error codes work
✅ How authentication is enforced
✅ How resilience handles failures
✅ How data persists in Firestore
✅ What's the response format
✅ Which endpoints are available
✅ Rate limiting in action
✅ ML service integration points
```

---

## 🚀 NEXT STEPS (After Testing)

```
1. Screenshot all test results
2. Document any issues found
3. Fix any bugs
4. Test again with Flutter frontend
5. Deploy to production
6. Monitor in production
```

---

## 📞 IF SOMETHING FAILS

Check in this order:

```
1. Backend running? 
   curl http://localhost:5000

2. ML Service running?
   curl http://localhost:8000/health

3. Firestore accessible?
   Go to Firebase Console → check data

4. Token valid?
   Decode at jwt.io

5. Logs have errors?
   tail -f Backend/logs/*.log

6. Network between services?
   ping ml-service (if remote)

7. Database has data?
   Check Firestore for tier_data
```

---

## 🎉 SUCCESS INDICATORS

When you're done, you should see:

```
✅ All success tests return 200
✅ All validation errors return 400
✅ Tier prerequisites enforced (400)
✅ No token returns 401
✅ Rate limit triggers 429
✅ ML timeout returns 504
✅ Data persists in Firestore
✅ Response format is consistent
✅ Error codes are meaningful
✅ Backend and ML work together
```

If ALL these pass, your pipeline is **production-ready** 🎊

---

See detailed instructions in:
- `POSTMAN_CHEAT_SHEET.md` - For quick commands
- `POSTMAN_QUICK_REFERENCE.md` - For copy-paste requests
- `POSTMAN_TESTING_GUIDE.md` - For detailed scenarios
- `WHAT_TO_TEST_IN_POSTMAN.md` - For complete matrix
