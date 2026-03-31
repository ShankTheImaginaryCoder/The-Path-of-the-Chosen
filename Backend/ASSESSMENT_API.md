# Tier Assessment API Documentation

This service provides a three-tiered career assessment system that progressively gathers student information and generates AI-powered career recommendations.

The backend acts as a strict controller that validates, processes, and coordinates data between the Flutter frontend and the ML service.

## Architecture

```
Flutter App
    ↓ (sends tier assessment data)
    ↓
Backend Validation Layer (tierValidators.js)
    ↓ (validates request structure & tier prerequisites)
    ↓
Assessment Controller (assessmentController.js)
    ├─ Check tier prerequisites
    ├─ Retrieve previous tier data
    ├─ Compose ML payload
    ├─ Call ML Service
    ├─ Validate ML response
    └─ Save to Firestore
    ↓
ML Service (FastAPI, Python)
    ↓ (returns structured recommendations)
    ↓
Backend Response Formatter (responseFormatter.js)
    ↓ (structures response with error codes)
    ↓
Flutter App (displays recommendations)
```

## Tier Sequence

### Tier 1: Foundational Assessment
- Basic questions about education, experience, interests
- MUST be completed first
- No prerequisites

### Tier 2: Advanced Assessment
- Deeper dive into skills, preferences, career goals
- REQUIRES: Tier 1 to be completed
- Can start immediately after Tier 1

### Tier 3: Clarifications & Refinement
- Final questions to refine recommendations
- REQUIRES: Both Tier 1 AND Tier 2 to be completed
- Generates final comprehensive recommendations

---

## POST /api/assessments/tier/1

Submit Tier 1 Assessment (Foundational)

### Request
```json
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

### Success Response (200)
```json
{
  "success": true,
  "data": {
    "user_id": "user123",
    "timestamp": "2024-03-27T12:00:00Z",
    "grade_level": "HIGH_SCHOOL",
    "common_insights": {
      "personality_summary": "You are analytically oriented...",
      "red_flags": ["May need to work on communication skills"],
      "disclaimer": "This assessment is based on limited information..."
    },
    "recommendations": {
      "middle_school": null,
      "high_school": {
        "career_paths": [
          {
            "career": "Software Engineer",
            "match_score": 92,
            "reasoning": "Based on your technical interests..."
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

### Error Responses

**400 - Validation Failed**
```json
{
  "success": false,
  "error": {
    "code": "VALIDATION_FAILED",
    "message": "Request validation failed",
    "details": [
      {
        "field": "grade_level",
        "message": "Grade level must be MIDDLE_SCHOOL, HIGH_SCHOOL, or UNDERGRAD"
      }
    ]
  }
}
```

**504 - ML Service Timeout**
```json
{
  "success": false,
  "error": {
    "code": "ML_TIMEOUT",
    "message": "ML service did not respond in time"
  }
}
```

**502 - ML Service Unavailable**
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

## POST /api/assessments/tier/2

Submit Tier 2 Assessment (Advanced)  
**REQUIRES:** User must have completed Tier 1

### Request
```json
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

### Success Response (200)
Same as Tier 1, with updated recommendations based on Tier 1 + Tier 2 data.

### Error Response - Missing Prerequisite (400)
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

## POST /api/assessments/tier/3

Submit Tier 3 Assessment (Clarifications & Refinement)  
**REQUIRES:** User must have completed BOTH Tier 1 AND Tier 2

### Request
```json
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

### Success Response (200)
Same as previous tiers, with final comprehensive recommendations.

### Error Response - Missing Prerequisite (400)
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

## GET /api/assessments/recommendations

Retrieve Latest Recommendations

Returns the most recent successful tier assessment result for the user.

### Success Response (200)
Same as tier submission responses.

### Error Response - No Assessments (404)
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

## Error Codes Reference

### Validation Errors (400)
- `VALIDATION_FAILED` - Request doesn't match expected schema
- `INVALID_GRADE_LEVEL` - Grade level value invalid
- `INVALID_TIER` - Tier number must be 1, 2, or 3
- `MISSING_REQUIRED_FIELDS` - Required field missing
- `MALFORMED_JSON` - Invalid JSON in request body

### Tier Sequence Errors (400)
- `TIER_PREREQUISITE_NOT_MET` - Previous tier(s) not completed
- `TIER_1_NOT_COMPLETED` - Tier 1 must be done first
- `TIER_2_NOT_COMPLETED` - Tier 2 must be done before Tier 3

### Authentication Errors (401)
- `UNAUTHORIZED` - No valid auth token
- `INVALID_TOKEN` - Token is invalid or expired

### Database Errors (500)
- `FIRESTORE_ERROR` - Database operation failed
- `DATA_PERSISTENCE_FAILED` - Failed to save assessment data

### ML Service Errors (502-504)
- `ML_SERVICE_UNAVAILABLE` - Service is down or unreachable
- `ML_SERVICE_ERROR` - Service returned an error
- `ML_INVALID_RESPONSE` - Response doesn't match expected format
- `ML_TIMEOUT` - Service didn't respond in time (504)
- `ML_NETWORK_ERROR` - Network connectivity issue

### Rate Limit Errors (429)
- `RATE_LIMIT_EXCEEDED` - Too many requests from this user

### Server Errors (500)
- `INTERNAL_SERVER_ERROR` - Unexpected server-side error
- `UNEXPECTED_ERROR` - Unknown error occurred

---

## Best Practices

### Frontend (Flutter)
1. Always send `grade_level` with each tier submission
2. Store user's grade level in state if it can change mid-assessment
3. Implement exponential backoff for retries on timeouts
4. Display `error.code` to users (map codes to i18n strings)
5. Show loading indicators during tier submission (3-10 second wait)

### Backend
1. Validate inputs early; reject before processing
2. Check tier prerequisites before calling ML service
3. Always validate ML response before storing
4. Return structured responses with error codes
5. Log all steps for debugging pipeline failures

### ML Service Integration
1. Retry transient failures (timeouts, 5xx)
2. Don't retry client errors (4xx)
3. Use exponential backoff (500ms, 1s, 1.5s, ...)
4. Timeout: 10 seconds per request
5. Max retries: 2 (3 total attempts)

### Data Flow
- **Tier 1**: Self-contained
- **Tier 2**: Tier 1 + Tier 2 data (tier 1 auto-fetched from DB)
- **Tier 3**: Tier 1 + Tier 2 + Tier 3 (both auto-fetched)

### Error Handling
1. Check `success` field first
2. Map `error.code` to user-friendly message
3. Include `error.details` for validation errors only
4. Handle specific codes differently:
   - `TIER_*_NOT_COMPLETED` → "Complete previous tiers first"
   - `ML_TIMEOUT` → "Service is slow, try again"
   - `ML_SERVICE_UNAVAILABLE` → "Service is down"
   - `RATE_LIMIT_EXCEEDED` → "Too many requests, wait then retry"
