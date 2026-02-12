import 'package:flutter/material.dart';

class AssessmentTier3 extends StatefulWidget {
  const AssessmentTier3({Key? key}) : super(key: key);

  @override
  State<AssessmentTier3> createState() => _AssessmentTier3State();
}

class _AssessmentTier3State extends State<AssessmentTier3> {
  int _currentQuestion = 0;
  late final PageController _pageController;

  final List<Map<String, dynamic>> _questions = [
    {
      'question': 'How do you envision your role in shaping industry change?',
      'options': [
        'Innovation and technological advancement',
        'Strategic business transformation',
        'Organizational culture and values',
        'Mentoring and developing talent'
      ],
      'category': 'Industry Impact',
    },
    {
      'question': 'What is your approach to risk management and decision-making?',
      'options': [
        'Data-driven with calculated risks',
        'Experience-based with intuition',
        'Consensus-building with stakeholders',
        'Experimental with learning from failures'
      ],
      'category': 'Decision Making',
    },
    {
      'question': 'How do you balance short-term goals with long-term vision?',
      'options': [
        'Strategic planning with quarterly milestones',
        'Flexible adaptation as market changes',
        'Stakeholder alignment and compromise',
        'Big picture thinking over immediate gains'
      ],
      'category': 'Strategic Planning',
    },
    {
      'question': 'What global or societal challenges interest you most?',
      'options': [
        'Sustainability and environmental impact',
        'Social equity and inclusion',
        'Digital transformation',
        'Economic development and poverty reduction'
      ],
      'category': 'Global Perspective',
    },
    {
      'question': 'How do you approach building and maintaining professional networks?',
      'options': [
        'Strategic relationships with key influencers',
        'Active participation in industry communities',
        'Mentorship and knowledge sharing',
        'Cross-functional collaboration'
      ],
      'category': 'Networking',
    },
    {
      'question': 'What drives your pursuit of professional excellence?',
      'options': [
        'Mastery and technical expertise',
        'Leadership and organizational impact',
        'Personal fulfillment and values alignment',
        'Financial success and status'
      ],
      'category': 'Professional Drive',
    },
    {
      'question': 'How do you define success in your career?',
      'options': [
        'Reaching executive leadership positions',
        'Building something meaningful from scratch',
        'Positive impact on people and community',
        'Recognition and legacy'
      ],
      'category': 'Success Definition',
    },
  ];

  final Map<int, String> _selectedAnswers = {};

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _selectAnswer(int optionIndex) {
    setState(() {
      _selectedAnswers[_currentQuestion] =
          _questions[_currentQuestion]['options'][optionIndex];
    });
  }

  void _nextQuestion() {
    if (_currentQuestion < _questions.length - 1) {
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

  void _completeAssessment() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text('Assessment Complete!'),
        content: const Text(
          'Your Tier 3 assessment has been completed successfully. '
          'Executive-level career pathways are being analyzed.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text('View Results'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: AppBar(
        backgroundColor: const Color(0xFF10B981),
        elevation: 0,
        centerTitle: true,
        title: const Text('Tier 3 Assessment'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Question ${_currentQuestion + 1} of ${_questions.length}',
                      ),
                      Text(
                        '${((_currentQuestion + 1) / _questions.length * 100).toStringAsFixed(0)}%',
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  LinearProgressIndicator(
                    value:
                        (_currentQuestion + 1) / _questions.length,
                    minHeight: 6,
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (index) {
                  setState(() {
                    _currentQuestion = index;
                  });
                },
                itemCount: _questions.length,
                itemBuilder: (context, index) {
                  final question = _questions[index];
                  return Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Text(
                          question['category'],
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          question['question'],
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 30),
                        ...List.generate(
                          question['options'].length,
                          (optionIndex) {
                            final option =
                                question['options'][optionIndex];
                            final isSelected =
                                _selectedAnswers[index] == option;

                            return ListTile(
                              title: Text(option),
                              leading: Radio<String>(
                                value: option,
                                groupValue:
                                    _selectedAnswers[index],
                                onChanged: (_) =>
                                    _selectAnswer(optionIndex),
                              ),
                              tileColor: isSelected
                                  ? Colors.green.withOpacity(0.1)
                                  : null,
                            );
                          },
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed:
                          _currentQuestion > 0
                              ? _previousQuestion
                              : null,
                      child: const Text('Previous'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed:
                          _selectedAnswers.containsKey(
                                  _currentQuestion)
                              ? _nextQuestion
                              : null,
                      child: Text(
                        _currentQuestion ==
                                _questions.length - 1
                            ? 'Complete'
                            : 'Next',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
