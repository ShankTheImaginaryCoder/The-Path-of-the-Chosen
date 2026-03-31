/**
 * Test script for the tiered /api/recommend endpoint.
 *
 * Usage: node test_tiered_payloads.js
 *
 * Requires the backend server to be running on localhost:5000.
 * Replace AUTH_TOKEN with a valid Firebase JWT for a test user.
 */

const AUTH_TOKEN = process.env.TEST_AUTH_TOKEN || 'YOUR_JWT_TOKEN_HERE';
const API_URL = 'http://localhost:5000/api/recommend';

// ========================
// Test Payloads
// ========================

const validTier1MiddleSchool = {
  grade_level: 'MIDDLE_SCHOOL',
  current_tier_completed: 1,
  tier_data: {
    name: 'Test Student',
    age: 14,
    personality: {
      riasec_code: ['I', 'A'],
      strengths: ['curiosity', 'creativity']
    },
    middle_school_profile: {
      favorite_subjects: ['Science', 'Math'],
      gpa_range: '3.5-4.0',
      extracurriculars: ['Robotics Club']
    }
  }
};

const validTier1HighSchool = {
  grade_level: 'HIGH_SCHOOL',
  current_tier_completed: 1,
  tier_data: {
    name: 'Test HS Student',
    age: 16,
    personality: {
      riasec_code: ['R', 'I', 'E'],
      strengths: ['analytical thinking', 'leadership']
    },
    high_school_profile: {
      stream: 'PCM',
      favorite_subjects: ['Physics', 'Mathematics'],
      gpa_range: '90-95%',
      board: 'CBSE'
    }
  }
};

const validTier2HighSchool = {
  grade_level: 'HIGH_SCHOOL',
  current_tier_completed: 2,
  tier_data: {
    aspirations: {
      short_term: ['score well in JEE'],
      long_term: ['become a software engineer']
    },
    work_style: 'HYBRID',
    mobility: {
      relocation: 'WILLING',
      travel_willingness: true
    },
    risk_appetite: 'MEDIUM'
  }
};

const validTier3HighSchool = {
  grade_level: 'HIGH_SCHOOL',
  current_tier_completed: 3,
  tier_data: {
    clarifications: [
      {
        question_asked: 'You mentioned interest in both engineering and medicine. Which excites you more?',
        user_answer: 'Engineering, especially software and AI.'
      },
      {
        question_asked: 'Are you open to studying abroad?',
        user_answer: 'Yes, but preferably after undergrad.'
      }
    ]
  }
};

const invalidGradeLevel = {
  grade_level: 'DOCTORATE',
  current_tier_completed: 1,
  tier_data: { name: 'Test', age: 25 }
};

const invalidTierCompleted = {
  grade_level: 'HIGH_SCHOOL',
  current_tier_completed: 4,
  tier_data: { name: 'Test', age: 16 }
};

const tier2WithoutTier1 = {
  grade_level: 'UNDERGRAD',
  current_tier_completed: 2,
  tier_data: {
    aspirations: {
      short_term: ['internship'],
      long_term: ['PhD']
    },
    work_style: 'REMOTE',
    mobility: {
      relocation: 'FLEXIBLE'
    }
  }
};

const extraUnknownFields = {
  grade_level: 'MIDDLE_SCHOOL',
  current_tier_completed: 1,
  tier_data: {
    name: 'Test',
    age: 13,
    personality: {
      riasec_code: ['S'],
      strengths: ['empathy']
    },
    middle_school_profile: {
      favorite_subjects: ['Art']
    },
    hacker_field: 'DROP TABLE users;'  // should be rejected
  }
};

const invalidRiasec = {
  grade_level: 'HIGH_SCHOOL',
  current_tier_completed: 1,
  tier_data: {
    name: 'Test',
    age: 17,
    personality: {
      riasec_code: ['X', 'Z'],  // invalid codes
      strengths: ['focus']
    },
    high_school_profile: {
      stream: 'PCM',
      favorite_subjects: ['Chemistry']
    }
  }
};

const invalidClarification = {
  grade_level: 'HIGH_SCHOOL',
  current_tier_completed: 3,
  tier_data: {
    clarifications: [
      { question_asked: '', user_answer: 'yes' },  // empty question
      { user_answer: 'no' }  // missing question_asked
    ]
  }
};

// ========================
// Test Runner
// ========================

const tests = [
  { name: '1. Valid Tier 1 (MIDDLE_SCHOOL)',       payload: validTier1MiddleSchool, expected: [200, 201] },
  { name: '2. Valid Tier 1 (HIGH_SCHOOL)',          payload: validTier1HighSchool,   expected: [200, 201] },
  { name: '3. Valid Tier 2 (HIGH_SCHOOL)',          payload: validTier2HighSchool,   expected: [200, 201] },
  { name: '4. Valid Tier 3 with clarifications',    payload: validTier3HighSchool,   expected: [200, 201] },
  { name: '5. Invalid grade_level',                payload: invalidGradeLevel,      expected: [400] },
  { name: '6. Invalid current_tier_completed (4)', payload: invalidTierCompleted,   expected: [400] },
  { name: '7. Tier 2 without stored Tier 1',       payload: tier2WithoutTier1,      expected: [400] },
  { name: '8. Extra unknown fields in body',       payload: extraUnknownFields,     expected: [400] },
  { name: '9. Invalid RIASEC values',              payload: invalidRiasec,          expected: [400] },
  { name: '10. Invalid clarification structure',   payload: invalidClarification,   expected: [400] },
];

async function runTests() {
  console.log('='.repeat(60));
  console.log('  Tiered Payload Test Suite');
  console.log('='.repeat(60));
  console.log();

  let passed = 0;
  let failed = 0;

  for (const test of tests) {
    try {
      const res = await fetch(API_URL, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'Authorization': `Bearer ${AUTH_TOKEN}`
        },
        body: JSON.stringify(test.payload)
      });

      const body = await res.json().catch(() => ({}));
      const ok = test.expected.includes(res.status);

      if (ok) {
        console.log(`  ✅ ${test.name}  →  ${res.status}`);
        passed++;
      } else {
        console.log(`  ❌ ${test.name}  →  ${res.status} (expected ${test.expected.join('|')})`);
        console.log(`     Response: ${JSON.stringify(body).substring(0, 200)}`);
        failed++;
      }
    } catch (err) {
      console.log(`  ❌ ${test.name}  →  ERROR: ${err.message}`);
      failed++;
    }
  }

  console.log();
  console.log('='.repeat(60));
  console.log(`  Results: ${passed} passed, ${failed} failed, ${tests.length} total`);
  console.log('='.repeat(60));
}

runTests();
