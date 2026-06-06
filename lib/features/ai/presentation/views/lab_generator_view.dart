import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/providers/app_providers.dart';

class LabGeneratorView extends ConsumerStatefulWidget {
  const LabGeneratorView({super.key});

  @override
  ConsumerState<LabGeneratorView> createState() => _LabGeneratorViewState();
}

class _LabGeneratorViewState extends ConsumerState<LabGeneratorView> {
  int _currentStep = 0;
  final _formKey = GlobalKey<FormState>();

  final _titleController = TextEditingController();
  final _courseController = TextEditingController();
  final _formulasController = TextEditingController();
  final _rawDataController = TextEditingController();
  final _observationsController = TextEditingController();

  bool _isLoading = false;
  String? _generatedReport;
  String? _errorMessage;

  @override
  void dispose() {
    _titleController.dispose();
    _courseController.dispose();
    _formulasController.dispose();
    _rawDataController.dispose();
    _observationsController.dispose();
    super.dispose();
  }

  void _nextStep() {
    if (_currentStep < 2) {
      setState(() {
        _currentStep++;
      });
    }
  }

  void _prevStep() {
    if (_currentStep > 0) {
      setState(() {
        _currentStep--;
      });
    }
  }

  Future<void> _generateReport() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please correct errors before generating.')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _generatedReport = null;
      _errorMessage = null;
    });

    try {
      final geminiService = ref.read(geminiServiceProvider);
      final report = await geminiService.generateLabReport(
        experimentName: _titleController.text.trim(),
        rawData: _rawDataController.text.trim(),
        formulasUsed: _formulasController.text.trim(),
        observations: _observationsController.text.trim(),
      );

      setState(() {
        _generatedReport = report;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to generate report. Details: $e';
        _isLoading = false;
      });
    }
  }

  void _copyToClipboard() {
    if (_generatedReport == null) return;
    Clipboard.setData(ClipboardData(text: _generatedReport!));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Lab report copied to clipboard!')),
    );
  }

  void _reset() {
    setState(() {
      _generatedReport = null;
      _errorMessage = null;
      _currentStep = 0;
    });
    _titleController.clear();
    _courseController.clear();
    _formulasController.clear();
    _rawDataController.clear();
    _observationsController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('AI is compiling & formatting your lab report...'),
            SizedBox(height: 8),
            Text('Evaluating raw formulas, generating tables...', style: TextStyle(fontSize: 12)),
          ],
        ),
      );
    }

    if (_generatedReport != null) {
      return _buildReportPreview(colorScheme);
    }

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.symmetric(vertical: AppConstants.spaceS),
        children: [
          if (_errorMessage != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppConstants.spaceM),
              child: Card(
                color: colorScheme.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(AppConstants.spaceM),
                  child: Text(
                    _errorMessage!,
                    style: TextStyle(color: colorScheme.onErrorContainer, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
          Theme(
            data: Theme.of(context).copyWith(
              colorScheme: colorScheme.copyWith(
                primary: colorScheme.primary,
              ),
            ),
            child: Stepper(
              physics: const ClampingScrollPhysics(),
              currentStep: _currentStep,
              onStepContinue: _currentStep == 2 ? _generateReport : _nextStep,
              onStepCancel: _prevStep,
              controlsBuilder: (context, details) {
                final isLast = _currentStep == 2;
                return Padding(
                  padding: const EdgeInsets.only(top: AppConstants.spaceM),
                  child: Row(
                    children: [
                      ElevatedButton(
                        onPressed: details.onStepContinue,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: colorScheme.primary,
                          foregroundColor: colorScheme.onPrimary,
                        ),
                        child: Text(isLast ? 'Generate Report' : 'Continue'),
                      ),
                      if (_currentStep > 0) ...[
                        const SizedBox(width: AppConstants.spaceS),
                        TextButton(
                          onPressed: details.onStepCancel,
                          child: const Text('Back'),
                        ),
                      ],
                    ],
                  ),
                );
              },
              steps: [
                // Step 1: General
                Step(
                  isActive: _currentStep >= 0,
                  state: _currentStep > 0 ? StepState.complete : StepState.editing,
                  title: const Text('Experiment Details', style: TextStyle(fontWeight: FontWeight.bold)),
                  content: Column(
                    children: [
                      TextFormField(
                        controller: _titleController,
                        decoration: const InputDecoration(
                          labelText: 'Experiment Name',
                          hintText: 'e.g. Verification of Ohm\'s Law',
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: AppConstants.spaceS),
                      TextFormField(
                        controller: _courseController,
                        decoration: const InputDecoration(
                          labelText: 'Course Name / Code',
                          hintText: 'e.g. PHY 102 (Physics Lab)',
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty ? 'Required' : null,
                      ),
                    ],
                  ),
                ),
                // Step 2: Formulas
                Step(
                  isActive: _currentStep >= 1,
                  state: _currentStep > 1 ? StepState.complete : (_currentStep == 1 ? StepState.editing : StepState.indexed),
                  title: const Text('Formulas Used', style: TextStyle(fontWeight: FontWeight.bold)),
                  content: Column(
                    children: [
                      TextFormField(
                        controller: _formulasController,
                        decoration: const InputDecoration(
                          labelText: 'Mathematical Formulas',
                          hintText: 'e.g. V = I * R, R = V / I',
                          helperText: 'Describe physical laws and equations used',
                        ),
                        maxLines: 2,
                        validator: (value) =>
                            value == null || value.trim().isEmpty ? 'Required' : null,
                      ),
                    ],
                  ),
                ),
                // Step 3: Observations & Data
                Step(
                  isActive: _currentStep >= 2,
                  state: _currentStep == 2 ? StepState.editing : StepState.indexed,
                  title: const Text('Observations & Raw Data', style: TextStyle(fontWeight: FontWeight.bold)),
                  content: Column(
                    children: [
                      TextFormField(
                        controller: _rawDataController,
                        decoration: const InputDecoration(
                          labelText: 'Raw Data Values',
                          hintText: 'e.g. Trial 1: V=2V, I=0.2A\nTrial 2: V=4V, I=0.4A',
                        ),
                        maxLines: 4,
                        validator: (value) =>
                            value == null || value.trim().isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: AppConstants.spaceS),
                      TextFormField(
                        controller: _observationsController,
                        decoration: const InputDecoration(
                          labelText: 'Qualitative Observations',
                          hintText: 'e.g. Current increases linearly with Voltage. Minor heating was noted at higher loads.',
                        ),
                        maxLines: 3,
                        validator: (value) =>
                            value == null || value.trim().isEmpty ? 'Required' : null,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportPreview(ColorScheme colorScheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Action toolbar
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppConstants.spaceM,
            vertical: AppConstants.spaceS,
          ),
          color: colorScheme.surfaceContainer,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton.icon(
                onPressed: _reset,
                icon: const Icon(Icons.refresh),
                label: const Text('Create New'),
              ),
              ElevatedButton.icon(
                onPressed: _copyToClipboard,
                icon: const Icon(Icons.copy),
                label: const Text('Copy Markdown'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: colorScheme.primary,
                  foregroundColor: colorScheme.onPrimary,
                ),
              ),
            ],
          ),
        ),

        // Scrollable Markdown Render View
        Expanded(
          child: Markdown(
            data: _generatedReport!,
            selectable: true,
            padding: const EdgeInsets.all(AppConstants.spaceM),
            styleSheet: MarkdownStyleSheet(
              h1: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: colorScheme.primary,
              ),
              h2: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: colorScheme.secondary,
              ),
              h3: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
              p: const TextStyle(fontSize: 14, height: 1.5),
              tableBorder: TableBorder.all(
                color: colorScheme.outlineVariant,
                width: 1.0,
              ),
              tableHead: TextStyle(
                fontWeight: FontWeight.bold,
                color: colorScheme.primary,
              ),
              tableBody: const TextStyle(fontSize: 13),
              code: TextStyle(
                backgroundColor: colorScheme.surfaceContainerHighest,
                fontFamily: 'monospace',
                fontSize: 12,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
