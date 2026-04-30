import 'package:career_app/screens/assessment_result_scree.dart';
import 'package:flutter/material.dart';
import '/providers/assessment_api_service.dart';
import '../widgets/assessment_loading_overlay.dart';

class AssessmentTier1 extends StatefulWidget {
  const AssessmentTier1({super.key});

  @override
  State<AssessmentTier1> createState() => _AssessmentTier1State();
}

class _AssessmentTier1State extends State<AssessmentTier1> {
  int _currentQuestion = 0;
  late PageController _pageController;

  String? selectedLevel;
  List<Map<String, dynamic>> questions = [];
  bool _questionFlowStarted = false;
  bool _isSubmitting = false;

  // ── Answer storage ──────────────────────────────────────────────────────
  final Map<int, String> _selectedAnswers = {};
  final Map<int, List<String>> _multiSelectAnswers = {};
  final Map<int, TextEditingController> _textInputControllers = {};
  final Map<String, TextEditingController> _subjectScoreControllers = {};
  // Controllers for subject_name_scores type (keyed by "q{index}_name{i}" / "q{index}_score{i}")
  final Map<String, TextEditingController> _nameScoreControllers = {};

  // ── Lazy controller helpers ─────────────────────────────────────────────
  TextEditingController _getTextController(int index) {
    return _textInputControllers.putIfAbsent(
        index, () => TextEditingController());
  }

  TextEditingController _getSubjectController(String subject) {
    return _subjectScoreControllers.putIfAbsent(
        subject, () => TextEditingController());
  }

  TextEditingController _getNameScoreController(String key) {
    return _nameScoreControllers.putIfAbsent(
        key, () => TextEditingController());
  }

  // ═══════════════════════════════════════════════════════════════════════
  //  QUESTION SETS
  // ═══════════════════════════════════════════════════════════════════════

  final List<Map<String, dynamic>> class10Questions = [
    // ── Academics ─────────────────────────────────────────────────────────
    {
      'question': 'Which educational board are you in?',
      'options': ['CBSE', 'ICSE', 'State Board', 'IB/IGCSE', 'Other'],
      'category': 'Academics',
    },
    {
      'question': 'What is your overall percentage?',
      'options': ['<60', '60-75', '75-90', '90+'],
      'category': 'Academics',
    },

    // ── Subject Scores (all fields on one page) ───────────────────────────
    {
      'question':
          'Please enter your current marks/grades for your core subjects:',
      'type': 'subject_scores',
      'category': 'Subject Scores',
      'subjects': ['Math', 'Science', 'Social Studies', 'English', 'Second Language'],
    },

    // ── Academic Affinity ─────────────────────────────────────────────────
    {
      'question': 'Select your strongest subject:',
      'type': 'dropdown',
      'category': 'Academic Affinity',
      'options': ['Math', 'Science', 'Social Studies', 'English', 'Second Language'],
    },
    {
      'question': 'Select your weakest subject:',
      'type': 'dropdown',
      'category': 'Academic Affinity',
      'options': ['Math', 'Science', 'Social Studies', 'English', 'Second Language'],
    },

    // ── Career Horizon ────────────────────────────────────────────────────
    {
      'question': 'What is your dream job?',
      'type': 'text_input',
      'category': 'Career Horizon',
    },
    {
      'question': 'Who/What influenced this choice the most?',
      'options': ['Parents', 'Hobby', 'Internet/Media', 'School', 'Undecided'],
      'category': 'Career Horizon',
    },
    {
      'question':
          'Are you open to vocational or polytechnic diploma routes instead of traditional 11th/12th?',
      'options': ['Yes', 'No', 'Maybe'],
      'category': 'Career Horizon',
    },

    // ── Personality ───────────────────────────────────────────────────────
    {
      'question': 'What are your top 3 RIASEC personality types?',
      'type': 'multi_select',
      'category': 'Personality',
      'options': [
        'Realistic (Doers)',
        'Investigative (Thinkers)',
        'Artistic (Creators)',
        'Social (Helpers)',
        'Enterprising (Persuaders)',
        'Conventional (Organizers)',
      ],
      'maxSelect': 3,
    },

    // ── Family Context ────────────────────────────────────────────────────
    {
      'question':
          'Will you be a first-generation college graduate in your family?',
      'options': ['Yes', 'No'],
      'category': 'Family Context',
    },
  ];

