import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/providers/app_providers.dart';
import '../controllers/flashcards_controller.dart';

class OcrScannerView extends ConsumerStatefulWidget {
  const OcrScannerView({super.key});

  @override
  ConsumerState<OcrScannerView> createState() => _OcrScannerViewState();
}

class _OcrScannerViewState extends ConsumerState<OcrScannerView> {
  final _textController = TextEditingController();
  final _titleController = TextEditingController();
  final _imagePicker = ImagePicker();
  
  bool _isProcessingOcr = false;
  bool _isGeneratingCards = false;
  String? _ocrError;
  String? _generationError;
  
  // Selected mock preset
  String _selectedPreset = 'None';

  // Preset Mock Notes
  static const Map<String, String> _mockPresets = {
    'Physics: Electromagnetism & Induction': '''Electromagnetic Induction:
- Faraday's Law: Any change in the magnetic environment of a coil of wire will cause a voltage (emf) to be induced in the coil.
- Lenz's Law: The direction of the induced current is such that it opposes the change that created it.
- Magnetic Flux: The product of the magnetic field and the area through which it passes, calculated as Φ = B * A * cos(θ).
- Self-Induction: The induction of an electromotive force in a circuit when the current in that circuit is varied.''',
    'Biology: Photosynthesis Overview': '''Photosynthesis Overview:
- Chloroplast: The organelle where photosynthesis takes place in plant cells.
- Light-Dependent Reactions: Happen in the thylakoid membranes, converting light energy into ATP and NADPH.
- Calvin Cycle: Takes place in the stroma, using carbon dioxide, ATP, and NADPH to produce glucose (sugar).
- Chlorophyll: The green pigment that absorbs light energy for photosynthesis.''',
    'Chemistry: Chemical Bonding': '''Chemical Bonding & Structure:
- Ionic Bond: Formed when one or more electrons are transferred from one atom to another, resulting in electrostatic attraction.
- Covalent Bond: Formed when atoms share one or more pairs of electrons to achieve a stable outer shell.
- Metallic Bond: The attraction between metal cations and a surrounding "sea" of delocalized valence electrons.
- Electronegativity: The measure of the ability of an atom to attract shared electrons in a chemical bond.'''
  };

  @override
  void dispose() {
    _textController.dispose();
    _titleController.dispose();
    super.dispose();
  }

  // Native OCR Processing via Google ML Kit
  Future<void> _processImage(ImageSource source) async {
    setState(() {
      _isProcessingOcr = true;
      _ocrError = null;
    });

    try {
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1920,
        maxHeight: 1080,
      );

      if (pickedFile == null) {
        setState(() {
          _isProcessingOcr = false;
        });
        return;
      }

      // Check for web or desktop where ML Kit is not supported
      if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) {
        setState(() {
          _ocrError = 'Image OCR scanner is only supported on mobile devices (Android/iOS). Please use the mock presets or paste text instead.';
          _isProcessingOcr = false;
        });
        return;
      }

      final inputImage = InputImage.fromFilePath(pickedFile.path);
      final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
      
      final RecognizedText recognizedText = await textRecognizer.processImage(inputImage);
      await textRecognizer.close();

