# POSTMAN TESTING CHEAT SHEET

## 🎯 QUICK TEST COMMANDS (Copy → Paste → Send)

### ✅ TEST 1: Tier 1 Success
```
POST http://localhost:5000/api/assessments/tier/1
Headers: 
  Authorization: Bearer TOKEN_HERE
  Content-Type: application/json

Body:
{
  "grade_level": "HIGH_SCHOOL",
  "tier_1_data": {
    "education": "High School",
    "years": "0-2",
    "interests": ["Tech", "Business"]
  }
}

Expected: 200 ✅ success: true
```

---

### ✅ TEST 2: Tier 2 (After Tier 1)
```
POST http://localhost:5000/api/assessments/tier/2
Headers: 
  Authorization: Bearer TOKEN_HERE
  Content-Type: application/json

Body:
{
  "grade_level": "HIGH_SCHOOL",
  "tier_2_data": {
    "skills": ["Python", "JavaScript"],
    "interests": ["AI", "Web"]
  }
}

Expected: 200 ✅ success: true
```

---

### ✅ TEST 3: Tier 3 (After Tier 1+2)
```
POST http://localhost:5000/api/assessments/tier/3
Headers: 
  Authorization: Bearer TOKEN_HERE

Body:
{
  "grade_level": "HIGH_SCHOOL",
  "tier_3_data": {
    "clarifications": {
      "culture": "Collaborative"
    }
  }
}

Expected: 200 ✅ success: true
```

---

### ✅ TEST 4: Get Results
```
GET http://localhost:5000/api/assessments/recommendations
Headers: 
  Authorization: Bearer TOKEN_HERE

Expected: 200 ✅ Returns latest tier data
```

---

### ❌ TEST 5: No Token (Should Fail)
```
POST http://localhost:5000/api/assessments/tier/1
Headers: 
  Content-Type: application/json
  (NO Authorization header)

Body:
{
  "grade_level": "HIGH_SCHOOL",
  "tier_1_data": {}
}

Expected: 401 ❌ UNAUTHORIZED
```

---

### ❌ TEST 6: Missing Field
```
POST http://localhost:5000/api/assessments/tier/1
Headers: 
  Authorization: Bearer TOKEN_HERE

Body:
{
  "grade_level": "HIGH_SCHOOL"
  (Missing tier_1_data)
}

Expected: 400 ❌ VALIDATION_FAILED
```

---

### ❌ TEST 7: Tier 2 Without Tier 1
```
POST http://localhost:5000/api/assessments/tier/2
(On a NEW user who hasn't done Tier 1)

Expected: 400 ❌ TIER_1_NOT_COMPLETED
```

---

### ⏱️ TEST 8: ML Timeout
```
1. STOP ML SERVICE (kill port 8000)
2. POST /assessments/tier/1
3. Wait 15 seconds

Expected: 504 ⏱️ ML_TIMEOUT
(Backend retries 2 times, then gives up)
```

---

## 📋 COPY-PASTE PAYLOADS

### Minimal Tier 1
```json
{
  "grade_level": "HIGH_SCHOOL",
  "tier_1_data": {}
}
```

### Minimal Tier 2
```json
{
  "grade_level": "HIGH_SCHOOL",
  "tier_2_data": {}
}
```

### Minimal Tier 3
```json
{
  "grade_level": "HIGH_SCHOOL",
  "tier_3_data": {}
}
```

### Full Tier 1
```json
{
  "grade_level": "HIGH_SCHOOL",
  "tier_1_data": {
    "education_level": "High School",
    "work_experience": "0-2 years",
    "interests": ["Technology", "Business", "Finance"],
    "preferred_environment": "Remote",
    "learning_comfort": "Very comfortable",
    "communication_skills": "Good",
    "analytical_skills": "Excellent"
  }
}
```

### Full Tier 2
```json
{
  "grade_level": "HIGH_SCHOOL",
  "tier_2_data": {
    "technical_skills": ["Python", "JavaScript", "SQL"],
    "soft_skills": ["Communication", "Leadership", "Problem Solving"],
    "career_interests": ["AI", "Web Development", "Data Science"],
    "salary_expectations": "$80k-120k",
    "project_experience": "3+ personal projects",
    "certifications": ["Cloud basics"]
  }
}
```

### Full Tier 3
```json
{
  "grade_level": "HIGH_SCHOOL",
  "tier_3_data": {
    "clarifications": {
      "workplace_culture": "Collaborative",
      "growth_rate_importance": "Very important",
      "industry_preferences": ["Tech", "Finance", "Startups"],
      "work_life_balance": "Critical",
      "mentorship_importance": "Important",
      "remote_work": "Required"
    }
  }
}
```

---

## 🎯 QUICK REFERENCE TABLE