  final List<Map<String, dynamic>> class12Questions = [
    // ── Academics ─────────────────────────────────────────────────────────
    {
      'question': 'Which educational board are you in?',
      'options': ['CBSE', 'ICSE', 'State Board', 'Other'],
      'category': 'Academics',
    },
    {
      'question': 'What is your current stream?',
      'options': [
        'PCM',
        'PCB',
        'PCMB',
        'Commerce with Math',
        'Commerce without Math',
        'Arts/Humanities',
      ],
      'category': 'Stream',
    },
    {
      'question': 'What is your expected/current overall percentage?',
      'type': 'text_input',
      'category': 'Academics',
    },

    // ── Subject Scores (top 3, user enters name + score) ──────────────────
    {
      'question':
          'Please enter your scores for your top 3 core subjects:',
      'type': 'subject_name_scores',
      'category': 'Subject Scores',
      'count': 3,
    },

    // ── Preparation & Goals ───────────────────────────────────────────────
    {
      'question': 'Are you actively preparing for any competitive exams?',
      'options': [
        'JEE',
        'NEET',
        'CUET',
        'CLAT',
        'NDA',
        'CA/CS Prep',
        'None',
        'Other',
      ],
      'category': 'Preparation',
    },
    {
      'question': 'What broad career fields are you considering?',
      'type': 'multi_select',
      'category': 'Career Goals',
      'options': [
        'Engineering/IT',
        'Medical/Allied Health',
        'Business/Finance',
        'Arts/Design',
        'Law/Public Service',
        'Undecided',
      ],
      'maxSelect': 2,
    },

    // ── Personality ───────────────────────────────────────────────────────
    {
      'question': 'Select your top 3 RIASEC personality traits:',
      'type': 'multi_select',
      'category': 'Personality',
      'options': [
        'Realistic (Doers)',
        'Investigative (Thinkers)',
        'Artistic (Creators)',
        'Social (Helpers)',
        'Enterprising (Persuaders)',
        'Conventional (Organizers)',
      ],
      'maxSelect': 3,
    },

    // ── Family Context ────────────────────────────────────────────────────
    {
      'question':
          'Will you be a first-generation college graduate in your family?',
      'options': ['Yes', 'No'],
      'category': 'Family Context',
    },
  ];

  final List<Map<String, dynamic>> ugQuestions = [
    // ── Academics ─────────────────────────────────────────────────────────
    {
      'question': 'What is your degree name?',
      'type': 'text_input',
      'category': 'Academics',
    },
    {
      'question': 'What is your specialization / major?',
      'type': 'text_input',
      'category': 'Academics',
    },
    {
      'question': 'What is your current year?',
      'options': ['1st', '2nd', '3rd', '4th', '5th'],
      'category': 'Academics',
    },
    {
      'question': 'What is your current CGPA / percentage?',
      'type': 'text_input',
      'category': 'Academics',
    },

    // ── Experience & Skills ───────────────────────────────────────────────
    {
      'question': 'Have you completed any internships?',
      'options': [
        'Yes - Technical/Domain specific',
        'Yes - Non-technical',
        'No',
      ],
      'category': 'Experience',
    },
    {
      'question': 'How would you rate your Tech / Hard Skills?',
      'type': 'scale',
      'category': 'Skills',
      'min': 1,
      'max': 5,
      'labels': ['Beginner', 'Basic', 'Intermediate', 'Advanced', 'Expert'],
    },
    {
      'question': 'How would you rate your Soft Skills (Communication, Teamwork)?',
      'type': 'scale',
      'category': 'Skills',
      'min': 1,
      'max': 5,
      'labels': ['Beginner', 'Basic', 'Intermediate', 'Advanced', 'Expert'],
    },

    // ── Post-Graduation Goal ──────────────────────────────────────────────
    {
      'question': 'What is your immediate primary goal?',
      'options': [
        'Campus Placement',
        'Off-Campus Job search',
        'Masters (Domestic)',
        'Masters (Abroad)',
        'Start a Business',
        'Govt Exam Prep',
        'Undecided',
      ],
      'category': 'Career Goals',
    },

    // ── Personality ───────────────────────────────────────────────────────
    {
      'question': 'Select your top 3 RIASEC personality traits:',
      'type': 'multi_select',
      'category': 'Personality',
      'options': [
        'Realistic (Doers)',
        'Investigative (Thinkers)',
        'Artistic (Creators)',
        'Social (Helpers)',
        'Enterprising (Persuaders)',
        'Conventional (Organizers)',
      ],
      'maxSelect': 3,
    },
  ];

