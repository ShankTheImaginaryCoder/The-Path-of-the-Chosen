# WHAT TO TEST IN POSTMAN - Complete Summary

## 🎯 Overview

You can completely test the entire tier assessment pipeline in Postman with **13 main test scenarios** across **4 categories**.

---

## 📌 WHERE TO START

1. **Setup Environment** in Postman
   - Variable: `baseUrl` = `http://localhost:5000/api`
   - Variable: `token` = Your Firebase JWT token

2. **Start Services**
   ```bash
   # Terminal 1
   cd Backend && npm start
   
   # Terminal 2
   cd ML && uvicorn app.main:app --reload --port 8000
   ```

3. **Open Postman** and follow test scenarios below

---

## ✅ CATEGORY 1: SUCCESS SCENARIOS (4 Tests)

### Test 1.1: Submit Tier 1 → 200 Success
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
**Verify:**
- ✅ Status code = 200
- ✅ Response has `success: true`
- ✅ Has `data.recommendations.high_school.career_paths[]`
- ✅ Each career has `match_score` (0-100)

### Test 1.2: Submit Tier 2 → 200 Success (Requires Tier 1)
```
POST {{baseUrl}}/assessments/tier/2
Authorization: Bearer {{token}}

{
  "grade_level": "HIGH_SCHOOL",
  "tier_2_data": {
    "technical_skills": ["Python", "JavaScript"],
    "soft_skills": ["Communication"],
    "career_interests": ["AI", "Web Development"],
    "salary_expectations": "$80k-120k"
  }
}
```
**Verify:**
- ✅ Status code = 200
- ✅ Recommendations are MORE specific than Tier 1

### Test 1.3: Submit Tier 3 → 200 Success (Requires Tier 1 + 2)
```
POST {{baseUrl}}/assessments/tier/3
Authorization: Bearer {{token}}

{
  "grade_level": "HIGH_SCHOOL",
  "tier_3_data": {
    "clarifications": {
      "workplace_culture": "Collaborative",
      "growth_rate_importance": "Very important",
      "industry_preferences": ["Tech", "Finance"]
    }
  }
}
```
**Verify:**
- ✅ Status code = 200
- ✅ Recommendations are FINAL and comprehensive

### Test 1.4: Get Latest Recommendations → 200 Success
```
GET {{baseUrl}}/assessments/recommendations
Authorization: Bearer {{token}}
```
**Verify:**
- ✅ Status code = 200
- ✅ Returns the latest tier assessment (Tier 3 if completed)
- ✅ Same data as last successful tier submission

---

## ❌ CATEGORY 2: VALIDATION ERRORS (5 Tests)

### Test 2.1: Missing Required Field
```
POST {{baseUrl}}/assessments/tier/1
Authorization: Bearer {{token}}

{
  "grade_level": "HIGH_SCHOOL"
  // Missing tier_1_data
}
```
**Verify:**
- ❌ Status code = 400
- ❌ Error code = `VALIDATION_FAILED`
- ❌ Details shows: `"tier_1_data" is required`

### Test 2.2: Invalid Grade Level
```
POST {{baseUrl}}/assessments/tier/1
Authorization: Bearer {{token}}

{
  "grade_level": "INVALID",
  "tier_1_data": {}
}
```
**Verify:**
- ❌ Status code = 400
- ❌ Error code = `VALIDATION_FAILED`
- ❌ Message mentions valid options: MIDDLE_SCHOOL, HIGH_SCHOOL, UNDERGRAD

### Test 2.3: Malformed JSON
```
POST {{baseUrl}}/assessments/tier/1
Authorization: Bearer {{token}}

{
  "grade_level": "HIGH_SCHOOL",
  invalid json here
}
```
**Verify:**
- ❌ Status code = 400
- ❌ Error code = `MALFORMED_JSON`

### Test 2.4: Extra/Unknown Fields (Should Be Stripped)
```
POST {{baseUrl}}/assessments/tier/1
Authorization: Bearer {{token}}

{
  "grade_level": "HIGH_SCHOOL",
  "tier_1_data": {},
  "extra_field": "should be ignored",
  "another_field": 123
}
```
**Verify:**
- ✅ Status code = 200 (request accepted, extra fields stripped)

### Test 2.5: Missing Grade Level
```
POST {{baseUrl}}/assessments/tier/1
Authorization: Bearer {{token}}

{
  "tier_1_data": {}
}
```
**Verify:**
- ❌ Status code = 400
- ❌ Error code = `VALIDATION_FAILED`

