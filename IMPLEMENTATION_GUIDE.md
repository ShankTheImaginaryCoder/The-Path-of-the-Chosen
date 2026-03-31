# ML Pipeline Integration - Implementation Guide

## Overview

This document describes the robust, production-grade ML recommendation pipeline that has been implemented to securely connect the Flutter frontend → Backend → ML Service → Backend → Flutter.

## What Changed

### Backend Improvements

#### 1. **Centralized Error Codes** (`constants/errorCodes.js`)
- **Purpose**: Consistent error responses across the entire pipeline
- **Benefit**: Frontend can reliably parse and handle errors programmatically
- **Example Error Response**:
  ```json
  {
    "success": false,
    "error": {
      "code": "TIER_1_NOT_COMPLETED",
      "message": "Tier 1 assessment must be completed first"
    }
  }
  ```

#### 2. **Tier Input Validators** (`middleware/tierValidators.js`)
- **Purpose**: Validates each tier's request structure BEFORE processing
- **Features**:
  - Tier 1: Basic validation
  - Tier 2: Requires tier 1 data field
  - Tier 3: Requires tier 2 data field
- **Benefit**: Rejects malformed requests early with clear error messages

#### 3. **Enhanced ML Adapter** (`services/mlAdapter.js`)
- **Previous**: Basic retry logic, limited error handling
- **Now**: 
  - Exponential backoff (500ms, 1s, 1.5s)
  - Distinguishes between transient (retry) and permanent failures
  - Validates ML response against strict schema
  - Comprehensive logging for debugging
  - Configurable timeout and retry limits
- **Error Handling**:
  - Retries on: timeouts, network errors, 5xx responses
  - Fails immediately on: 4xx errors, validation failures

#### 4. **Assessment Controller** (`controllers/assessmentController.js`)
- **Purpose**: Main orchestration for tier assessments
- **Responsibilities**:
  ```
  1. Validate tier number
  2. Check tier prerequisites (e.g., Tier 2 requires Tier 1)
  3. Get user's grade level
  4. Compose final ML payload
  5. Call ML service with retries
  6. Validate ML response
  7. Save to Firestore
  8. Return structured response
  ```
- **Benefit**: Centralizes complex logic; easy to audit and debug

#### 5. **Response Formatter** (`utils/responseFormatter.js`)
- **Purpose**: Formats all responses consistently
- **Formats**:
  - `formatSuccessResponse()` - Success with recommendations
  - `formatErrorResponse()` - Errors with codes
  - `formatTierSubmissionResponse()` - Tier submission confirmation
  - `formatMLUnavailableResponse()` - ML service down
  - `formatTierPrerequisiteError()` - Missing prereq tiers

#### 6. **Assessment Routes** (`routes/assessmentRoutes.js`)
- **New Endpoints**:
  - `POST /assessments/tier/1` - Submit Tier 1
  - `POST /assessments/tier/2` - Submit Tier 2
  - `POST /assessments/tier/3` - Submit Tier 3
  - `GET /assessments/recommendations` - Get latest results
- **Middleware Chain**: 
  ```
  Auth → RateLimit → TierValidator → Controller → ErrorHandler
  ```

#### 7. **Updated Error Handler** (`middleware/errorHandler.js`)
- **Now**: Uses consistent error codes
- **Includes**: 
  - Firebase auth error mapping
  - Rate limit error mapping
  - Firestore error categorization
  - Development vs production error visibility

### Frontend Additions

#### 8. **Assessment Service** (`lib/services/assessment_service.dart`)
- **New Methods**:
  - `submitTier1(gradeLevel, tier1Data)` - Submit Tier 1
  - `submitTier2(gradeLevel, tier2Data)` - Submit Tier 2
  - `submitTier3(gradeLevel, tier3Data)` - Submit Tier 3
  - `getLatestRecommendations()` - Retrieve results
- **Error Handling**: 
  - Extracts error codes for programmatic handling
  - Includes network error handling
  - Timeout handling through HTTP client

## How to Use

### Backend Usage

#### Example: Submitting Tier 1 from Postman/cURL

```bash
curl -X POST http://localhost:5000/api/assessments/tier/1 \
  -H "Authorization: Bearer <JWT_TOKEN>" \
  -H "Content-Type: application/json" \
  -d '{
    "grade_level": "HIGH_SCHOOL",
    "tier_1_data": {
      "education_level": "High School",
      "work_experience": "0-2 years",
      "interests": ["Technology", "Business"],
      "preferred_environment": "Remote",
      "learning_comfort": "Very comfortable"
    }
  }'
```

