# Postman Testing Guide - Tier Assessment Pipeline

Complete guide to test the ML tier assessment pipeline endpoints in Postman.

## Table of Contents
1. [Setup](#setup)
2. [Authentication](#authentication)
3. [Test Scenarios](#test-scenarios)
4. [Environment Variables](#environment-variables)
5. [Complete Test Collection](#complete-test-collection)

---

## Setup

### Prerequisites
- Postman installed
- Backend running on `http://localhost:5000`
- ML service running on `http://localhost:8000`
- Firebase authentication token (JWT)

### Get Authentication Token

#### Option 1: Firebase Auth (via Frontend/CLI)
```bash
# Using Firebase CLI
firebase auth:export users.json --anonymize
```

#### Option 2: Create Test User via Backend
```bash
# Use your Firebase token
# You can get this from your Flutter app's console or Firebase console
```

#### Copy Token to Postman
In Postman:
1. Click **Environments** (bottom left)
2. Create new or edit existing
3. Add variable: `token` = your Firebase JWT

---

## Authentication

### Set Authorization Header

In Postman collection or request:
1. Go to **Authorization** tab
2. Select **Bearer Token**
3. Paste: `{{token}}`

Or manually add to **Headers**:
```
Authorization: Bearer eyJhbGciOiJIUzI1NiIs...
Content-Type: application/json
```

---

## Test Scenarios

### ✅ Scenario 1: Submit Tier 1 (Success)

**Request:**
```
POST {{baseUrl}}/assessments/tier/1
Authorization: Bearer {{token}}
Content-Type: application/json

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

**Expected Response (200):**
```json
{
  "success": true,
  "data": {
    "user_id": "user123",
    "timestamp": "2024-03-27T12:34:56Z",
    "grade_level": "HIGH_SCHOOL",
    "common_insights": {
      "personality_summary": "You are analytically oriented...",
      "red_flags": ["Consider developing soft skills"],
      "disclaimer": "This assessment is based on limited information..."
    },
    "recommendations": {
      "middle_school": null,
      "high_school": {
        "career_paths": [
          {
            "career": "Software Engineer",
            "match_score": 92,
            "reasoning": "Your technical interests align with..."
          }
        ],
        "next_steps": ["Learn Python", "Take online courses"],
        "resources": ["https://example.com/resource1"]
      },
      "undergrad": null
    }
  }
}
```

---

### ❌ Scenario 2: Submit Tier 1 - Missing Required Field

**Request:**
```
POST {{baseUrl}}/assessments/tier/1
Authorization: Bearer {{token}}
Content-Type: application/json

{
  "grade_level": "HIGH_SCHOOL"
  // Missing tier_1_data
}
```

**Expected Response (400):**
```json
{
  "success": false,
  "error": {
    "code": "VALIDATION_FAILED",
    "message": "Request validation failed",
    "details": [
      {
        "field": "tier_1_data",
        "message": "\"tier_1_data\" is required"
      }
    ]
  }
}
```

---

### ❌ Scenario 3: Submit Tier 1 - Invalid Grade Level

**Request:**
```
POST {{baseUrl}}/assessments/tier/1
Authorization: Bearer {{token}}
Content-Type: application/json

{
  "grade_level": "INVALID_LEVEL",
  "tier_1_data": { ... }
}
```

**Expected Response (400):**
```json
{
  "success": false,
  "error": {
    "code": "VALIDATION_FAILED",
    "message": "Request validation failed",
    "details": [
      {
        "field": "grade_level",
        "message": "\"grade_level\" must be one of [MIDDLE_SCHOOL, HIGH_SCHOOL, UNDERGRAD]"
      }
    ]
  }
}
```

---

### ✅ Scenario 4: Submit Tier 2 (Only if Tier 1 Complete)

**Request:**
```
POST {{baseUrl}}/assessments/tier/2
Authorization: Bearer {{token}}
Content-Type: application/json

{
  "grade_level": "HIGH_SCHOOL",
  "tier_2_data": {
    "technical_skills": ["Python", "JavaScript"],
    "soft_skills": ["Communication", "Leadership"],
    "career_interests": ["AI", "Web Development"],
    "salary_expectations": "$80k-120k"
  }
}
```

**Expected Response (200):**
```json
{
  "success": true,
  "data": {
    "user_id": "user123",
    "timestamp": "2024-03-27T12:40:00Z",
    "grade_level": "HIGH_SCHOOL",
    "common_insights": { ... },
    "recommendations": {
      "high_school": {
        "career_paths": [
          {
            "career": "Senior Software Engineer",
            "match_score": 95,
            "reasoning": "Technical skills and career interests strongly align..."
          }
        ]
      }
    }
  }
}
```

---

### ❌ Scenario 5: Submit Tier 2 - Tier 1 Not Complete

**Request:**
```
POST {{baseUrl}}/assessments/tier/2
Authorization: Bearer {{token}}
Content-Type: application/json

{
  "grade_level": "HIGH_SCHOOL",
  "tier_2_data": { ... }
}
```

**Expected Response (400):**
```json
{
  "success": false,
  "error": {
    "code": "TIER_1_NOT_COMPLETED",
    "message": "Tier 1 assessment must be completed first",
    "details": {
      "attempted_tier": 2,
      "required_tier": 1
    }
  }
}
```

---

### ✅ Scenario 6: Submit Tier 3 (Only if Tier 1 + 2 Complete)

**Request:**
```
POST {{baseUrl}}/assessments/tier/3
Authorization: Bearer {{token}}
Content-Type: application/json

{
  "grade_level": "HIGH_SCHOOL",
  "tier_3_data": {
    "clarifications": {
      "workplace_culture": "Collaborative",
      "growth_rate_importance": "Very important",
      "industry_preferences": ["Tech", "Finance"],
      "work_life_balance": "Critical"
    }
  }
}
```

**Expected Response (200):**
```json
{
  "success": true,
  "data": {
    "user_id": "user123",
    "timestamp": "2024-03-27T12:45:00Z",
    "grade_level": "HIGH_SCHOOL",
    "common_insights": { ... },
    "recommendations": {
      "high_school": {
        "career_paths": [
          {
            "career": "AI/ML Engineer",
            "match_score": 96,
            "reasoning": "Perfect alignment with all criteria..."
          }
        ],
        "next_steps": ["Get AWS certification", "Build ML projects"],
        "resources": ["https://example.com/ml-course"]
      }
    }
  }
}
```

---

### ❌ Scenario 7: Submit Tier 3 - Tier 2 Not Complete

**Request:**
```
POST {{baseUrl}}/assessments/tier/3
Authorization: Bearer {{token}}
Content-Type: application/json

{
  "grade_level": "HIGH_SCHOOL",
  "tier_3_data": { ... }
}
```

**Expected Response (400):**
```json
{
  "success": false,
  "error": {
    "code": "TIER_2_NOT_COMPLETED",
    "message": "Tier 2 assessment must be completed before Tier 3",
    "details": {
      "attempted_tier": 3,
      "required_tier": 2
    }
  }
}
```

---

### ✅ Scenario 8: Get Latest Recommendations

**Request:**
```
GET {{baseUrl}}/assessments/recommendations
Authorization: Bearer {{token}}
Content-Type: application/json
```

**Expected Response (200):**
```json
{
  "success": true,
  "data": {
    "user_id": "user123",
    "timestamp": "2024-03-27T12:45:00Z",
    "grade_level": "HIGH_SCHOOL",
    "common_insights": { ... },
    "recommendations": { ... }
  }
}
```

---

### ❌ Scenario 9: Get Recommendations - No Assessment Completed

**Request:**
```
GET {{baseUrl}}/assessments/recommendations
Authorization: Bearer {{token}}
Content-Type: application/json
```

**Expected Response (404):**
```json
{
  "success": false,
  "error": {
    "code": "NO_RECOMMENDATIONS_FOUND",
    "message": "No assessment results found"
  }
}
```

---

### ❌ Scenario 10: Unauthorized - No Token

**Request:**
```
POST {{baseUrl}}/assessments/tier/1
Content-Type: application/json

{
  "grade_level": "HIGH_SCHOOL",
  "tier_1_data": { ... }
}
```

**Expected Response (401):**
```json
{
  "success": false,
  "error": {
    "code": "UNAUTHORIZED",
    "message": "Authentication required"
  }
}
```

---

### ❌ Scenario 11: Rate Limit Exceeded

**Make 10+ requests within a short time**

**Expected Response (429):**
```json
{
  "success": false,
  "error": {
    "code": "RATE_LIMIT_EXCEEDED",
    "message": "Too many requests. Please try again later"
  }
}
```

---

### ⏱️ Scenario 12: ML Service Timeout (Test Resilience)

**Action:** Stop the ML service while making a request

**Request:**
```
POST {{baseUrl}}/assessments/tier/1
Authorization: Bearer {{token}}
Content-Type: application/json

{
  "grade_level": "HIGH_SCHOOL",
  "tier_1_data": { ... }
}
```

**Expected Behavior:**
- Backend retries 2 times with exponential backoff (500ms, 1s)
- After 3 attempts fail, returns error

**Expected Response (504) - After Retries:**
```json
{
  "success": false,
  "error": {
    "code": "ML_TIMEOUT",
    "message": "ML service did not respond in time"
  }
}
```

---

### 🔴 Scenario 13: ML Service Unavailable

**Expected Response (502):**
```json
{
  "success": false,
  "error": {
    "code": "ML_SERVICE_UNAVAILABLE",
    "message": "ML service is currently unavailable"
  }
}
```

---

## Environment Variables

### Setup in Postman

1. **Click:** Environments (bottom left)
2. **Click:** Create
3. **Name:** `Tier Assessment Testing`
4. **Add Variables:**

```
| Variable  | Initial Value              | Current Value              |
|-----------|---------------------------|---------------------------|
| baseUrl   | http://localhost:5000/api | http://localhost:5000/api |
| token     | YOUR_JWT_TOKEN_HERE       | YOUR_JWT_TOKEN_HERE       |
| userId    | user123                   | user123                   |
```

### Use in Requests

- URL: `{{baseUrl}}/assessments/tier/1`
- Authorization: `Bearer {{token}}`

---

## Complete Test Collection

### Import into Postman

Create a new collection and add these requests:

```json
{
  "info": {
    "name": "Tier Assessment Pipeline",
    "schema": "https://schema.getpostman.com/json/collection/v2.1.0/collection.json"
  },
  "item": [
    {
      "name": "✅ Submit Tier 1 - Success",
      "request": {
        "method": "POST",
        "header": [
          {
            "key": "Authorization",
            "value": "Bearer {{token}}",
            "type": "text"
          },
          {
            "key": "Content-Type",
            "value": "application/json",
            "type": "text"
          }
        ],
        "body": {
          "mode": "raw",
          "raw": "{\n  \"grade_level\": \"HIGH_SCHOOL\",\n  \"tier_1_data\": {\n    \"education_level\": \"High School\",\n    \"work_experience\": \"0-2 years\",\n    \"interests\": [\"Technology\", \"Business\"],\n    \"preferred_environment\": \"Remote\",\n    \"learning_comfort\": \"Very comfortable\"\n  }\n}"
        },
        "url": {
          "raw": "{{baseUrl}}/assessments/tier/1",
          "host": ["{{baseUrl}}"],
          "path": ["assessments", "tier", "1"]
        }
      }
    },
    {
      "name": "❌ Submit Tier 1 - Missing Field",
      "request": {
        "method": "POST",
        "header": [
          {
            "key": "Authorization",
            "value": "Bearer {{token}}",
            "type": "text"
          }
        ],
        "body": {
          "mode": "raw",
          "raw": "{\n  \"grade_level\": \"HIGH_SCHOOL\"\n}"
        },
        "url": {
          "raw": "{{baseUrl}}/assessments/tier/1",
          "host": ["{{baseUrl}}"],
          "path": ["assessments", "tier", "1"]
        }
      }
    },
    {
      "name": "✅ Submit Tier 2 - Success",
      "request": {
        "method": "POST",
        "header": [
          {
            "key": "Authorization",
            "value": "Bearer {{token}}",
            "type": "text"
          }
        ],
        "body": {
          "mode": "raw",
          "raw": "{\n  \"grade_level\": \"HIGH_SCHOOL\",\n  \"tier_2_data\": {\n    \"technical_skills\": [\"Python\", \"JavaScript\"],\n    \"soft_skills\": [\"Communication\", \"Leadership\"],\n    \"career_interests\": [\"AI\", \"Web Development\"],\n    \"salary_expectations\": \"$80k-120k\"\n  }\n}"
        },
        "url": {
          "raw": "{{baseUrl}}/assessments/tier/2",
          "host": ["{{baseUrl}}"],
          "path": ["assessments", "tier", "2"]
        }
      }
    },
    {
      "name": "❌ Submit Tier 2 - Tier 1 Not Complete",
      "request": {
        "method": "POST",
        "header": [
          {
            "key": "Authorization",
            "value": "Bearer {{token}}",
            "type": "text"
          }
        ],
        "body": {
          "mode": "raw",
          "raw": "{\n  \"grade_level\": \"HIGH_SCHOOL\",\n  \"tier_2_data\": {}\n}"
        },
        "url": {
          "raw": "{{baseUrl}}/assessments/tier/2",
          "host": ["{{baseUrl}}"],
          "path": ["assessments", "tier", "2"]
        }
      }
    },
    {
      "name": "✅ Submit Tier 3 - Success",
      "request": {
        "method": "POST",
        "header": [
          {
            "key": "Authorization",
            "value": "Bearer {{token}}",
            "type": "text"
          }
        ],
        "body": {
          "mode": "raw",
          "raw": "{\n  \"grade_level\": \"HIGH_SCHOOL\",\n  \"tier_3_data\": {\n    \"clarifications\": {\n      \"workplace_culture\": \"Collaborative\",\n      \"growth_rate_importance\": \"Very important\",\n      \"industry_preferences\": [\"Tech\", \"Finance\"],\n      \"work_life_balance\": \"Critical\"\n    }\n  }\n}"
        },
        "url": {
          "raw": "{{baseUrl}}/assessments/tier/3",
          "host": ["{{baseUrl}}"],
          "path": ["assessments", "tier", "3"]
        }
      }
    },
    {
      "name": "✅ Get Latest Recommendations",
      "request": {
        "method": "GET",
        "header": [
          {
            "key": "Authorization",
            "value": "Bearer {{token}}",
            "type": "text"
          }
        ],
        "url": {
          "raw": "{{baseUrl}}/assessments/recommendations",
          "host": ["{{baseUrl}}"],
          "path": ["assessments", "recommendations"]
        }
      }
    },
    {
      "name": "❌ Get Recommendations - No Token",
      "request": {
        "method": "GET",
        "header": [
          {
            "key": "Content-Type",
            "value": "application/json",
            "type": "text"
          }
        ],
        "url": {
          "raw": "{{baseUrl}}/assessments/recommendations",
          "host": ["{{baseUrl}}"],
          "path": ["assessments", "recommendations"]
        }
      }
    }
  ]
}
```

---

## Testing Checklist

### ✅ Basic Flow
- [ ] Submit Tier 1 → Get success response
- [ ] Submit Tier 2 → Get success response  
- [ ] Submit Tier 3 → Get success response
- [ ] Get recommendations → Returns latest results

### ✅ Validation Tests
- [ ] Missing `grade_level` → 400 validation error
- [ ] Missing `tier_1_data` → 400 validation error
- [ ] Invalid grade level → 400 validation error
- [ ] Extra fields in body → Accepted (stripped)

### ✅ Prerequisite Tests
- [ ] Try Tier 2 without Tier 1 → 400 with `TIER_1_NOT_COMPLETED`
- [ ] Try Tier 3 without Tier 1 → 400 with `TIER_1_NOT_COMPLETED`
- [ ] Try Tier 3 without Tier 2 → 400 with `TIER_2_NOT_COMPLETED`

### ✅ Error Tests
- [ ] No authorization token → 401
- [ ] Invalid token → 401
- [ ] Multiple requests (rate limit) → 429
- [ ] Non-existent user → Depends on backend setup

### ✅ ML Service Tests
- [ ] Stop ML service → 502 or 504 after retries
- [ ] ML service returns invalid data → 502
- [ ] Normal ML response → 200 with recommendations

### ✅ Response Format Tests
- [ ] All responses have `success` and either `data` or `error`
- [ ] Error responses have `code` and `message`
- [ ] Validation errors have `details` array
- [ ] Success responses have correct structure

---

## Response Headers to Check

In any response, verify headers:
```
Content-Type: application/json
X-Powered-By: Express
```

---

## Debugging Tips

### 1. Check Backend Logs
```bash
# Watch backend logs in real-time
tail -f Backend/logs/app.log | grep "Tier assessment"
tail -f Backend/logs/app.log | grep "ML service"
tail -f Backend/logs/app.log | grep "ERROR"
```

### 2. Check Firestore
- Open Firebase Console
- Navigate to: `users/{userId}/tier_data/tier_1` (should exist after Tier 1)
- Navigate to: `users/{userId}/recommendations/latest` (should have ML response)

### 3. Use Postman Console
```
Postman Menu → View → Show Postman Console
```
Shows all request/response details and network errors

### 4. Test with Different Users
- Create 2 users
- Submit Tier 1 with user A
- Try Tier 2 with user B (should fail)
- Confirm data isolation between users

### 5. Monitor ML Service
```bash
# If running locally
python app/main.py
# Watch for request logs
```

---

## Common Issues & Solutions

| Issue | Solution |
|-------|----------|
| 401 Unauthorized | Verify JWT token is valid and not expired |
| 502 Bad Gateway | Check ML service is running on port 8000 |
| 504 Gateway Timeout | ML service is slow; check ML service logs |
| TIER_1_NOT_COMPLETED | Must submit Tier 1 first (for Tier 2/3) |
| VALIDATION_FAILED | Check request body matches schema |
| Rate limit errors | Wait 1-2 minutes or change rate limit in code |
| Empty response | Backend or ML service crashed; check logs |

---

## Performance Expectations

| Scenario | Time |
|----------|------|
| Tier 1 success | 3-8 seconds |
| Tier 2 success | 3-8 seconds |
| Tier 3 success | 3-8 seconds |
| Get recommendations | < 1 second |
| Validation error | < 100ms |

If slower, check:
- ML service latency
- Network connectivity
- Backend logs for slow queries