---

## 🚫 CATEGORY 3: TIER PREREQUISITES (3 Tests)

### Test 3.1: Submit Tier 2 Without Tier 1
**Setup:** New user (no tier data in Firestore)
```
POST {{baseUrl}}/assessments/tier/2
Authorization: Bearer {{token}}

{
  "grade_level": "HIGH_SCHOOL",
  "tier_2_data": { "skills": ["Python"] }
}
```
**Verify:**
- ❌ Status code = 400
- ❌ Error code = `TIER_1_NOT_COMPLETED`
- ❌ Details: `attempted_tier: 2, required_tier: 1`
- ❌ Message: "Tier 1 assessment must be completed first"

### Test 3.2: Submit Tier 3 Without Tier 1
**Setup:** New user
```
POST {{baseUrl}}/assessments/tier/3
Authorization: Bearer {{token}}

{
  "grade_level": "HIGH_SCHOOL",
  "tier_3_data": { "clarifications": {} }
}
```
**Verify:**
- ❌ Status code = 400
- ❌ Error code = `TIER_1_NOT_COMPLETED`

### Test 3.3: Submit Tier 3 Without Tier 2
**Setup:** Complete Tier 1, delete Tier 2 from Firestore
```
POST {{baseUrl}}/assessments/tier/3
Authorization: Bearer {{token}}

{
  "grade_level": "HIGH_SCHOOL",
  "tier_3_data": { "clarifications": {} }
}
```
**Verify:**
- ❌ Status code = 400
- ❌ Error code = `TIER_2_NOT_COMPLETED`
- ❌ Details: `attempted_tier: 3, required_tier: 2`

---

## 🔐 CATEGORY 4: AUTHENTICATION & ERRORS (3 Tests)

### Test 4.1: No Authorization Token
```
POST {{baseUrl}}/assessments/tier/1
Content-Type: application/json

{
  "grade_level": "HIGH_SCHOOL",
  "tier_1_data": {}
}
```
**Verify:**
- 🔓 Status code = 401
- 🔓 Error code = `UNAUTHORIZED`
- 🔓 Message: "Authentication required"

### Test 4.2: Invalid/Expired Token
```
POST {{baseUrl}}/assessments/tier/1
Authorization: Bearer invalid_token_xyz_123

{
  "grade_level": "HIGH_SCHOOL",
  "tier_1_data": {}
}
```
**Verify:**
- 🔓 Status code = 401
- 🔓 Error code = `INVALID_TOKEN`

### Test 4.3: Rate Limit (Multiple Requests)
```
Send any Tier request 10+ times within 10 seconds
```
**Verify:**
- ⚠️ Status code = 429
- ⚠️ Error code = `RATE_LIMIT_EXCEEDED`
- ⚠️ Message: "Too many requests"

---

## 🧪 CATEGORY 5: SPECIAL SCENARIOS (3+ More Tests)

### Test 5.1: Different Grade Levels
```
Test Tier 1 with each:
- "MIDDLE_SCHOOL"
- "HIGH_SCHOOL"
- "UNDERGRAD"
```
**Verify:**
- ✅ Each returns recommendations for correct grade level
- ✅ Other grade levels are null

### Test 5.2: ML Service Timeout
**Setup:** Stop ML service (kill port 8000)
```
POST {{baseUrl}}/assessments/tier/1
// ... request body ...
```
**Verify:**
- ⏱️ Backend retries twice (watch logs)
- ⏱️ After ~15 seconds, returns 504
- ⏱️ Error code = `ML_TIMEOUT`
- ⏱️ Message: "ML service did not respond in time"

### Test 5.3: ML Service Unavailable
**Setup:** Kill backend completely
```
Any POST request
```
**Verify:**
- 🔴 Connection refused / No response
- 🔴 Postman shows "Error" in red

### Test 5.4: No Assessment Yet
**Setup:** New user (no assessments completed)
```
GET {{baseUrl}}/assessments/recommendations
Authorization: Bearer {{token}}
```
**Verify:**
- 📭 Status code = 404
- 📭 Error code = `NO_RECOMMENDATIONS_FOUND`

### Test 5.5: Multiple Grade Levels in Sequence
```
1. Complete Tier 1 as HIGH_SCHOOL
2. In same session, try to submit Tier 2 as MIDDLE_SCHOOL
3. Verify error or mismatch handling
```

### Test 5.6: Data Persistence Check
```
1. Complete Tier 1
2. Wait 5 seconds
3. Call GET /assessments/recommendations
4. Call it again
5. Verify same data returned both times (no duplicates)
```

