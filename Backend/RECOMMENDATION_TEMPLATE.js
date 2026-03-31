/**
 * RECOMMENDATION SERVICE TEMPLATE - v1 & v3 Implementation
 * 
 * This is a standalone template that your colleague can use to implement
 * the recommendation logic for v1 (Tier 1) and v3 (Tier 1+2+3).
 * 
 * INSTRUCTIONS:
 * 1. Copy this file to services/recommendationServiceV1V3.js
 * 2. Implement the TODO sections
 * 3. Run tests to validate
 * 4. Integrate with assessmentController.js
 *
 * Key Versions:
 * - v1: Single-tier (tier_1_data only)
 * - v3: Multi-tier (tier_1_data + tier_2_data + tier_3_data)
 */

const logger = require('../utils/logger');
const { db } = require('../config/firebase');

// ========================
// CONFIGURATION
// ========================

const MINIMUM_MATCH_SCORE = 50; // Don't return careers below 50%
const MAX_RECOMMENDATIONS = 10; // Max careers to return
const CAREER_DATABASE_COLLECTION = 'careers'; // Firestore collection

// ========================
// DATA MODELS
// ========================

/**
 * Career object structure from Firestore
 * {
 *   id: string,
 *   title: string,
 *   field: string,
 *   description: string,
 *   skillsRequired: string[],
 *   interests: string[],
 *   educationLevel: string,
 *   salaryRange: string,
 *   growthPotential: string,
 *   tags: string[],
 *   relatedCareers: string[]
 * }
 */

/**
 * Recommendation Response Structure
 * {
 *   career_paths: [
 *     {
 *       career: string,
 *       match_score: number (0-100),
 *       reasoning: string
 *     }
 *   ],
 *   next_steps: string[],
 *   resources: string[],
 *   confidence_score: number (optional for v3)
 * }
 */

// ========================
// MAIN RECOMMENDATION ENGINE
// ========================

/**
 * Generate recommendations for a user based on tier data
 * 
 * @param {object} userData
 * @param {number} tierNumber - 1, 2, or 3
 * @returns {Promise<object>} { career_paths[], next_steps[], resources[], personality_summary }
 */
async function generateRecommendations(userData, tierNumber = 1) {
  try {
    logger.info('Starting recommendation generation', {
      tier: tierNumber,
      uid: userData.uid
    });

    // TODO 1: Fetch all careers from Firestore
    const allCareers = await getAllCareers();
    if (!allCareers || allCareers.length === 0) {
      throw new Error('No careers loaded from database');
    }

    // TODO 2: Score each career based on user data
    const scoredCareers = await scoreCareers(allCareers, userData, tierNumber);

    // TODO 3: Sort by score and filter
    const recommendedCareers = scoredCareers
      .sort((a, b) => b.match_score - a.match_score)
      .filter(c => c.match_score >= MINIMUM_MATCH_SCORE)
      .slice(0, MAX_RECOMMENDATIONS);

    // TODO 4: Generate personalized explanations
    const careerPaths = recommendedCareers.map(career => ({
      career: career.title,
      match_score: Math.round(career.match_score),
      reasoning: career.reasoning,
      path_type: career.path_type // 'high_confidence', 'good_fit', 'explore'
    }));

    // TODO 5: Generate next steps based on tier
    const nextSteps = generateNextSteps(recommendedCareers, tierNumber, userData);

    // TODO 6: Generate resources
    const resources = generateResources(recommendedCareers, tierNumber);

    // TODO 7: Generate personality summary
    const personalitySummary = generatePersonalitySummary(userData);

    // TODO 8: Generate red flags for user
    const redFlags = generateRedFlags(recommendedCareers, userData, tierNumber);

    const result = {
      career_paths: careerPaths,
      next_steps: nextSteps,
      resources: resources,
      personality_summary: personalitySummary,
      red_flags: redFlags
    };

    // Add confidence score for v3
    if (tierNumber === 3) {
      result.confidence_score = calculateConfidenceScore(userData, scoredCareers);
    }

    logger.info('Recommendation generation complete', {
      tier: tierNumber,
      recommendationCount: careerPaths.length,
      topCareer: careerPaths[0]?.career
    });

    return result;

  } catch (err) {
    logger.error('Recommendation generation failed', {
      error: err.message,
      tier: tierNumber
    });
    throw err;
  }
}