#### Expected Success Response

```json
{
  "success": true,
  "data": {
    "user_id": "user123",
    "timestamp": "2024-03-27T12:34:56Z",
    "grade_level": "HIGH_SCHOOL",
    "common_insights": {
      "personality_summary": "You are analytically oriented...",
      "red_flags": ["May need to improve communication skills"],
      "disclaimer": "This assessment is based on..."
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
        "resources": ["https://example.com/1"]
      },
      "undergrad": null
    }
  }
}
```

### Flutter Usage

#### In Your Assessment Tier 1 Screen

```dart
import 'package:project/services/assessment_service.dart';

class _AssessmentTier1State extends State<AssessmentTier1> {
  bool _isLoading = false;
  String? _errorMessage;

  Future<void> _submitAssessment() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final recommendations = await AssessmentService.submitTier1(
        gradeLevel: 'HIGH_SCHOOL',
        tier1Data: {
          'education_level': 'High School',
          'work_experience': '0-2 years',
          'interests': ['Technology', 'Business'],
          'preferred_environment': 'Remote',
          'learning_comfort': 'Very comfortable',
          // ... all other tier 1 fields
        },
      );

      // Success! Show recommendations
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Tier 1 submitted successfully!')),
        );
        
        // Navigate to recommendations screen
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => RecommendationsScreen(
              data: recommendations,
            ),
          ),
        );
      }
    } catch (e) {
      final errorMsg = e.toString();
      final errorCode = AssessmentService.getErrorCode(errorMsg);
      final errorText = AssessmentService.getErrorMessage(errorMsg);

      setState(() {
        _errorMessage = errorText;
      });

      // Handle specific errors
      if (errorCode == 'VALIDATION_FAILED') {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Please fill in all required fields')),
        );
      } else if (errorCode == 'ML_TIMEOUT') {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Service is slow, please try again')),
        );
      } else if (errorCode == 'ML_SERVICE_UNAVAILABLE') {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Service is unavailable, try again later')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $errorText')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Tier 1 Assessment')),
      body: Stack(
        children: [
          // ... Your form fields
          
          // Error message
          if (_errorMessage != null)
            Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                _errorMessage!,
                style: TextStyle(color: Colors.red),
              ),
            ),
          
          // Submit button
          ElevatedButton(
            onPressed: _isLoading ? null : _submitAssessment,
            child: _isLoading
              ? CircularProgressIndicator()
              : Text('Submit Tier 1'),
          ),
        ],
      ),
    );
  }
}
```

#### For Tier 2 (requires Tier 1 first)

```dart
Future<void> _submitTier2() async {
  try {
    final recommendations = await AssessmentService.submitTier2(
      gradeLevel: 'HIGH_SCHOOL',
      tier2Data: {
        'technical_skills': ['Python', 'JavaScript'],
        'soft_skills': ['Communication'],
        'career_interests': ['AI'],
        // ... tier 2 fields
      },
    );
    // Show recommendations
  } on Exception catch (e) {
    final errorCode = AssessmentService.getErrorCode(e.toString());
    
    if (errorCode == 'TIER_1_NOT_COMPLETED') {
      // Show: "Please complete Tier 1 first"
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Complete Tier 1 first')),
      );
    }
  }
}
```

## Data Flow Diagram

```
USER COMPLETES TIER 1
         ↓
Flutter Assessment Screen
    ↓
AssessmentService.submitTier1()
    ↓
HTTP POST /api/assessments/tier/1
    ↓
Backend tierValidators.validateTier1()
    ↓ (passed validation)
    ↓
Backend assessmentController.submitTier1()
    ├─ Check prerequisites ✓ (none for Tier 1)
    ├─ Get grade_level from request
    ├─ Compose ML payload via tierService
    ├─ Call ML service with exponential backoff
    ├─ Validate ML response
    ├─ Save to Firestore
    └─ Format success response
    ↓
Return {success: true, data: {...recommendations...}}
    ↓
Flutter receives recommendations
    ↓
Display to user + save locally
```

## Key Features

### 1. Strict Input Validation
- Every request is validated against a schema
- Rejects invalid, incomplete, or extra fields
- Returns clear error messages for each field

### 2. Tier Prerequisites
- Cannot submit Tier 2 without Tier 1
- Cannot submit Tier 3 without Tier 1 AND 2
- Backend enforces this automatically