---

## 📊 COMPLETE TEST MATRIX

| # | Test Name | Method | Endpoint | Expected Status | Error Code | 
|----|-----------|--------|----------|-----------------|-----------|
| 1.1 | Tier 1 Success | POST | /tier/1 | 200 | - |
| 1.2 | Tier 2 Success | POST | /tier/2 | 200 | - |
| 1.3 | Tier 3 Success | POST | /tier/3 | 200 | - |
| 1.4 | Get Recommendations | GET | /recommendations | 200 | - |
| 2.1 | Missing Field | POST | /tier/1 | 400 | VALIDATION_FAILED |
| 2.2 | Invalid Grade | POST | /tier/1 | 400 | VALIDATION_FAILED |
| 2.3 | Bad JSON | POST | /tier/1 | 400 | MALFORMED_JSON |
| 2.4 | Extra Fields | POST | /tier/1 | 200 | - |
| 2.5 | Missing Grade | POST | /tier/1 | 400 | VALIDATION_FAILED |
| 3.1 | Tier 2 No Tier 1 | POST | /tier/2 | 400 | TIER_1_NOT_COMPLETED |
| 3.2 | Tier 3 No Tier 1 | POST | /tier/3 | 400 | TIER_1_NOT_COMPLETED |
| 3.3 | Tier 3 No Tier 2 | POST | /tier/3 | 400 | TIER_2_NOT_COMPLETED |
| 4.1 | No Token | POST | /tier/1 | 401 | UNAUTHORIZED |
| 4.2 | Invalid Token | POST | /tier/1 | 401 | INVALID_TOKEN |
| 4.3 | Rate Limited | POST | /tier/1 | 429 | RATE_LIMIT_EXCEEDED |
| 5.1 | Different Grades | POST | /tier/1 | 200 | - |
| 5.2 | ML Timeout | POST | /tier/1 | 504 | ML_TIMEOUT |
| 5.3 | ML Unavailable | POST | /tier/1 | - | Connection error |
| 5.4 | No Recommendations | GET | /recommendations | 404 | NO_RECOMMENDATIONS_FOUND |
| 5.5 | Grade Mismatch | POST | /tier/2 | 200 or error | - |
| 5.6 | Persistence | GET | /recommendations | 200 | - |

---

## 🎬 EXECUTE TESTS IN THIS ORDER

### phase 1: Setup (10 minutes)
- [ ] Start backend (Terminal 1)
- [ ] Start ML service (Terminal 2)
- [ ] Create Postman environment with `baseUrl` and `token`
- [ ] Create new user in Firebase for testing

### Phase 2: SUCCESS PATH (5 minutes)
- [ ] Test 1.1: Submit Tier 1 ✅
- [ ] Test 1.2: Submit Tier 2 ✅
- [ ] Test 1.3: Submit Tier 3 ✅
- [ ] Test 1.4: Get Recommendations ✅

### Phase 3: VALIDATION (5 minutes)
- [ ] Test 2.1-2.5: All validation errors

### Phase 4: PREREQUISITES (5 minutes)
- [ ] Create NEW user for this phase
- [ ] Test 3.1: Tier 2 without Tier 1
- [ ] Test 3.2: Tier 3 without Tier 1
- [ ] Test 3.3: Tier 3 without Tier 2

### Phase 5: AUTH (5 minutes)
- [ ] Test 4.1: No token
- [ ] Test 4.2: Invalid token
- [ ] Test 4.3: Rate limit

### Phase 6: SPECIAL (10 minutes)
- [ ] Test 5.1: Different grade levels
- [ ] Test 5.2: ML timeout
- [ ] Test 5.3: ML unavailable
- [ ] Test 5.4: No recommendations
- [ ] Test 5.5-5.6: Others

**Total Time: ~40 minutes for FULL test coverage**

---

## ✨ SUMMARY

You can test:
- ✅ **4 success scenarios** (Tiers 1-3 + Get)
- ❌ **5 validation scenarios** (missing fields, invalid data)
- 🚫 **3 prerequisite scenarios** (tier sequence)
- 🔐 **3 auth scenarios** (token, permissions)
- 🧪 **6+ special scenarios** (timeouts, errors, persistence)

**Total: 21+ distinct test scenarios**

All documented in:
- `POSTMAN_TESTING_GUIDE.md` - Detailed guide with all scenarios
- `POSTMAN_QUICK_REFERENCE.md` - Copy-paste ready requests
