import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/providers/app_providers.dart';

class CgpaAdvisorView extends ConsumerStatefulWidget {
  const CgpaAdvisorView({super.key});

  @override
  ConsumerState<CgpaAdvisorView> createState() => _CgpaAdvisorViewState();
}

class _CgpaAdvisorViewState extends ConsumerState<CgpaAdvisorView> {
  final _formKey = GlobalKey<FormState>();
  final _currentCgpaController = TextEditingController();
  final _completedCreditsController = TextEditingController();
  final _targetCgpaController = TextEditingController();
  final _totalCreditsController = TextEditingController(text: '120');

  bool _isLoading = false;
  Map<String, dynamic>? _analysisResult;
  String? _errorMessage;

  @override
  void dispose() {
    _currentCgpaController.dispose();
    _completedCreditsController.dispose();
    _targetCgpaController.dispose();
    _totalCreditsController.dispose();
    super.dispose();
  }

  Future<void> _analyze() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _analysisResult = null;
      _errorMessage = null;
    });

    final currentCgpa = double.parse(_currentCgpaController.text);
    final completedCredits = double.parse(_completedCreditsController.text);
    final targetCgpa = double.parse(_targetCgpaController.text);
    final totalCredits = double.parse(_totalCreditsController.text);

    if (completedCredits >= totalCredits) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Completed credits must be less than Total graduation credits.';
      });
      return;
    }

    try {
      final geminiService = ref.read(geminiServiceProvider);
      final jsonResponse = await geminiService.generateCgpaAdvisorPath(
        currentCgpa: currentCgpa,
        completedCredits: completedCredits,
        targetCgpa: targetCgpa,
        totalCredits: totalCredits,
      );

      // Clean markdown code block wraps if returned by the API
      String cleanedResponse = jsonResponse.trim();
      if (cleanedResponse.startsWith('```')) {
        final lines = cleanedResponse.split('\n');
        if (lines.first.contains('json')) {
          cleanedResponse = lines.sublist(1, lines.length - 1).join('\n');
        } else {
          cleanedResponse = lines.sublist(1, lines.length - 1).join('\n');
        }
      }

      final data = jsonDecode(cleanedResponse) as Map<String, dynamic>;
      setState(() {
        _analysisResult = data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to analyze path. Please check your network/key. Details: $e';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppConstants.spaceM),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Input Form Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppConstants.spaceM),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Target Graduation Predictor',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.primary,
                          ),
                    ),
                    const SizedBox(height: AppConstants.spaceM),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _currentCgpaController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'Current CGPA',
                              hintText: 'e.g. 3.20',
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) return 'Required';
                              final val = double.tryParse(value);
                              if (val == null || val < 0.0 || val > 4.0) {
                                return 'Must be 0.0 - 4.0';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: AppConstants.spaceS),
                        Expanded(
                          child: TextFormField(
                            controller: _targetCgpaController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'Target CGPA',
                              hintText: 'e.g. 3.50',
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) return 'Required';
                              final val = double.tryParse(value);
                              if (val == null || val < 0.0 || val > 4.0) {
                                return 'Must be 0.0 - 4.0';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppConstants.spaceS),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _completedCreditsController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Completed Credits',
                              hintText: 'e.g. 60',
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) return 'Required';
                              final val = int.tryParse(value);
                              if (val == null || val < 0) return 'Invalid';
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: AppConstants.spaceS),
                        Expanded(
                          child: TextFormField(
                            controller: _totalCreditsController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Total Required',
                              hintText: 'e.g. 120',
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) return 'Required';
                              final val = int.tryParse(value);
                              if (val == null || val <= 0) return 'Invalid';
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppConstants.spaceM),
                    ElevatedButton.icon(
                      onPressed: _isLoading ? null : _analyze,
                      icon: const Icon(Icons.psychology),
                      label: const Text('Calculate GPA Path'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colorScheme.primary,
                        foregroundColor: colorScheme.onPrimary,
                        padding: const EdgeInsets.symmetric(vertical: AppConstants.spaceM),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppConstants.radiusM),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: AppConstants.spaceM),

          // Loading indicator
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppConstants.spaceXL),
              child: Center(
                child: Column(
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('AI Advisor is calculating target paths...'),
                  ],
                ),
              ),
            ),

          // Error box
          if (_errorMessage != null)
            Card(
              color: colorScheme.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(AppConstants.spaceM),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, color: colorScheme.error),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: TextStyle(color: colorScheme.onErrorContainer, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Analysis Output results
          if (_analysisResult != null) ...[
            _buildResultView(colorScheme),
          ],
        ],
      ),
    );
  }

  Widget _buildResultView(ColorScheme colorScheme) {
    final bool isPossible = _analysisResult!['isPossible'] as bool? ?? false;
    final double requiredGpa = (_analysisResult!['requiredGpa'] as num? ?? 0.0).toDouble();
    final int remainingCredits = _analysisResult!['remainingCredits'] as int? ?? 0;
    final String message = _analysisResult!['message'] as String? ?? '';
    final List<dynamic> semesterPath = _analysisResult!['semesterPath'] as List<dynamic>? ?? [];

    if (!isPossible) {
      return Card(
        color: colorScheme.errorContainer,
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.spaceM),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.cancel, color: colorScheme.error, size: 28),
                  const SizedBox(width: 8),
                  Text(
                    'Target Unachievable',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onErrorContainer,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppConstants.spaceS),
              Text(
                'A mathematically impossible GPA of ${requiredGpa.toStringAsFixed(2)} is required over your remaining $remainingCredits credits to reach this graduation target.',
                style: TextStyle(color: colorScheme.onErrorContainer),
              ),
              const SizedBox(height: 8),
              const Text(
                'Recommendation: Lower your target CGPA or register for additional elective semesters to spread the load.',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Summary Card
        Card(
          color: colorScheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(AppConstants.spaceM),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Required Average GPA',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onPrimaryContainer,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: colorScheme.primary,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '$remainingCredits cr remaining',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  requiredGpa.toStringAsFixed(2),
                  style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onPrimaryContainer,
                      ),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  style: TextStyle(
                    fontSize: 13,
                    color: colorScheme.onPrimaryContainer.withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppConstants.spaceM),

        // Path List Header
        Text(
          'Recommended Semestral Targets',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: AppConstants.spaceS),

        // Semester list cards
        ...List.generate(semesterPath.length, (index) {
          final sem = semesterPath[index] as Map<String, dynamic>;
          final String semName = sem['semesterName'] as String? ?? 'Semester';
          final int credits = sem['credits'] as int? ?? 15;
          final double recommended = (sem['recommendedGpa'] as num? ?? 0.0).toDouble();

          return Card(
            margin: const EdgeInsets.only(bottom: AppConstants.spaceS),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.spaceM,
                vertical: AppConstants.spaceS,
              ),
              child: Row(
                children: [
                  // Icon indicator
                  CircleAvatar(
                    backgroundColor: colorScheme.secondaryContainer,
                    child: Icon(Icons.school, color: colorScheme.onSecondaryContainer, size: 20),
                  ),
                  const SizedBox(width: AppConstants.spaceM),
                  
                  // Text Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          semName,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        Text('$credits credits', style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),

                  // Target GPA Display
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        'Target GPA',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w500),
                      ),
                      Text(
                        recommended.toStringAsFixed(2),
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}