| Scenario | Method | URL | Token | Expected | 
|----------|--------|-----|-------|----------|
| Tier 1 | POST | /tier/1 | ✅ | 200 |
| Tier 2 | POST | /tier/2 | ✅ | 200 |
| Tier 3 | POST | /tier/3 | ✅ | 200 |
| Get Results | GET | /recommendations | ✅ | 200 |
| No Token | POST | /tier/1 | ❌ | 401 |
| Invalid Grade | POST | /tier/1 | ✅ | 400 |
| Missing Data | POST | /tier/1 | ✅ | 400 |
| No Tier 1 | POST | /tier/2 | ✅ | 400 |
| Rate Limited | POST | /tier/1 | ✅ | 429 |
| ML Timeout | POST | /tier/1 | ✅ | 504 |

---

## 🎬 EXECUTION CHECKLIST

### Before Testing
- [ ] Backend running: `cd Backend && npm start`
- [ ] ML Service running: `cd ML && uvicorn app.main:app --reload`
- [ ] Postman open
- [ ] Firebase token in Postman environment
- [ ] New test user created

### Success Path (Should all be 200 ✅)
- [ ] Tier 1
- [ ] Tier 2
- [ ] Tier 3
- [ ] Get Recommendations

### Error Path (Should all fail as expected ❌)
- [ ] Missing field → 400
- [ ] Invalid grade → 400
- [ ] No token → 401
- [ ] Tier 2 no Tier 1 → 400
- [ ] Rate limit → 429
- [ ] ML timeout → 504

---

## 🔧 COMMON COMMANDS

### Get Firebase Token (Command Line)
```bash
firebase auth export users.json --anonymize
# Or use your Flutter app's token
```

### Start Backend
```bash
cd Backend
npm start
# Runs on http://localhost:5000
```

### Start ML Service
```bash
cd ML
uvicorn app.main:app --reload --port 8000
# Runs on http://localhost:8000
```

### Watch Backend Logs
```bash
tail -f Backend/logs/*.log | grep "Tier\|ML\|ERROR"
```

### Check Firestore Data
```
Firebase Console → Collections → users → {userId} → tier_data
```

---

## 🚦 RESPONSE STATUS CODES

| Code | Meaning | Example |
|------|---------|---------|
| 200 | Success | Tier submission accepted |
| 400 | Bad Request | Missing field, invalid data |
| 401 | Unauthorized | No/invalid token |
| 404 | Not Found | No recommendations yet |
| 429 | Too Many | Rate limited |
| 500 | Server Error | Internal error |
| 502 | Bad Gateway | ML service down |
| 504 | Timeout | ML service too slow |

---

## 💡 POSTMAN PRO TIPS

### 1. Save Response as Variable
```
Tests tab:
pm.environment.set("userId", pm.response.json().data.user_id);
```

### 2. Use Environment Variables
```
In URL: {{baseUrl}}/assessments/tier/1
baseUrl = http://localhost:5000/api
```

### 3. Pre-request Script
```
Set data before sending:
pm.environment.set("timestamp", new Date().toISOString());
```

### 4. Check Response Time
```
Bottom of Postman window shows:
Time: 5432ms
```

### 5. View Request Headers
```
Postman → Request → Headers tab
Shows exactly what's being sent
```

---

## 📊 ALL ERROR CODES

```
Validation Errors:
- VALIDATION_FAILED (400)
- MISSING_REQUIRED_FIELDS (400)
- INVALID_GRADE_LEVEL (400)
- MALFORMED_JSON (400)

Tier Errors:
- TIER_1_NOT_COMPLETED (400)
- TIER_2_NOT_COMPLETED (400)

Auth Errors:
- UNAUTHORIZED (401)
- INVALID_TOKEN (401)

Rate Limit:
- RATE_LIMIT_EXCEEDED (429)

ML Errors:
- ML_TIMEOUT (504)
- ML_SERVICE_UNAVAILABLE (502)
- ML_INVALID_RESPONSE (502)
- ML_SERVICE_ERROR (502)

Server Errors:
- INTERNAL_SERVER_ERROR (500)
- FIRESTORE_ERROR (500)
```

---

## ⚡ FULL WORKFLOW IN 5 MINUTES

```
1. POST /tier/1 → 200 ✅ (5 sec)
2. POST /tier/2 → 200 ✅ (5 sec)
3. POST /tier/3 → 200 ✅ (5 sec)
4. GET /recommendations → 200 ✅ (1 sec)
5. POST /tier/1 (no token) → 401 ❌ (instant)
6. POST /tier/2 (skip tier 1) → 400 ❌ (instant)

Total: ~21 seconds
```

---

## 🎓 LEARNING PATH

1. **Start here:** Test 1 (Simple success case)
2. **Add complexity:** Test 2, 3, 4 (Full pipeline)
3. **Break it:** Test 5, 6, 7 (Errors)
4. **Stress it:** Test 8 (Timeouts)
5. **Explore:** All other scenarios

---

## 🞫 TESTING MATRIX (Quick View)

```
      TIER 1   TIER 2   TIER 3   GET
✅      Y        Y*       Y**      Y
❌ Token  N        N         N        N
❌ Fields N        N         N        -
❌ Grade  N        N         N        -

Legend:
Y = Should work (200)
Y* = Needs Tier 1 first
Y** = Needs Tier 1+2 first
N = Should fail (4xx error)
```

---

Now you have everything ready to test! 🚀