// ========================
// HELPER FUNCTIONS
// ========================

/**
 * Fetch all careers from Firestore
 * TODO: Implement this
 */
async function getAllCareers() {
  try {
    const snapshot = await db.collection(CAREER_DATABASE_COLLECTION).get();
    const careers = [];
    
    snapshot.forEach(doc => {
      careers.push({
        id: doc.id,
        ...doc.data()
      });
    });

    return careers;
  } catch (err) {
    logger.error('Failed to fetch careers', { error: err.message });
    throw err;
  }
}

/**
 * Score each career based on user profile
 * 
 * TODO: Implement scoring logic
 * Scoring strategy:
 * - Skill match: +2 per matched skill
 * - Interest match: +1 per matched interest
 * - Education level: +1.5 if matches
 * - Tags/preferences: +0.5 per match
 * 
 * Normalize to 0-100 scale
 */
async function scoreCareers(careers, userData, tierNumber) {
  const scored = [];

  for (const career of careers) {
    let score = 0;
    const reasons = [];

    // ===== TIER 1: Basic Matching =====
    if (tierNumber >= 1 && userData.tier_1_data) {
      const t1 = userData.tier_1_data;
      
      // Skill matching
      const matchedSkills = matchArrays(t1.skills || [], career.skillsRequired || []);
      score += matchedSkills.length * 2;
      if (matchedSkills.length > 0) {
        reasons.push(`Matches ${matchedSkills.join(', ')} skills`);
      }

      // Interest matching
      const matchedInterests = matchArrays(t1.interests || [], career.interests || []);
      score += matchedInterests.length * 1;
      if (matchedInterests.length > 0) {
        reasons.push(`Aligns with ${matchedInterests.join(', ')} interests`);
      }

      // Education level
      if (t1.education_level && career.educationLevel) {
        if (educationLevelMatches(t1.education_level, career.educationLevel)) {
          score += 1.5;
          reasons.push(`Education level matches`);
        }
      }

      // Personality type
      if (t1.personality && career.personality_traits) {
        const personAtMatch = matchArrays([t1.personality], career.personality_traits);
        score += personAtMatch.length * 1.5;
      }
    }

    // ===== TIER 2: Constraints and Experience =====
    if (tierNumber >= 2 && userData.tier_2_data) {
      const t2 = userData.tier_2_data;

      // Experience level
      if (t2.experience_level && career.experienceRequired) {
        if (experienceLevelMatches(t2.experience_level, career.experienceRequired)) {
          score += 1.5;
          reasons.push(`Experience level aligns`);
        }
      }

      // Salary expectations
      if (t2.desired_salary && career.salaryRange) {
        if (salaryMatches(t2.desired_salary, career.salaryRange)) {
          score += 1;
          reasons.push(`Salary range matches expectations`);
        }
      }

      // Work location preference
      if (t2.location_preferences) {
        const matchedLocs = matchArrays(t2.location_preferences, [career.location_type || 'flexible']);
        score += matchedLocs.length * 0.5;
      }

      // Specialization interests
      if (t2.specialization_interest && career.specializations) {
        const specMatch = matchArrays([t2.specialization_interest], career.specializations);
        score += specMatch.length * 2;
        if (specMatch.length > 0) {
          reasons.push(`Offers desired specialization in ${t2.specialization_interest}`);
        }
      }
    }

    // ===== TIER 3: Refinement and Deep Personalization =====
    if (tierNumber >= 3 && userData.tier_3_data) {
      const t3 = userData.tier_3_data;

      // Impact areas
      if (t3.impact_areas && career.impact_areas) {
        const impactMatch = matchArrays(t3.impact_areas, career.impact_areas);
        score += impactMatch.length * 1.5;
        if (impactMatch.length > 0) {
          reasons.push(`Aligns with impact in ${impactMatch.join(', ')}`);
        }
      }

      // Company size preference
      if (t3.company_size_preference && career.typical_company_sizes) {
        const sizeMatch = matchArrays([t3.company_size_preference], career.typical_company_sizes);
        score += sizeMatch.length * 1.5;
        if (sizeMatch.length > 0) {
          reasons.push(`Found in ${t3.company_size_preference} companies`);
        }
      }

      // Learning style
      if (t3.learning_style && career.learning_opportunities) {
        const learningMatch = matchArrays([t3.learning_style], career.learning_opportunities);
        score += learningMatch.length * 1;
      }

      // Refinement tags (user feedback from v1)
      if (t3.refinement_tags && career.tags) {
        const refinementMatch = matchArrays(t3.refinement_tags, career.tags);
        score += refinementMatch.length * 2;
      }
    }

    // Normalize to 0-100
    const normalizedScore = Math.min(100, Math.round(score * 10));

    scored.push({
      ...career,
      match_score: normalizedScore,
      reasoning: reasons.join('. ') || 'Good career fit.',
      path_type: normalizedScore >= 85 ? 'high_confidence' : normalizedScore >= 70 ? 'good_fit' : 'explore'
    });
  }

  return scored;
}

