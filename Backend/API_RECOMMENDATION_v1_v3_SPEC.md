# Career Recommendation API - v1 & v3 Specification
**Version:** 1.0  
**Last Updated:** 2026-03-27  
**Status:** Production-Ready for v1 & v3 Implementation

---

## 📋 Table of Contents
1. [Overview](#overview)
2. [API Endpoints](#api-endpoints)
3. [Authentication](#authentication)
4. [Request/Response Schemas](#requestresponse-schemas)
5. [v1 vs v3 Differences](#v1-vs-v3-differences)
6. [Implementation Notes](#implementation-notes)
7. [Example Workflows](#example-workflows)

---

## Overview

This API provides **tiered career recommendations** based on user assessments.

- **v1 (Tier 1)**: Basic foundational assessment
- **v3 (Tier 3)**: Advanced multi-tier assessment with refinements

Both versions use the same backend infrastructure but with different data inputs.

---

## API Endpoints

### 1. POST `/api/assessments/tier/1` (v1 - Foundational)

**Purpose:** Submit initial career assessment  
**Auth:** Required (Firebase ID token)  
**Rate Limit:** 10 req/min per user

#### Request
```json
{
  "grade_level": "HIGH_SCHOOL",
  "tier_1_data": {
    "skills": ["programming", "communication", "data_analysis"],
    "interests": ["technology", "problem_solving", "innovation"],
    "personality": "analytical",
    "work_style": ["team", "independent"],
    "career_interest": ["software_engineer", "data_scientist"]
  }
}
```

#### Response (201 Created)
```json
{
  "success": true,
  "data": {
    "user_id": "user123abc",
    "tier": 1,
    "status": "completed",
    "recommendations": {
      "career_paths": [
        {
          "career": "Software Engineer",
          "match_score": 92,
          "reasoning": "Strong programming and problem-solving skills. Independent work style matches tech roles."
        },
        {
          "career": "Data Scientist",
          "match_score": 87,
          "reasoning": "Data analysis interest + programming skills. Analytical personality aligns well."
        },
        {
          "career": "Product Manager",
          "match_score": 78,
          "reasoning": "Communication skills + problem-solving. Can bridge technical and business domains."
        }
      ],
      "next_steps": [
        "Learn Python or JavaScript for hands-on experience",
        "Build 2-3 portfolio projects",
        "Complete coding certifications (Optional but recommended)"
      ],
      "resources": [
        "https://www.codecademy.com/learn/python",
        "https://github.com - Start building portfolio",
        "https://roadmap.sh - Career path guidance"
      ]
    },
    "personality_summary": "You are analytical, collaborative, and driven by problem-solving.",
    "red_flags": [
      "May need to develop presentation skills for client-facing roles",
      "Work-life balance is critical in high-pressure tech roles"
    ],
    "timestamp": "2026-03-27T14:30:00Z",
    "grade_level": "HIGH_SCHOOL"
  }
}
```

---

### 2. POST `/api/assessments/tier/2` (v2 - Intermediate - Optional)

**Purpose:** Extended assessment with more detailed questions  
**Auth:** Required (Tier 1 must be completed first)  
**Rate Limit:** 10 req/min per user

#### Request
```json
{
  "grade_level": "HIGH_SCHOOL",
  "tier_2_data": {
    "experience": ["school_projects", "internships"],
    "constraints": ["remote", "flexible_schedule"],
    "desired_salary": "$60k-$100k",
    "location_preferences": ["US_TECH_HUBS", "remote"],
    "growth_areas": ["leadership", "specialization"],
    "additional_skills": ["cloud_computing", "machine_learning"]
  }
}
```

#### Response (201 Created)
```json
{
  "success": true,
  "data": {
    "user_id": "user123abc",
    "tier": 2,
    "status": "completed",
    "previous_tiers": [1],
    "recommendations": {
      "career_paths": [
        {
          "career": "Cloud Engineer",
          "match_score": 89,
          "reasoning": "Cloud computing interest + remote work preferences. High demand in tech hubs."
        },
        {
          "career": "ML Engineer",
          "match_score": 86,
          "reasoning": "Machine learning skills + problem-solving. Right exp level for startup roles."
        }
      ],
      "next_steps": [
        "Get AWS or GCP certification",
        "Contribute to open-source ML projects",
        "Apply to internships at FAANG companies"
      ],
      "resources": [
        "AWS Certified Cloud Practitioner",
        "Coursera: Machine Learning Specialization",
        "GitHub: Open-source ML projects"
      ]
    },
    "personality_summary": "Ambitious, tech-savvy, valuing autonomy and continuous learning.",
    "red_flags": [
      "May experience burnout chasing specialization too quickly",
      "Ensure work-life balance in competitive tech environment"
    ],
    "timestamp": "2026-03-27T14:35:00Z",
    "grade_level": "HIGH_SCHOOL"
  }
}
```

---

### 3. POST `/api/assessments/tier/3` (v3 - Deep Refinement)

**Purpose:** Final refined assessment combining all tiers  
**Auth:** Required (Tier 1 & 2 must be completed first)  
**Rate Limit:** 10 req/min per user

#### Request
```json
{
  "grade_level": "HIGH_SCHOOL",
  "tier_3_data": {
    "feedback_v1": "Software Engineer matches well, but interested in ML angle",
    "refinements": [
      "focus_on_ml_specialization",
      "prefer_startup_environment",
      "value_impact_over_salary"
    ],
    "clarifications": {
      "ideal_company_size": "startup_to_mid_size",
      "impact_areas": ["healthcare", "education"],
      "learning_style": "hands_on_project_based"
    },
    "additional_constraints": [
      "willing_to_relocate",
      "prefer_equity_based_compensation"
    ]
  }
}
```

#### Response (201 Created)
```json
{
  "success": true,
  "data": {
    "user_id": "user123abc",
    "tier": 3,
    "status": "completed",
    "previous_tiers": [1, 2],
    "recommendations": {
      "career_paths": [
        {
          "career": "ML Engineer - Healthcare Tech",
          "match_score": 94,
          "reasoning": "Perfect alignment: ML specialization + healthcare impact + startup culture. Your project-based learning style thrives here."
        },
        {
          "career": "AI/ML Research Engineer",
          "match_score": 91,
          "reasoning": "Combines problem-solving passion with cutting-edge ML. Education focus aligns with research impact."
        },
        {
          "career": "ML Product Manager",
          "match_score": 85,
          "reasoning": "Communication skills + technical foundation. Guide ML products in healthcare/education space."
        }
      ],
      "next_steps": [
        "Build 1-2 healthcare/education ML projects",
        "Network with Y Combinator and healthcare tech founders",
        "Apply to ML engineer roles at: Genmaicha, Databricks, relevant healthcare startups",
        "Consider: Masters in ML (optional) vs. direct industry entry with portfolio"
      ],
      "resources": [
        "Fast.ai: ML for Coders",
        "Papers: Medical ML from ArXiv",
        "Startup lists: Crunchbase (filter: healthcare), Y Combinator",
        "Communities: r/MachineLearning, local ML meetups"
      ]
    },
    "personality_summary": "Ambitious, purpose-driven technologist. Values both technical depth and real-world impact. Thrives in fast-paced, collaborative startup environments.",
    "red_flags": [
      "Startup world has inconsistent work hours - manage burnout",
      "Early-stage startup failure rate is high - have backup plans",
      "Equity-only roles can be risky - ensure proper compensation balance",
      "Healthcare compliance (HIPAA, etc.) is complex - factor in regulatory knowledge"
    ],
    "timestamp": "2026-03-27T15:00:00Z",
    "grade_level": "HIGH_SCHOOL",
    "confidence_score": 0.94,
    "recommendation_model_version": "v3.2"
  }
}
```

---

### 4. GET `/api/assessments/recommendations`

**Purpose:** Retrieve latest recommendations for authenticated user  
**Auth:** Required  
**Rate Limit:** 30 req/min per user

#### Response (200 OK)
```json
{
  "success": true,
  "data": {
    "latest_tier_completed": 3,
    "recommendation": {
      "user_id": "user123abc",
      "tier": 3,
      "timestamp": "2026-03-27T15:00:00Z",
      "recommendations": { ... career_paths ... },
      "personality_summary": "...",
      "red_flags": [...]
    },
    "available_tiers": [1, 2, 3],
    "can_retake_tier": {
      "1": true,
      "2": true,
      "3": false
    }
  }
}
```

---

## Authentication

All endpoints require a **Firebase ID Token** in the Authorization header:

```bash
Authorization: Bearer <FIREBASE_ID_TOKEN>
```

**Getting a token in Flutter:**
```dart
final user = FirebaseAuth.instance.currentUser;
if (user != null) {
  final idToken = await user.getIdToken();
  // Use idToken in headers
}
```

---

## Request/Response Schemas

### Error Responses

All errors follow this format:

```json
{
  "success": false,
  "error": {
    "code": "ERROR_CODE",
    "message": "Human-readable error message",
    "details": {
      "field": "optional details"
    }
  }
}
```

#### Common Errors:

| Code | Status | Meaning |
|------|--------|---------|
| `UNAUTHORIZED` | 401 | No valid Firebase token |
| `TIER_NOT_FOUND` | 404 | Requested tier doesn't exist |
| `TIER_PREREQUISITE_FAILED` | 400 | Previous tier not completed |
| `INVALID_INPUT` | 400 | Schema validation failed |
| `RATE_LIMIT_EXCEEDED` | 429 | Too many requests |
| `ML_SERVICE_ERROR` | 502 | ML model failed |
| `ML_TIMEOUT` | 504 | ML model took too long |

**Example Error Response:**
```json
{
  "success": false,
  "error": {
    "code": "TIER_PREREQUISITE_FAILED",
    "message": "Tier 2 requires Tier 1 to be completed first",
    "details": {
      "required_tier": 1,
      "requested_tier": 2
    }
  }
}
```

---

## v1 vs v3 Differences

| Aspect | v1 (Tier 1) | v3 (Tier 1+2+3) |
|--------|---------|---------|
| **Complexity** | Basic | Advanced |
| **Questions** | ~10-15 | ~50+ (across all tiers) |
| **Time to Complete** | 5-10 min | 20-30 min |
| **Recommendation Count** | 3-5 careers | 3-7 careers (ranked) |
| **Match Scores** | General | Contextual to tier data |
| **Use Cases** | Quick career exploration | Deep career planning |
| **Best For** | Students new to career planning | Career changers, serious planners |
| **Prerequisites** | None | Tier 1 → Tier 2, Tier 2 → Tier 3 |
| **Resubmission** | Allowed anytime | Tier 3 locked after 1 submission |

---

## Implementation Notes

### For Your Colleague

1. **ML Integration**: The `tier_data` is passed to your ML model at:
   - Endpoint: `POST http://ml-service:8000/api/v3/recommend`
   - Response must include career recommendations with match scores

2. **Database Schema**: Store results in Firestore under:
   ```
   users/{uid}/assessments/
     ├── tier_1/{completed_timestamp}
     ├── tier_2/{completed_timestamp}
     └── tier_3/{completed_timestamp}
   ```

3. **Caching**: Implement 24-hour cache for recommendations:
   ```javascript
   const cacheKey = `rec:${uid}:${tier}`;
   // Cache in Redis or in-memory
   ```

4. **Validation**: Always validate input against provided schemas before calling ML

5. **Error Handling**: Wrap ML calls in try-catch with timeout logic

---

## Example Workflows

### Workflow 1: Quick v1 Assessment Flow

```
User starts career app
    ↓
Complete Tier 1 (5 min) → POST /api/assessments/tier/1
    ↓
Receive v1 recommendations
    ↓
Can decide to continue to Tier 2 or accept recommendations
```

### Workflow 2: Full v3 Deep Dive Flow

```
User wants comprehensive career planning
    ↓
Complete Tier 1 (5 min) → POST /api/assessments/tier/1
    ↓
Reviews v1 results
    ↓
Complete Tier 2 (10 min) → POST /api/assessments/tier/2
    ↓
Reviews v2 refined results
    ↓
Complete Tier 3 (5-10 min with refinements) → POST /api/assessments/tier/3
    ↓
Receive final v3 recommendations (most accurate)
    ↓
Can export/download recommendations
```

---

## Testing Commands

### Test v1 with curl:
```bash
TOKEN="<FIREBASE_ID_TOKEN>"

curl -X POST http://localhost:5000/api/assessments/tier/1 \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "grade_level": "HIGH_SCHOOL",
    "tier_1_data": {
      "skills": ["programming", "communication"],
      "interests": ["technology"],
      "personality": "analytical"
    }
  }'
```

### Test v3 (after v1 & v2):
```bash
curl -X POST http://localhost:5000/api/assessments/tier/3 \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "grade_level": "HIGH_SCHOOL",
    "tier_3_data": {
      "feedback_v1": "Loved software engineer path",
      "refinements": ["focus_on_ml"],
      "clarifications": {"ideal_company_size": "startup"}
    }
  }'
```

---

## Support

For questions about the API contract, see:
- Backend: `Backend/controllers/assessmentController.js`
- Service Layer: `Backend/services/mlAdapter.js`, `Backend/services/tierService.js`
- Middleware: `Backend/middleware/tierValidators.js`