### 3. ML Service Resilience
- Retries on transient failures (timeouts, network errors)
- Exponential backoff to avoid overwhelming the service
- 10-second timeout per request
- Maximum 2 retries (3 total attempts)
- Does NOT retry on client/validation errors

### 4. Response Validation
- ML response is validated against strict schema
- Rejects responses with missing fields
- Ensures correct recommendation block for grade level
- No malformed data reaches the frontend

### 5. Comprehensive Logging
- Every step is logged with user ID and timestamps
- Includes latency measurements
- Aids in debugging pipeline failures
- Production vs development verbosity

### 6. Consistent Error Handling
- All errors mapped to specific error codes
- Frontend can programmatically handle errors
- Error codes remain stable across changes
- Detailed error messages with context

## Environment Variables

Add to your `.env` files:

### Backend `.env`
```env
# ML Service Configuration
ML_BASE_URL=http://ml-service:8000
ML_TIMEOUT_MS=10000
ML_MAX_RETRIES=2

# Firebase
FIREBASE_DATABASE_URL=...
GOOGLE_APPLICATION_CREDENTIALS=...

# Node Environment
NODE_ENV=development
```

### Flutter (in main.dart or config)
```dart
// For local development (Android emulator)
const String backendUrl = "http://10.0.2.2:5000/api";

// For iOS simulator
const String backendUrl = "http://127.0.0.1:5000/api";

// For production
const String backendUrl = "https://api.yourapp.com/api";
```

## Testing

### Test Tier 1 Submission
```bash
# Terminal 1: Start Backend
cd Backend
npm start

# Terminal 2: Start ML Service (if local)
cd ML
uvicorn app.main:app --reload --port 8000

# Terminal 3: Test with cURL
curl -X POST http://localhost:5000/api/assessments/tier/1 \
  -H "Authorization: Bearer <TOKEN>" \
  -H "Content-Type: application/json" \
  -d @tier1_payload.json
```

### Test Error Handling
```bash
# Missing grade_level
curl -X POST http://localhost:5000/api/assessments/tier/1 \
  -H "Authorization: Bearer <TOKEN>" \
  -H "Content-Type: application/json" \
  -d '{"tier_1_data": {}}'

# Should return 400 with error code VALIDATION_FAILED
```

### Test Tier Prerequisites
```bash
# Try to submit Tier 2 without completing Tier 1
curl -X POST http://localhost:5000/api/assessments/tier/2 \
  -H "Authorization: Bearer <TOKEN>" \
  -H "Content-Type: application/json" \
  -d '{"grade_level": "HIGH_SCHOOL", "tier_2_data": {}}'

# Should return 400 with error code TIER_1_NOT_COMPLETED
```

## Monitoring & Debugging

### Check Backend Logs
```bash
# Look for assessment operations
grep "Tier assessment" backend.log

# Look for ML service calls
grep "ML service" backend.log

# Look for errors
grep "ERROR" backend.log
```

### Common Issues & Solutions

#### Issue: ML_TIMEOUT errors
- ML service is slow or overloaded
- Check ML service logs: `python app/main.py`
- Increase timeout: `ML_TIMEOUT_MS=20000`

#### Issue: TIER_1_NOT_COMPLETED on Tier 2 submission
- User hasn't completed Tier 1
- Check Firestore: `users/{uid}/tier_data/tier_1`
- Ensure Tier 1 was saved successfully

#### Issue: ML_INVALID_RESPONSE
- ML service returned unexpected format
- Check ML service's output schema matches expectations
- Compare with `ML/app/schemas/output/v2.json`

#### Issue: Network errors on emulator
- Android emulator: Use `10.0.2.2` instead of `localhost`
- iOS simulator: Use `127.0.0.1`
- Physical device: Use actual backend IP address

## Next Steps

1. **Update Tier Screens**: Integrate `AssessmentService` into Flutter tier screens
2. **Add Loading States**: Show spinners during submission (3-10 second wait)
3. **Display Results**: Show recommendations in a dedicated screen
4. **Handle Errors**: Map error codes to user-friendly messages
5. **Test End-to-End**: Test full pipeline locally
6. **Deploy ML Service**: Set `ML_BASE_URL` to production ML service
7. **Deploy Backend**: Update backend to production
8. **Deploy Flutter**: Update to use production backend URL

## Documentation

- [Assessment API Reference](./ASSESSMENT_API.md)
- [ML Service README](../ML/README.md)
- [Error Codes](./constants/errorCodes.js)
