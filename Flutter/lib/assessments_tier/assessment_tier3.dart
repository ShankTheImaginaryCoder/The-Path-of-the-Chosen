import 'package:career_app/providers/assessment_api_service.dart';
import 'package:career_app/screens/assessment_result_scree.dart';
import 'package:flutter/material.dart';
import '../widgets/assessment_loading_overlay.dart';

class AssessmentTier3 extends StatefulWidget {
  const AssessmentTier3({super.key});

  @override
  State<AssessmentTier3> createState() => _AssessmentTier3State();
}

class _AssessmentTier3State extends State<AssessmentTier3> {
  int _currentQuestion = 0;
  late PageController _pageController;

  String? selectedLevel;
  List<Map<String, dynamic>> questions = [];
  bool _questionFlowStarted = false;
  bool _isSubmitting = false;
  final Map<int, String> _selectedAnswers = {};
  final TextEditingController _constraintController = TextEditingController();

  // 🔹 LEVEL QUESTIONS

  final List<Map<String, dynamic>> class10Questions = [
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
  ];

  final List<Map<String, dynamic>> class12Questions = [
    {
      'question': 'What is your current stream?',
      'options': ['PCM', 'PCB', 'Commerce', 'Arts'],
      'category': 'Stream',
    },
    {
      'question': 'Are you preparing for competitive exams?',
      'options': ['JEE', 'NEET', 'CUET', 'None'],
      'category': 'Preparation',
    },
  ];

  final List<Map<String, dynamic>> ugQuestions = [
    {
      'question': 'What is your degree?',
      'options': ['B.Tech', 'B.Com', 'B.A', 'Other'],
      'category': 'Academics',
    },
    {
      'question': 'What is your current year?',
      'options': ['1st', '2nd', '3rd', '4th'],
      'category': 'Progress',
    },
  ];

  // 🔥 TIER 3 COMMON QUESTIONS

  final List<Map<String, dynamic>> commonQuestions = [
    {
      'question': 'What category do your main hobbies fall into?',
      'options': [
        'Tech/Gadgets',
        'Problem Solving/Puzzles',
        'Gaming',
        'Exploring/Outdoors',
        'Creative/Arts',
        'Reading/Research',
        'Sports/Athletics'
      ],
      'category': 'Hobbies',
    },
    {
      'question': 'Preferred environment?',
      'options': ['Indoors', 'Outdoors', 'Mix of both'],
      'category': 'Lifestyle',
    },
    {
      'question': 'Your natural role in a group?',
      'options': ['Leadership', 'Helping others', 'Creative', 'Analytical'],
      'category': 'Personality',
    },
    {
      'question': 'How do you prefer to work?',
      'options': ['Independently', 'Team', 'Mix'],
      'category': 'Work Style',
    },
    {
      'question': 'Father\'s occupation?',
      'options': [
        'Business',
        'Government',
        'Private',
        'Agriculture',
        'Not employed',
        'Other'
      ],
      'category': 'Family',
    },
    {
      'question': 'Mother\'s occupation?',
      'options': [
        'Homemaker',
        'Business',
        'Government',
        'Private',
        'Agriculture',
        'Other'
      ],
      'category': 'Family',
    },
    {
      'question': 'Family income?',
      'options': [
        'Below ₹3L',
        '₹3L - ₹8L',
        '₹8L - ₹15L',
        'Above ₹15L'
      ],
      'category': 'Family',
    },
    {
      'question': 'Family expectations?',
      'options': ['High', 'Medium', 'Low'],
      'category': 'Family',
    },
    {
      'question': 'Family preferred career?',
      'options': [
        'Engineering',
        'Medicine',
        'Government Job',
        'Business',
        'Law',
        'CA/Finance',
        'Teaching',
        'None'
      ],
      'category': 'Family',
    },
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _constraintController.dispose();
    super.dispose();
  }

  void _selectAnswer(int optionIndex) {
    setState(() {
      _selectedAnswers[_currentQuestion] =
          questions[_currentQuestion]['options'][optionIndex];
    });
  }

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

  // void _completeAssessment() async {
  //   print("Tier 3 API CALL...");
  //   print(_selectedAnswers);

  //   await Future.delayed(const Duration(seconds: 2));

  //   showDialog(
  //     context: context,
  //     builder: (context) => AlertDialog(
  //       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
  //       title: const Text('Assessment Complete!'),
  //       content: const Text(
  //           'Your Tier 3 assessment has been completed successfully. Final career recommendations are being prepared.'),
  //       actions: [
  //         TextButton(
  //           onPressed: () {
  //             Navigator.pop(context);
  //             Navigator.pop(context);
  //           },
  //           child: const Text(
  //             'Finish',
  //             style: TextStyle(color: Color(0xFF8B5CF6)),
  //           ),
  //         ),
  //       ],
  //     ),
  //   );
  // }
  Future<void> _completeAssessment() async {
    setState(() => _isSubmitting = true);
 
    // Merge constraint detail into answers if applicable
    final answersWithDetail = Map<int, String>.from(_selectedAnswers);
    if (_constraintController.text.trim().isNotEmpty) {
      // find index of constraint question
      final constraintIdx = questions.indexWhere(
          (q) => q['hasTextInput'] == true);
      if (constraintIdx != -1) {
        answersWithDetail[constraintIdx] =
            '${answersWithDetail[constraintIdx]} — ${_constraintController.text.trim()}';
      }
    }
 
    try {
      final result = await AssessmentApiService.submitAssessment(
        tier: 3,
        selectedLevel: selectedLevel ?? '',
        answers: answersWithDetail,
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
          tier: 3,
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
 
  // 🔹 LEVEL SELECTION UI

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
              questions = [...qList, ...commonQuestions];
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

  Widget _buildLevelSelectionActions() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: ElevatedButton(
        onPressed: selectedLevel != null
            ? () {
                setState(() {
                  _currentQuestion = 0;
                  _selectedAnswers.clear();
                  _pageController = PageController();
                  _questionFlowStarted = true;
                });
              }
            : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF8B5CF6),
          disabledBackgroundColor:
              const Color(0xFF8B5CF6).withOpacity(0.4),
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

  // 🔹 QUESTION FLOW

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

        // Questions PageView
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
                    const SizedBox(height: 40),

                    // Answer options
                    ...List.generate(
                      question['options'].length,
                      (optionIndex) {
                        final option = question['options'][optionIndex];
                        final isSelected =
                            _selectedAnswers[index] == option;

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
                                      ? const Color(0xFF8B5CF6)
                                          .withOpacity(0.1)
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isSelected
                                        ? const Color(0xFF8B5CF6)
                                        : const Color(0xFF8B5CF6)
                                            .withOpacity(0.2),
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
                                                decoration:
                                                    const BoxDecoration(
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
                      },
                    ),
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
                  onPressed: !_isSubmitting &&
                          _selectedAnswers.containsKey(_currentQuestion)
                      ? _nextQuestion
                      : null,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: AppBar(
        backgroundColor: const Color(0xFF8B5CF6),
        elevation: 0,
        title: const Text('Tier 3 Assessment'),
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