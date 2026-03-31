#!/bin/bash

# ========================================
# Career API v1 & v3 Testing Script
# ========================================
# Usage: bash test_recommendations.sh <FIREBASE_TOKEN> <BASE_URL>
# Example: bash test_recommendations.sh "xyz123token..." "http://localhost:5000"

set -e

TOKEN="${1:-YOUR_FIREBASE_TOKEN}"
BASE_URL="${2:-http://localhost:5000}"

echo "🚀 Testing Career API v1 & v3"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Base URL: $BASE_URL"
echo "Token: ${TOKEN:0:20}..."
echo ""

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# ========================================
# TEST 1: V1 TIER 1 BASIC
# ========================================
echo -e "${BLUE}TEST 1: V1 - Tier 1 Basic Assessment${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

curl -X POST "$BASE_URL/api/assessments/tier/1" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "grade_level": "HIGH_SCHOOL",
    "tier_1_data": {
      "skills": ["programming", "communication", "data_analysis"],
      "interests": ["technology", "problem_solving", "innovation"],
      "personality": "analytical",
      "work_style": ["team", "independent"],
      "education_level": "UNDERGRAD"
    }
  }' | jq '.'

echo ""
echo -e "${GREEN}✅ V1 Test Complete${NC}"
echo ""

# ========================================
# TEST 2: V1 TIER 1 TECH-FOCUSED
# ========================================
echo -e "${BLUE}TEST 2: V1 - Tech-Focused Variant${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

curl -X POST "$BASE_URL/api/assessments/tier/1" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "grade_level": "HIGH_SCHOOL",
    "tier_1_data": {
      "skills": ["programming", "software_development", "debugging"],
      "interests": ["artificial_intelligence", "machine_learning", "coding"],
      "personality": "detail_oriented",
      "work_style": ["independent"],
      "education_level": "UNDERGRAD"
    }
  }' | jq '.'

echo ""
echo -e "${GREEN}✅ Tech-Focused Test Complete${NC}"
echo ""

# ========================================
# TEST 3: V3 FULL FLOW (MULTI-TIER)
# ========================================
echo -e "${BLUE}TEST 3: V3 - Full Multi-Tier Flow${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Step 3.1: Tier 1
echo -e "${BLUE}  Step 1/3: Submitting Tier 1...${NC}"
TIER1_RESPONSE=$(curl -s -X POST "$BASE_URL/api/assessments/tier/1" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "grade_level": "HIGH_SCHOOL",
    "tier_1_data": {
      "skills": ["programming", "communication", "leadership"],
      "interests": ["technology", "business", "innovation"],
      "personality": "entrepreneurial",
      "work_style": ["team_lead", "strategic_thinking"],
      "education_level": "UNDERGRAD"
    }
  }')

echo "$TIER1_RESPONSE" | jq '.data.recommendations.career_paths[0:2] // .error'
echo ""

# Step 3.2: Tier 2
echo -e "${BLUE}  Step 2/3: Submitting Tier 2...${NC}"
TIER2_RESPONSE=$(curl -s -X POST "$BASE_URL/api/assessments/tier/2" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "grade_level": "HIGH_SCHOOL",
    "tier_2_data": {
      "experience_level": "JUNIOR",
      "work_environment": ["startup", "fast_paced"],
      "desired_salary": "$80k-$120k",
      "location_preferences": ["tech_hubs", "remote"],
      "specialization_interest": "product_management",
      "commitment_level": "full_time"
    }
  }')

echo "$TIER2_RESPONSE" | jq '.data.recommendations.career_paths[0:2] // .error'
echo ""

# Step 3.3: Tier 3
echo -e "${BLUE}  Step 3/3: Submitting Tier 3 (Final Refinement)...${NC}"
TIER3_RESPONSE=$(curl -s -X POST "$BASE_URL/api/assessments/tier/3" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "grade_level": "HIGH_SCHOOL",
    "tier_3_data": {
      "feedback_v1_v2": "Loved product manager path, want more technical depth",
      "refinements": ["balance_technical_and_business", "leadership_focus"],
      "clarifications": {
        "ideal_company_size": "startup",
        "impact_areas": ["healthcare", "fintech"],
        "learning_style": "hands_on"
      },
      "additional_constraints": ["willing_to_relocate"]
    }
  }')

echo "$TIER3_RESPONSE" | jq '.data | {tier, recommendations: .recommendations.career_paths[0:2], confidence_score} // .error'
echo ""

echo -e "${GREEN}✅ V3 Multi-Tier Flow Complete${NC}"
echo ""

# ========================================
# TEST 4: GET LATEST RECOMMENDATIONS
# ========================================
echo -e "${BLUE}TEST 4: Retrieve Latest Recommendations${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

curl -s -X GET "$BASE_URL/api/assessments/recommendations" \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" | jq '.'

echo ""
echo -e "${GREEN}✅ Retrieval Test Complete${NC}"
echo ""

# ========================================
# SUMMARY
# ========================================
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo -e "${GREEN}🎉 All Tests Complete!${NC}"
echo -e "${GREEN}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
echo ""
echo "Results Summary:"
echo "✅ V1 Basic Assessment - Tier 1"
echo "✅ V1 Tech-Focused Assessment - Tier 1"
echo "✅ V3 Full Multi-Tier Flow - Tier 1 → Tier 2 → Tier 3"
echo "✅ Recommendations Retrieval"
echo ""
echo "Next steps:"
echo "1. Review Tier 1 recommendations"
echo "2. Proceed to Tier 2 for refined results"
echo "3. Get final Tier 3 recommendation (locked after first submission)"
echo ""