/**
 * Generate next steps based on career recommendations and tier level
 * 
 * TODO: Implement personalized next steps
 */
function generateNextSteps(recommendedCareers, tierNumber, userData) {
  const steps = [];

  if (tierNumber === 1) {
    // Basic next steps for tier 1
    steps.push('Research top recommended careers in detail');
    steps.push('Start learning foundational skills');
    steps.push('Complete Tier 2 assessment for detailed guidance');
  } else if (tierNumber === 2) {
    // Intermediate steps for tier 2
    steps.push('Pursue specialization in recommended areas');
    steps.push('Gain practical experience through projects');
    steps.push('Network with professionals in chosen field');
    steps.push('Consider Tier 3 assessment for final refinement');
  } else if (tierNumber === 3) {
    // Advanced actionable steps for tier 3
    const topCareer = recommendedCareers[0];
    
    if (topCareer) {
      steps.push(`Build portfolio projects in ${topCareer.field}`);
      steps.push(`Apply to roles at: ${topCareer.example_companies?.join(', ') || 'target companies'}`);
      steps.push('Network with professionals via LinkedIn');
    }

    steps.push('Create a 6-month learning plan');
    steps.push('Consider certifications or advanced degrees');
    steps.push('Explore internships or entry-level positions');
  }

  return steps;
}

/**
 * Generate recommended resources/links based on careers and tier
 * 
 * TODO: Implement resource generation
 */
function generateResources(recommendedCareers, tierNumber) {
  const resources = [];

  // Add learning resources
  recommendedCareers.slice(0, 3).forEach(career => {
    if (career.learning_resources) {
      resources.push(...career.learning_resources);
    }
  });

  // Add general resources by tier
  if (tierNumber === 1) {
    resources.push('https://www.linkedin.com/learning - Career exploration');
    resources.push('https://www.indeed.com/career-advice - Career guides');
  } else if (tierNumber === 2) {
    resources.push('https://www.coursera.org - Professional certifications');
    resources.push('https://github.com - Portfolio building');
  } else if (tierNumber === 3) {
    resources.push('https://www.y-combinator.com - Startup opportunities');
    resources.push('https://angel.co - Startup jobs');
    resources.push('https://www.crunchbase.com - Company research');
  }

  // Deduplicate
  return [...new Set(resources)];
}

/**
 * Generate personality summary based on user data
 * 
 * TODO: Implement personality analysis
 */