      if (recognizedText.text.trim().isEmpty) {
        setState(() {
          _ocrError = 'No text was found in the selected image. Please try a clearer picture of written notes.';
        });
      } else {
        setState(() {
          _textController.text = recognizedText.text;
          // Set a default title if empty
          if (_titleController.text.trim().isEmpty) {
            _titleController.text = 'Scanned Notes ${DateTime.now().toLocal().toString().split(' ')[0]}';
          }
        });
      }
    } catch (e) {
      setState(() {
        _ocrError = 'Error processing image: $e';
      });
    } finally {
      setState(() {
        _isProcessingOcr = false;
      });
    }
  }

  // Flashcards Generation Workflow via Gemini
  Future<void> _generateFlashcards() async {
    final rawText = _textController.text.trim();
    if (rawText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please scan or paste some notes first.')),
      );
      return;
    }

    String deckTitle = _titleController.text.trim();
    if (deckTitle.isEmpty) {
      deckTitle = 'Flashcard Deck - ${DateTime.now().toLocal().toString().split(' ')[0]}';
    }

    setState(() {
      _isGeneratingCards = true;
      _generationError = null;
    });

    try {
      final geminiService = ref.read(geminiServiceProvider);
      final cardsList = await geminiService.generateFlashcards(rawText);

      if (cardsList.isEmpty) {
        throw Exception('AI generated an empty deck. Try adding more detail to your notes.');
      }

      // Save the generated deck to database via the Controller
      await ref.read(flashcardsControllerProvider.notifier).saveDeck(
        title: deckTitle,
        cardsData: cardsList,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Successfully generated a deck with ${cardsList.length} flashcards!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.of(context).pop(); // Go back to the deck list
      }
    } catch (e) {
      setState(() {
        _generationError = 'Failed to generate flashcards: $e';
      });
    } finally {
      setState(() {
        _isGeneratingCards = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan & Generate Deck'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppConstants.spaceM),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // STEP 1: Source Selection
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppConstants.radiusM),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppConstants.spaceM),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Step 1: Input Study Notes',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.primary,
                          ),
                    ),
                    const SizedBox(height: AppConstants.spaceS),
                    const Text(
                      'Capture written notes with your camera, pick an image, paste text, or use our simulator presets below.',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    const SizedBox(height: AppConstants.spaceM),
                    
                    // Native camera/picker buttons (Visible everywhere, but warns on web/desktop)
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _isProcessingOcr ? null : () => _processImage(ImageSource.camera),
                            icon: const Icon(Icons.camera_alt),
                            label: const Text('Use Camera'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: colorScheme.secondaryContainer,
                              foregroundColor: colorScheme.onSecondaryContainer,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(AppConstants.radiusS),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppConstants.spaceS),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _isProcessingOcr ? null : () => _processImage(ImageSource.gallery),
                            icon: const Icon(Icons.photo_library),
                            label: const Text('Pick Image'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: colorScheme.secondaryContainer,
                              foregroundColor: colorScheme.onSecondaryContainer,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(AppConstants.radiusS),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    
                    const SizedBox(height: AppConstants.spaceM),
                    const Divider(),
                    const SizedBox(height: AppConstants.spaceS),
                    
                    // Mock Preset dropdown (extremely useful for web debugging & presentation)
                    Text(
                      'Web/Desktop Simulator Presets:',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: AppConstants.spaceS),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: AppConstants.spaceS),
                      decoration: BoxDecoration(
                        border: Border.all(color: colorScheme.outline.withValues(alpha: 0.5)),
                        borderRadius: BorderRadius.circular(AppConstants.radiusS),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          isExpanded: true,
                          value: _selectedPreset,
                          items: [
                            const DropdownMenuItem(
                              value: 'None',
                              child: Text('Paste Custom Text / No Preset'),
                            ),
                            ..._mockPresets.keys.map((presetName) {
                              return DropdownMenuItem(
                                value: presetName,
                                child: Text(presetName),
                              );
                            }),
                          ],
                          onChanged: (val) {
                            if (val == null) return;
                            setState(() {
                              _selectedPreset = val;
                              if (val != 'None') {
                                _textController.text = _mockPresets[val] ?? '';
                                _titleController.text = '${val.split(':').first} Deck';
                              }
                            });
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: AppConstants.spaceM),

            // OCR Error displays if any
            if (_ocrError != null) ...[
              Card(
                color: colorScheme.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(AppConstants.spaceM),
                  child: Row(
                    children: [
                      Icon(Icons.warning, color: colorScheme.error),
                      const SizedBox(width: AppConstants.spaceS),
                      Expanded(
                        child: Text(
                          _ocrError!,
                          style: TextStyle(color: colorScheme.onErrorContainer, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppConstants.spaceM),
            ],

            // STEP 2: Review text area
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppConstants.radiusM),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppConstants.spaceM),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Step 2: Review Extracted Notes & Title',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.primary,
                          ),
                    ),
                    const SizedBox(height: AppConstants.spaceM),
                    
                    // Deck Title
                    TextField(
                      controller: _titleController,
                      decoration: const InputDecoration(
                        labelText: 'Deck Title',
                        hintText: 'e.g. Physics Induction Notes',
                      ),
                    ),
                    
                    const SizedBox(height: AppConstants.spaceM),
                    
                    // Extracted Text
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        TextField(
                          controller: _textController,
                          maxLines: 8,
                          keyboardType: TextInputType.multiline,
                          decoration: InputDecoration(
                            labelText: 'Extracted Study Text',
                            hintText: 'Extracted text from OCR will appear here. You can also paste text directly and type/edit here.',
                            alignLabelWithHint: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(AppConstants.radiusS),
                            ),
                          ),
                        ),
                        if (_isProcessingOcr)
                          Container(
                            color: Colors.black12,
                            padding: const EdgeInsets.all(AppConstants.spaceM),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const CircularProgressIndicator(),
                                const SizedBox(height: AppConstants.spaceS),
                                Text(
                                  'Reading handwritten notes...',
                                  style: TextStyle(
                                    color: colorScheme.primary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: AppConstants.spaceM),

            // AI generation error
            if (_generationError != null) ...[
              Card(
                color: colorScheme.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(AppConstants.spaceM),
                  child: Text(
                    _generationError!,
                    style: TextStyle(color: colorScheme.onErrorContainer),
                  ),
                ),
              ),
              const SizedBox(height: AppConstants.spaceM),
            ],

            // STEP 3: Action button to generate
            ElevatedButton.icon(
              onPressed: _isGeneratingCards || _isProcessingOcr ? null : _generateFlashcards,
              icon: _isGeneratingCards 
                  ? const SizedBox(
                      width: 20, 
                      height: 20, 
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.auto_awesome),
              label: Text(_isGeneratingCards ? 'Generating Flashcards...' : 'Generate AI Flashcards'),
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
    );
  }
}