  // ═══════════════════════════════════════════════════════════════════════
  //  LIFECYCLE
  // ═══════════════════════════════════════════════════════════════════════

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    for (final c in _textInputControllers.values) {
      c.dispose();
    }
    for (final c in _subjectScoreControllers.values) {
      c.dispose();
    }
    for (final c in _nameScoreControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  // ═══════════════════════════════════════════════════════════════════════
  //  ANSWER HELPERS
  // ═══════════════════════════════════════════════════════════════════════

  void _selectAnswer(int optionIndex) {
    setState(() {
      _selectedAnswers[_currentQuestion] =
          questions[_currentQuestion]['options'][optionIndex];
    });
  }

  void _toggleMultiSelect(int questionIndex, String option, int maxSelect) {
    setState(() {
      final list =
          _multiSelectAnswers.putIfAbsent(questionIndex, () => <String>[]);
      if (list.contains(option)) {
        list.remove(option);
      } else if (list.length < maxSelect) {
        list.add(option);
      }
    });
  }

  /// Unified check: can the user proceed from the current question?
  bool _canProceed() {
    if (questions.isEmpty) return false;
    final q = questions[_currentQuestion];
    final type = (q['type'] as String?) ?? 'mcq';

    switch (type) {
      case 'subject_scores':
        final subjects = (q['subjects'] as List<dynamic>?) ?? [];
        return subjects.every((s) =>
            _getSubjectController(s as String).text.trim().isNotEmpty);

      case 'subject_name_scores':
        final count = (q['count'] as int?) ?? 3;
        for (int i = 0; i < count; i++) {
          final nameCtrl = _getNameScoreController('q${_currentQuestion}_name$i');
          final scoreCtrl = _getNameScoreController('q${_currentQuestion}_score$i');
          if (nameCtrl.text.trim().isEmpty || scoreCtrl.text.trim().isEmpty) {
            return false;
          }
        }
        return true;

      case 'dropdown':
        return _selectedAnswers.containsKey(_currentQuestion);

      case 'text_input':
        return _getTextController(_currentQuestion).text.trim().isNotEmpty;

      case 'multi_select':
        return (_multiSelectAnswers[_currentQuestion]?.isNotEmpty) == true;

      case 'scale':
        return _selectedAnswers.containsKey(_currentQuestion);

      default: // mcq
        return _selectedAnswers.containsKey(_currentQuestion);
    }
  }

  // ═══════════════════════════════════════════════════════════════════════
  //  NAVIGATION
  // ═══════════════════════════════════════════════════════════════════════

  void _nextQuestion() {
    if (_currentQuestion < questions.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      _completeAssessment();
    }
  }

  void _previousQuestion() {
    if (_currentQuestion > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  // ═══════════════════════════════════════════════════════════════════════
  //  SUBMIT
  // ═══════════════════════════════════════════════════════════════════════

  Future<void> _completeAssessment() async {
    setState(() => _isSubmitting = true);

    // Merge all answer types into a single map for the API
    final mergedAnswers = Map<int, String>.from(_selectedAnswers);

    for (int i = 0; i < questions.length; i++) {
      final q = questions[i];
      final type = (q['type'] as String?) ?? 'mcq';

      switch (type) {
        case 'subject_scores':
          final subjects = (q['subjects'] as List<dynamic>?) ?? [];
          final scores = subjects
              .map((s) => '$s: ${_getSubjectController(s as String).text.trim()}')
              .join(', ');
          mergedAnswers[i] = scores;
          break;

        case 'subject_name_scores':
          final count = (q['count'] as int?) ?? 3;
          final pairs = <String>[];
          for (int j = 0; j < count; j++) {
            final name = _getNameScoreController('q${i}_name$j').text.trim();
            final score = _getNameScoreController('q${i}_score$j').text.trim();
            if (name.isNotEmpty) pairs.add('$name: $score');
          }
          mergedAnswers[i] = pairs.join(', ');
          break;

        case 'text_input':
          mergedAnswers[i] = _getTextController(i).text.trim();
          break;

        case 'multi_select':
          mergedAnswers[i] =
              (_multiSelectAnswers[i] ?? []).join(', ');
          break;

        // dropdown & mcq are already in _selectedAnswers
      }
    }

    try {
      final result = await AssessmentApiService.submitAssessment(
        tier: 1,
        selectedLevel: selectedLevel ?? '',
        answers: mergedAnswers,
        questions: questions,
      );
      if (!mounted) return;
      _navigateToResults(result);
    } on AssessmentApiException catch (e) {
      if (!mounted) return;
      _showErrorSnackbar(
          'API failed (${e.statusCode}). Showing temporary dummy results.');
      _navigateToResults(_buildTemporaryDummyResult());
    } catch (_) {
      if (!mounted) return;
      _showErrorSnackbar('API failed. Showing temporary dummy results.');
      _navigateToResults(_buildTemporaryDummyResult());
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _navigateToResults(Map<String, dynamic> result) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => AssessmentResultsScreen(
          result: result,
          tier: 1,
          selectedLevel: selectedLevel ?? '',
        ),
      ),
    );
  }

  // Temporary fallback payload for API failures. Remove after backend is stable.
  Map<String, dynamic> _buildTemporaryDummyResult() {
    return {
      'middle_school_recommendations': {
        'stream_suggestions': [
          {'stream': 'Science (PCM)', 'favorability_percentage': 84},
          {'stream': 'Commerce', 'favorability_percentage': 70},
        ],
        'career_cards': [
          {
            'title': 'Software Engineer',
            'salary_estimate': 'INR 6L - 12L per year',
            'description':
                'Build apps and systems with strong problem-solving and tech skills.',
            'skills_alignment':
                'Good logical thinking and interest in technology.',
            'family_compatibility_score': 82,
          }
        ],
        'rationale':
            'Temporary middle-school fallback result shown because the API request failed.',
      },
      'high_school_recommendations': {
        'pathway_suggestions': [
          'Engineering',
          'Computer Applications',
          'Design',
        ],
        'exam_suggestions': [
          {
            'exam_name': 'JEE Main',
            'confidence_score': 76,
            'note': 'Consider this if you enjoy math and structured prep.',
          }
        ],
        'recommended_careers': [
          'Software Engineer',
          'Data Analyst',
          'UI/UX Designer',
        ],
        'rationale':
            'Temporary high-school fallback result shown because the API request failed.',
      },
      'undergrad_recommendations': {
        'domain_focus': 'Technology and digital products',
        'recommended_careers': [
          'Software Engineer',
          'Data Analyst',
          'UI/UX Designer',
        ],
        'skills_needed': [
          'Communication',
          'Problem solving',
          'Basic coding',
        ],
        'pathway_next_step':
            'Take one beginner project and one aptitude mock test this month.',
        'rationale':
            'Temporary undergrad fallback result shown because the API request failed.',
      },
      'fallback_source': 'temporary_local_dummy',
    };
  }

  void _showErrorSnackbar(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: const Color(0xFFEF4444),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }

  // ═══════════════════════════════════════════════════════════════════════
  //  LEVEL SELECTION UI
  // ═══════════════════════════════════════════════════════════════════════

  Widget _buildLevelSelection() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFF8B5CF6).withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              'Getting Started',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFF8B5CF6),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Select Your Level',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1F2937),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Choose the option that best describes your current academic stage.',
            style: TextStyle(
              fontSize: 14,
              color: Color(0xFF6B7280),
            ),
          ),
          const SizedBox(height: 32),
          _levelButton('10th Grade', class10Questions),
          _levelButton('12th Grade', class12Questions),
          _levelButton('Undergraduate', ugQuestions),
        ],
      ),
    );
  }

  Widget _levelButton(String title, List<Map<String, dynamic>> qList) {
    final bool isSelected = selectedLevel == title;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            setState(() {
              selectedLevel = title;
              questions = qList;
            });
          },
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isSelected
                  ? const Color(0xFF8B5CF6).withOpacity(0.1)
                  : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected
                    ? const Color(0xFF8B5CF6)
                    : const Color(0xFF8B5CF6).withOpacity(0.2),
                width: isSelected ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFF8B5CF6)
                          : const Color(0xFF9CA3AF),
                      width: 2,
                    ),
                  ),
                  child: isSelected
                      ? Center(
                          child: Container(
                            width: 10,
                            height: 10,
                            decoration: const BoxDecoration(
                              color: Color(0xFF8B5CF6),
                              shape: BoxShape.circle,
                            ),
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight:
                        isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: const Color(0xFF1F2937),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  //  QUESTION FLOW
  // ═══════════════════════════════════════════════════════════════════════

  Widget _buildQuestionFlow() {
    return Column(
      children: [
        // Progress Bar
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Question ${_currentQuestion + 1} of ${questions.length}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                  Text(
                    '${((_currentQuestion + 1) / questions.length * 100).toStringAsFixed(0)}%',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF8B5CF6),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: (_currentQuestion + 1) / questions.length,
                  minHeight: 6,
                  backgroundColor:
                      const Color(0xFF8B5CF6).withOpacity(0.2),
                  valueColor:
                      const AlwaysStoppedAnimation(Color(0xFF8B5CF6)),
                ),
              ),
            ],
          ),
        ),

        // Questions
        Expanded(
          child: PageView.builder(
            controller: _pageController,
            physics: const NeverScrollableScrollPhysics(),
            onPageChanged: (index) {
              setState(() {
                _currentQuestion = index;
              });
            },
            itemCount: questions.length,
            itemBuilder: (context, index) {
              final question = questions[index];
              final type = (question['type'] as String?) ?? 'mcq';

              return SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Category chip
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF8B5CF6).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        question['category'],
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF8B5CF6),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Question text
                    Text(
                      question['question'],
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1F2937),
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 28),

                    // ── Type-specific content ─────────────────────────
                    if (type == 'subject_scores')
                      _buildSubjectScoresInput(question)
                    else if (type == 'subject_name_scores')
                      _buildSubjectNameScoresInput(question, index)
                    else if (type == 'dropdown')
                      _buildDropdownInput(question, index)
                    else if (type == 'text_input')
                      _buildTextInput(index)
                    else if (type == 'multi_select')
                      _buildMultiSelectInput(question, index)
                    else if (type == 'scale')
                      _buildScaleInput(question, index)
                    else
                      _buildMCQOptions(question, index),
                  ],
                ),
              );
            },
          ),
        ),

        // Navigation Buttons
        Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed:
                      _currentQuestion > 0 ? _previousQuestion : null,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: Color(0xFF8B5CF6)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Previous',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF8B5CF6),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: _canProceed() ? _nextQuestion : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF8B5CF6),
                    disabledBackgroundColor:
                        const Color(0xFF8B5CF6).withOpacity(0.4),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isSubmitting &&
                          _currentQuestion == questions.length - 1
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : Text(
                          _currentQuestion == questions.length - 1
                              ? 'Complete'
                              : 'Next',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  //  QUESTION TYPE BUILDERS
  // ═══════════════════════════════════════════════════════════════════════

  // ── MCQ (default) ───────────────────────────────────────────────────────
  Widget _buildMCQOptions(Map<String, dynamic> question, int index) {
    final options = question['options'] as List<dynamic>;
    return Column(
      children: List.generate(options.length, (optionIndex) {
        final option = options[optionIndex].toString();
        final isSelected = _selectedAnswers[index] == option;

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => _selectAnswer(optionIndex),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFF8B5CF6).withOpacity(0.1)
                      : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF8B5CF6)
                        : const Color(0xFF8B5CF6).withOpacity(0.2),
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected
                              ? const Color(0xFF8B5CF6)
                              : const Color(0xFF9CA3AF),
                          width: 2,
                        ),
                      ),
                      child: isSelected
                          ? Center(
                              child: Container(
                                width: 10,
                                height: 10,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF8B5CF6),
                                  shape: BoxShape.circle,
                                ),
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        option,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: const Color(0xFF1F2937),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  // ── Subject Scores (all subjects + text fields on one page) ─────────────
  Widget _buildSubjectScoresInput(Map<String, dynamic> question) {
    final subjects = (question['subjects'] as List<dynamic>?) ?? [];

    return Column(
      children: subjects.map((subject) {
        final subjectStr = subject as String;
        final controller = _getSubjectController(subjectStr);

        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Row(
            children: [
              SizedBox(
                width: 120,
                child: Text(
                  subjectStr,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1F2937),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: controller,
                  onChanged: (_) => setState(() {}),
                  keyboardType: TextInputType.text,
                  decoration: InputDecoration(
                    hintText: 'e.g. 85 or A+',
                    hintStyle: const TextStyle(
                      color: Color(0xFF9CA3AF),
                      fontSize: 14,
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: const Color(0xFF8B5CF6).withOpacity(0.3),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: Color(0xFF8B5CF6),
                        width: 2,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  // ── Subject Name + Score Pairs (user enters both name and score) ────────
  Widget _buildSubjectNameScoresInput(Map<String, dynamic> question, int index) {
    final count = (question['count'] as int?) ?? 3;

    return Column(
      children: List.generate(count, (i) {
        final nameCtrl = _getNameScoreController('q${index}_name$i');
        final scoreCtrl = _getNameScoreController('q${index}_score$i');

        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Row(
            children: [
              // Subject name
              Expanded(
                flex: 3,
                child: TextField(
                  controller: nameCtrl,
                  onChanged: (_) => setState(() {}),
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    hintText: 'Subject ${i + 1}',
                    hintStyle: const TextStyle(
                      color: Color(0xFF9CA3AF), fontSize: 14),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: const Color(0xFF8B5CF6).withOpacity(0.3)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: Color(0xFF8B5CF6), width: 2),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Score
              Expanded(
                flex: 2,
                child: TextField(
                  controller: scoreCtrl,
                  onChanged: (_) => setState(() {}),
                  keyboardType: TextInputType.text,
                  decoration: InputDecoration(
                    hintText: 'Score',
                    hintStyle: const TextStyle(
                      color: Color(0xFF9CA3AF), fontSize: 14),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: const Color(0xFF8B5CF6).withOpacity(0.3)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: Color(0xFF8B5CF6), width: 2),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  // ── Dropdown ────────────────────────────────────────────────────────────
  Widget _buildDropdownInput(Map<String, dynamic> question, int index) {
    final options = (question['options'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        [];
    final selected = _selectedAnswers[index];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: const Color(0xFF8B5CF6).withOpacity(0.3),
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          hint: const Text(
            'Select an option',
            style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 15),
          ),
          value: selected,
          icon: const Icon(Icons.keyboard_arrow_down_rounded,
              color: Color(0xFF8B5CF6)),
          items: options
              .map((opt) => DropdownMenuItem<String>(
                    value: opt,
                    child: Text(
                      opt,
                      style: const TextStyle(
                          fontSize: 15, color: Color(0xFF1F2937)),
                    ),
                  ))
              .toList(),
          onChanged: (val) {
            if (val != null) {
              setState(() {
                _selectedAnswers[index] = val;
              });
            }
          },
        ),
      ),
    );
  }

  // ── Text Input ──────────────────────────────────────────────────────────
  Widget _buildTextInput(int index) {
    final controller = _getTextController(index);

    return TextField(
      controller: controller,
      onChanged: (_) => setState(() {}),
      textCapitalization: TextCapitalization.words,
      decoration: InputDecoration(
        hintText: 'Type your answer here...',
        hintStyle: const TextStyle(
          color: Color(0xFF9CA3AF),
          fontSize: 15,
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.all(16),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: const Color(0xFF8B5CF6).withOpacity(0.3),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: Color(0xFF8B5CF6),
            width: 2,
          ),
        ),
      ),
    );
  }

  // ── Multi-select (chip-style, up to maxSelect) ──────────────────────────
  Widget _buildMultiSelectInput(Map<String, dynamic> question, int index) {
    final options = (question['options'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        [];
    final maxSelect = (question['maxSelect'] as int?) ?? 3;
    final selected = _multiSelectAnswers[index] ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Select up to $maxSelect options',
          style: TextStyle(
            fontSize: 13,
            color: const Color(0xFF6B7280),
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: options.map((option) {
            final isChosen = selected.contains(option);
            return GestureDetector(
              onTap: () => _toggleMultiSelect(index, option, maxSelect),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: isChosen
                      ? const Color(0xFF8B5CF6).withOpacity(0.12)
                      : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isChosen
                        ? const Color(0xFF8B5CF6)
                        : const Color(0xFF8B5CF6).withOpacity(0.2),
                    width: isChosen ? 2 : 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isChosen
                          ? Icons.check_circle_rounded
                          : Icons.circle_outlined,
                      color: isChosen
                          ? const Color(0xFF8B5CF6)
                          : const Color(0xFF9CA3AF),
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      option,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight:
                            isChosen ? FontWeight.w600 : FontWeight.w500,
                        color: const Color(0xFF1F2937),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
        if (selected.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            '${selected.length} of $maxSelect selected',
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF8B5CF6),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );
  }

  // ── Scale (1–N rating with labels) ──────────────────────────────────────
  Widget _buildScaleInput(Map<String, dynamic> question, int index) {
    final minVal = (question['min'] as int?) ?? 1;
    final maxVal = (question['max'] as int?) ?? 5;
    final labels = (question['labels'] as List<dynamic>?);
    final count = maxVal - minVal + 1;
    final selectedStr = _selectedAnswers[index];
    final selectedVal = selectedStr != null ? int.tryParse(selectedStr) : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Scale buttons
        Row(
          children: List.generate(count, (i) {
            final val = minVal + i;
            final isSelected = selectedVal == val;

            return Expanded(
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedAnswers[index] = val.toString();
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: EdgeInsets.only(right: i < count - 1 ? 8 : 0),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFF8B5CF6)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFF8B5CF6)
                          : const Color(0xFF8B5CF6).withOpacity(0.25),
                      width: isSelected ? 2 : 1,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: const Color(0xFF8B5CF6).withOpacity(0.25),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            )
                          ]
                        : [],
                  ),
                  child: Center(
                    child: Text(
                      '$val',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: isSelected
                            ? Colors.white
                            : const Color(0xFF1F2937),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),

        // Labels row
        if (labels != null && labels.length == count) ...[
          const SizedBox(height: 10),
          Row(
            children: List.generate(count, (i) {
              final val = minVal + i;
              final isSelected = selectedVal == val;
              return Expanded(
                child: Center(
                  child: Text(
                    labels[i].toString(),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected
                          ? const Color(0xFF8B5CF6)
                          : const Color(0xFF9CA3AF),
                    ),
                  ),
                ),
              );
            }),
          ),
        ],

        // Selected label highlight
        if (selectedVal != null && labels != null) ...[
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF8B5CF6).withOpacity(0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              'You selected: $selectedVal — ${labels[selectedVal - minVal]}',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF8B5CF6),
              ),
            ),
          ),
        ],
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════
  //  LEVEL SELECTION BOTTOM BUTTON
  // ═══════════════════════════════════════════════════════════════════════

  Widget _buildLevelSelectionActions() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: ElevatedButton(
        onPressed: selectedLevel != null
            ? () {
                setState(() {
                  _currentQuestion = 0;
                  _selectedAnswers.clear();
                  _multiSelectAnswers.clear();
                  _textInputControllers.forEach((_, c) => c.clear());
                  _subjectScoreControllers.forEach((_, c) => c.clear());
                  _nameScoreControllers.forEach((_, c) => c.clear());
                  _pageController = PageController();
                  _questionFlowStarted = true;
                });
              }
            : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF8B5CF6),
          minimumSize: const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: const Text(
          'Continue',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: AppBar(
        backgroundColor: const Color(0xFF8B5CF6),
        elevation: 0,
        title: const Text('Tier 1 Assessment'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Stack(
          children: [
            !_questionFlowStarted
                ? Column(
                    children: [
                      Expanded(child: _buildLevelSelection()),
                      _buildLevelSelectionActions(),
                    ],
                  )
                : _buildQuestionFlow(),
            if (_isSubmitting) const AssessmentLoadingOverlay(),
          ],
        ),
      ),
    );
  }
}