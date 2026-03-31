# Postman Quick Reference - Copy & Paste Ready

Save this file and copy requests directly into Postman.

---

## 🚀 QUICK START

### 1. Set Environment Variable
```
baseUrl: http://localhost:5000/api
token: (Your JWT token from Firebase)
```

### 2. Make First Request
Copy any request below into Postman and hit **Send**

---

## ✅ SUCCESS SCENARIOS

### Tier 1: Full Assessment
```
POST {{baseUrl}}/assessments/tier/1
Authorization: Bearer {{token}}

{
  "grade_level": "HIGH_SCHOOL",
  "tier_1_data": {
    "education_level": "High School",
    "work_experience": "0-2 years",
    "interests": ["Technology", "Business"],
    "preferred_environment": "Remote",
    "learning_comfort": "Very comfortable"
  }
}
```
✅ **Expected:** 200 with recommendations

---

### Tier 1: Minimal Data
```
POST {{baseUrl}}/assessments/tier/1
Authorization: Bearer {{token}}

{
  "grade_level": "MIDDLE_SCHOOL",
  "tier_1_data": {
    "education": "Middle School"
  }
}
```
✅ **Expected:** 200 with recommendations

---

### Tier 1: Different Grade Level
```
POST {{baseUrl}}/assessments/tier/1
Authorization: Bearer {{token}}

{
  "grade_level": "UNDERGRAD",
  "tier_1_data": {
    "education": "University",
    "work_exp": "2+ years"
  }
}
```
✅ **Expected:** 200 with UNDERGRAD recommendations

---

### Tier 2: After Tier 1 Complete
```
POST {{baseUrl}}/assessments/tier/2
Authorization: Bearer {{token}}

{
  "grade_level": "HIGH_SCHOOL",
  "tier_2_data": {
    "technical_skills": ["Python", "JavaScript"],
    "soft_skills": ["Communication"],
    "interests": ["AI", "Web"]
  }
}
```
✅ **Expected:** 200 with updated recommendations

---

### Tier 3: After Tier 1 + 2 Complete
```
POST {{baseUrl}}/assessments/tier/3
Authorization: Bearer {{token}}

{
  "grade_level": "HIGH_SCHOOL",
  "tier_3_data": {
    "clarifications": {
      "workplace_culture": "Collaborative",
      "work_life_balance": "Important"
    }
  }
}
```
✅ **Expected:** 200 with final recommendations

---

### Get Latest Recommendations
```
GET {{baseUrl}}/assessments/recommendations
Authorization: Bearer {{token}}
```
✅ **Expected:** 200 with latest results

---

## ❌ ERROR SCENARIOS

### Missing grade_level
```
POST {{baseUrl}}/assessments/tier/1
Authorization: Bearer {{token}}

{
  "tier_1_data": { "education": "High School" }
}
```
❌ **Expected:** 400 - VALIDATION_FAILED

---

### Missing tier_1_data
```
POST {{baseUrl}}/assessments/tier/1
Authorization: Bearer {{token}}

{
  "grade_level": "HIGH_SCHOOL"
}
```
❌ **Expected:** 400 - VALIDATION_FAILED (missing tier_1_data)

---

### Invalid grade_level
```
POST {{baseUrl}}/assessments/tier/1
Authorization: Bearer {{token}}

{
  "grade_level": "COLLEGE",
  "tier_1_data": { "education": "test" }
}
```
❌ **Expected:** 400 - VALIDATION_FAILED (invalid grade_level)

---

### Tier 2 Without Tier 1
```
POST {{baseUrl}}/assessments/tier/2
Authorization: Bearer {{token}}

{
  "grade_level": "HIGH_SCHOOL",
  "tier_2_data": { "skills": ["Python"] }
}
```
❌ **Expected:** 400 - TIER_1_NOT_COMPLETED

---

### Tier 3 Without Tier 1 + 2
```
POST {{baseUrl}}/assessments/tier/3
Authorization: Bearer {{token}}

{
  "grade_level": "HIGH_SCHOOL",
  "tier_3_data": { "clarifications": {} }
}
```
❌ **Expected:** 400 - TIER_1_NOT_COMPLETED (or TIER_2_NOT_COMPLETED)

---

### No Authorization Token
```
POST {{baseUrl}}/assessments/tier/1

{
  "grade_level": "HIGH_SCHOOL",
  "tier_1_data": { "education": "High School" }
}
```
❌ **Expected:** 401 - UNAUTHORIZED

---

### Invalid Token
```
POST {{baseUrl}}/assessments/tier/1
Authorization: Bearer invalid_token_xyz

{
  "grade_level": "HIGH_SCHOOL",
  "tier_1_data": { "education": "High School" }
}
```
❌ **Expected:** 401 - INVALID_TOKEN

---

### Get Recommendations Without Any Assessment
```
GET {{baseUrl}}/assessments/recommendations
Authorization: Bearer {{token}}
```
❌ **Expected:** 404 - NO_RECOMMENDATIONS_FOUND

---

### Malformed JSON
```
POST {{baseUrl}}/assessments/tier/1
Authorization: Bearer {{token}}

{
  "grade_level": "HIGH_SCHOOL",
  "tier_1_data": { invalid json
}
```
❌ **Expected:** 400 - MALFORMED_JSON