function generatePersonalitySummary(userData) {
  const traits = [];

  if (userData.tier_1_data?.personality) {
    traits.push(userData.tier_1_data.personality);
  }

  if (userData.tier_2_data?.work_style) {
    traits.push(...userData.tier_2_data.work_style);
  }

  if (userData.tier_3_data?.company_culture) {
    traits.push(userData.tier_3_data.company_culture);
  }

  if (traits.length === 0) {
    return 'You are a versatile professional with diverse career interests.';
  }

  return `You are ${traits.join(', ')} professional with a passion for growth.`;
}

/**
 * Generate warnings/red flags for user
 * 
 * TODO: Implement red flag logic
 */
function generateRedFlags(recommendedCareers, userData, tierNumber) {
  const flags = [];

  if (tierNumber === 3) {
    // Check for work-life balance issues
    if (recommendedCareers[0]?.typical_hours === 'high') {
      flags.push('Top recommendation may involve high work hours - ensure work-life balance');
    }

    // Check for high competition
    if (recommendedCareers[0]?.competition_level === 'high') {
      flags.push('These roles are highly competitive - build a strong portfolio');
    }

    // Check for education requirements mismatch
    const userEd = userData.tier_3_data?.current_education;
    if (userEd && recommendedCareers[0]?.educationRequired && 
        !educationLevelMatches(userEd, recommendedCareers[0].educationRequired)) {
      flags.push('May need additional education or certifications to reach these roles');
    }
  }

  return flags.length > 0 ? flags : ['Keep exploring - there are no major concerns with these paths'];
}

/**
 * Calculate confidence score for v3 recommendations
 * Based on data quality and alignment
 */
function calculateConfidenceScore(userData, allScoredCareers) {
  let confidence = 0.5; // Base confidence

  // More tier data = higher confidence
  if (userData.tier_1_data) confidence += 0.15;
  if (userData.tier_2_data) confidence += 0.15;
  if (userData.tier_3_data) confidence += 0.1;

  // Top recommendation score indicates quality
  if (allScoredCareers.length > 0) {
    const topScore = allScoredCareers[0].match_score;
    confidence += (topScore / 200); // Normalize to add max 0.5
  }

  return Math.min(0.99, confidence);
}

// ========================
// UTILITY FUNCTIONS
// ========================

/**
 * Find matching elements between two arrays (case-insensitive)
 */
function matchArrays(arr1, arr2) {
  if (!arr1 || !arr2) return [];
  
  return arr1.filter(item =>
    arr2.some(target =>
      String(item).toLowerCase().trim() === String(target).toLowerCase().trim()
    )
  );
}

/**
 * Check if education levels are compatible
 * TODO: Implement education level hierarchy
 */
function educationLevelMatches(userLevel, careerLevel) {
  const hierarchy = {
    'HIGH_SCHOOL': 1,
    'SOME_COLLEGE': 2,
    'BACHELORS': 3,
    'MASTERS': 4,
    'PHD': 5
  };

  const userRank = hierarchy[userLevel] || 0;
  const careerRank = hierarchy[careerLevel] || 0;

  // User needs to meet or exceed career requirement
  return userRank >= careerRank;
}

/**
 * Check if experience levels are compatible
 * TODO: Implement experience matching
 */
function experienceLevelMatches(userExp, careerExp) {
  const levels = {
    'ENTRY': 1,
    'JUNIOR': 2,
    'MID': 3,
    'SENIOR': 4,
    'LEAD': 5
  };

  return (levels[userExp] || 0) >= (levels[careerExp] || 0);
}

/**
 * Check if salary is within career range
 * TODO: Implement salary matching
 */
function salaryMatches(userSalary, careerRange) {
  // Simple implementation - can be enhanced
  return true; // Placeholder
}

// ========================
// EXPORTS
// ========================

module.exports = {
  generateRecommendations,
  getAllCareers,
  scoreCareers,
  generateNextSteps,
  generateResources,
  generatePersonalitySummary,
  generateRedFlags,
  calculateConfidenceScore
};