---

## 🧪 RESILIENCE TESTS

### Test ML Service Timeout
```
1. Start backend normally
2. Stop ML service (kill port 8000)
3. Send this request:

POST {{baseUrl}}/assessments/tier/1
Authorization: Bearer {{token}}

{
  "grade_level": "HIGH_SCHOOL",
  "tier_1_data": { "education": "High School" }
}

4. Wait 10-15 seconds
```
⏱️ **Expected:** 
- Backend retries 2 times (exponential backoff)
- Returns 504 - ML_TIMEOUT

---

### Test Rate Limiting
```
1. Open Postman Console (View → Show Postman Console)
2. Create request (any tier) and click Send 10 times quickly
3. Check response on 10th request
```
⚠️ **Expected:** 429 - RATE_LIMIT_EXCEEDED

---

### Test ML Service Unavailable
```
1. Kill backend completely
2. Try any request
```
❌ **Expected:** Connection refused (no response from backend)

---

## 📋 TEST EXECUTION ORDER

### Complete Pipeline Test (All Green ✅)
```
1. DELETE ALL tier data from Firestore for this user
2. Run: Tier 1 → Success
3. Run: Tier 2 → Success
4. Run: Tier 3 → Success
5. Run: Get Recommendations → Should show Tier 3 results
6. Run: Get Recommendations Again → Same data
```

---

### Prerequisite Test (Stage by Stage)
```
1. NEW USER (delete tier data from Firestore)
2. Run: Tier 2 → MUST FAIL (TIER_1_NOT_COMPLETED)
3. Run: Tier 1 → SUCCESS
4. Run: Tier 2 → SUCCESS
5. Run: Tier 3 → MUST FAIL (TIER_2_NOT_COMPLETED) 
   - Delete tier_2 from Firestore
6. Run: Tier 3 → MUST FAIL again
7. Run: Tier 2 → SUCCESS
8. Run: Tier 3 → SUCCESS
```

---

### Error Validation Test
```
For EACH endpoint, test:
- Missing grade_level → 400
- Invalid grade_level → 400  
- Missing required data → 400
- No token → 401
- Invalid token → 401
```

---

## 🔍 INSPECTION CHECKLIST

### After Each Request, Check:
- [ ] Status Code (200, 400, 401, etc.)
- [ ] Response has `success` field
- [ ] Error responses have `error.code` and `error.message`
- [ ] Success responses have `data` object
- [ ] Response time (should be < 10 seconds)
- [ ] No stack traces in response (dev only)

### Check Firestore After Success:
- [ ] `users/{userId}/tier_data/tier_1` exists
- [ ] `users/{userId}/tier_data/tier_2` exists (after Tier 2)
- [ ] `users/{userId}/tier_data/tier_3` exists (after Tier 3)
- [ ] `users/{userId}/recommendations/latest` has updated timestamp

### Check Backend Logs:
```bash
# Use this to watch logs
tail -f Backend/logs/*.log | grep -i "tier\|assessment\|ml"

# Should see entries like:
# ✓ Tier assessment submission started
# ✓ ML payload constructed
# ✓ calling ML service
# ✓ ML response validated successfully
# ✓ Tier assessment completed successfully
```

---

## 📊 PERFORMANCE BENCHMARKS

| Test | Expected Time |
|------|----------------|
| Tier 1 submission | 3-8 seconds |
| Tier 2 submission | 3-8 seconds |
| Tier 3 submission | 3-8 seconds |
| Validation error | < 100ms |
| Get recommendations | < 1 second |
| Unauthorized | < 100ms |

**If slower:**
- Check ML service logs for slow LLM calls
- Check backend CPU/memory usage
- Check network latency to ML service

---

## 🛠️ DEBUGGING TECHNIQUES

### 1. Use Postman Console
```
View → Show Postman Console
Shows headers, body, timing for every request
```

### 2. Save Response as Variable
```
Tests tab → Add:
pm.environment.set("user_id", pm.response.json().data.user_id);
```

### 3. Check Response Time
Look at bottom of Postman window:
```
Time: 5432ms
```

### 4. Pretty Print Response
Response body → Click "Pretty" button

### 5. Test with Raw Request
```
Postman Menu → View → Show Request Body
Shows exactly what's being sent
```

---

## ⚡ POWER TIPS

### Reuse Successful Response Values
```
In Test tab, add:
if (pm.response.code === 200) {
  pm.environment.set("lastUserId", pm.response.json().data.user_id);
  pm.environment.set("lastTimestamp", pm.response.json().data.timestamp);
}
```

### Automated Tier Flow
```
1. Collection → Edit
2. Pre-request Script tab
3. Add: pm.environment.set("grade_level", "HIGH_SCHOOL");
4. All requests use {{grade_level}}
```

### Quick Local URL Switch
```
Environments → Add
- "Local": baseUrl = http://localhost:5000/api
- "Production": baseUrl = https://api.yourapp.com/api

Switch between them easily
```

---

## 📞 SUPPORT

If something doesn't work:
1. Check backend is running: `npm start` in Backend/
2. Check ML service is running: `uvicorn app.main:app --reload` in ML/
3. Check Firebase token is valid in Postman environment
4. Look at backend logs for error details
5. Check Firestore for previous tier data
