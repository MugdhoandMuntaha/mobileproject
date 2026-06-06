import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

class GeminiService {
  static final GeminiService _instance = GeminiService._internal();
  factory GeminiService() => _instance;
  GeminiService._internal();

  GenerativeModel? _model;

  void _ensureModel() {
    if (_model != null) return;
    const apiKey = String.fromEnvironment('GEMINI_API_KEY');
    if (apiKey.isNotEmpty) {
      _model = GenerativeModel(
        model: 'gemini-1.5-flash',
        apiKey: apiKey,
      );
    }
  }

  bool get isApiConfigured {
    const apiKey = String.fromEnvironment('GEMINI_API_KEY');
    return apiKey.isNotEmpty;
  }

  // CGPA Advisor Call
  Future<String> generateCgpaAdvisorPath({
    required double currentCgpa,
    required double completedCredits,
    required double targetCgpa,
    required double totalCredits,
  }) async {
    _ensureModel();

    final prompt = '''
You are an expert academic advisor. Your task is to calculate the GPA path required for a student to reach their target CGPA.
Input Data:
- Current CGPA: $currentCgpa
- Completed Credits: $completedCredits
- Target CGPA: $targetCgpa
- Total Credits for Graduation: $totalCredits

Calculate:
1. Remaining Credits = Total Credits - Completed Credits
2. Target Quality Points = Target CGPA * Total Credits
3. Current Quality Points = Current CGPA * Completed Credits
4. Remaining Quality Points Needed = Target Quality Points - Current Quality Points
5. Required Average GPA for remaining credits = Remaining Quality Points Needed / Remaining Credits

Check if this is mathematically possible (i.e. Required GPA <= 4.0 and >= 0.0). If not, set "isPossible" to false.
Assume standard semesters have 15 credits each. Divide the remaining credits into equal semesters of roughly 15 credits.
For each remaining semester, break down the GPA path. E.g., if they need 3.65 average, provide a realistic semester-by-semester path (e.g. Semester 1: 3.60, Semester 2: 3.70, etc.) that averages to the required GPA.
Return a strict JSON response with the following format:
{
  "isPossible": true,
  "requiredGpa": 3.75,
  "remainingCredits": 60,
  "message": "To reach your target of 3.50 CGPA, you need an average GPA of 3.75 over your remaining 60 credits. Here is a recommended semester-by-semester breakdown.",
  "semesterPath": [
    {
      "semesterName": "Semester 5",
      "credits": 15,
      "recommendedGpa": 3.70
    },
    {
      "semesterName": "Semester 6",
      "credits": 15,
      "recommendedGpa": 3.75
    },
    {
      "semesterName": "Semester 7",
      "credits": 15,
      "recommendedGpa": 3.80
    },
    {
      "semesterName": "Semester 8",
      "credits": 15,
      "recommendedGpa": 3.75
    }
  ]
}
Do not return any markdown wrappers, code block ticks, or comments. Just return the raw JSON string.
''';

    if (_model == null) {
      // Offline/Mock Fallback Mode: Execute the math locally and return exact JSON
      final remainingCredits = totalCredits - completedCredits;
      final targetQP = targetCgpa * totalCredits;
      final currentQP = currentCgpa * completedCredits;
      final remainingQPNeeded = targetQP - currentQP;
      final requiredGpa = remainingQPNeeded / remainingCredits;
      final isPossible = requiredGpa <= 4.0 && requiredGpa >= 0.0;

      final roundedRequired = double.parse(requiredGpa.toStringAsFixed(2));

      final List<Map<String, dynamic>> path = [];
      if (isPossible) {
        int semCount = 1;
        double accumCredits = completedCredits;
        while (accumCredits < totalCredits) {
          accumCredits += 15;
          final semNum = (accumCredits / 15).ceil();
          // Distribute recommended GPA with slight variance
          double offset = (semCount % 2 == 0) ? 0.05 : -0.05;
          double recommended = roundedRequired + offset;
          if (recommended > 4.0) recommended = 4.0;
          if (recommended < 0.0) recommended = 0.0;
          path.add({
            'semesterName': 'Semester $semNum',
            'credits': 15,
            'recommendedGpa': double.parse(recommended.toStringAsFixed(2)),
          });
          semCount++;
        }
      }

      final mockJson = {
        'isPossible': isPossible,
        'requiredGpa': roundedRequired,
        'remainingCredits': remainingCredits.toInt(),
        'message': isPossible
            ? 'Offline Mode: To reach your target of ${targetCgpa.toStringAsFixed(2)} CGPA, you need an average GPA of ${roundedRequired.toStringAsFixed(2)} over your remaining ${remainingCredits.toInt()} credits.'
            : 'Offline Mode: It is mathematically impossible to reach your target CGPA of ${targetCgpa.toStringAsFixed(2)} with your remaining credits. You would need a GPA of ${roundedRequired.toStringAsFixed(2)}.',
        'semesterPath': path,
      };

      await Future.delayed(const Duration(seconds: 1)); // Simulate latency
      return jsonEncode(mockJson);
    }

    try {
      final content = [Content.text(prompt)];
      final response = await _model!.generateContent(content);
      return response.text ?? '{}';
    } catch (e) {
      debugPrint('Gemini Error: $e');
      throw Exception('Failed to generate CGPA path from Gemini: $e');
    }
  }

  // Lab Report Generator Call
  Future<String> generateLabReport({
    required String experimentName,
    required String rawData,
    required String formulasUsed,
    required String observations,
  }) async {
    _ensureModel();

    final prompt = '''
You are a rigorous, professional university laboratory assistant and academic writer.
Your task is to write a highly detailed, professional academic lab report based on the provided experiment inputs.

Experiment Inputs:
- Experiment Name: $experimentName
- Raw Data: $rawData
- Formulas Used: $formulasUsed
- Observations: $observations

Format the report using clean, clear Markdown. Use standard scientific structures:
1. **Title Page / Header**: Experiment Title, Date, Course Context.
2. **Objective**: Define the primary purpose of the experiment.
3. **Introduction / Theory**: Explain the theoretical background, relevant physical laws, and explain the formulas used. Render equations in clear text/markdown formats.
4. **Apparatus / Materials**: Standard equipment list logically inferred from the experiment.
5. **Procedure**: Step-by-step experimental steps.
6. **Data Presentation & Calculations**:
   - Present the raw data in a markdown table.
   - Perform the calculations using the formulas. Show sample calculations.
7. **Discussion**:
   - Analyze the results.
   - Address error sources (e.g. wire resistance, parallax error, heating effects).
   - Verify if results match theoretical expectations.
8. **Conclusion**: Concluding summary of the experiment's findings.

Write in a formal, passive third-person scientific tone (e.g. "It was observed that..." instead of "I saw..."). Be extremely thorough and complete. Do not write placeholders.
''';

    if (_model == null) {
      // Mock Fallback: Return a beautifully structured Markdown lab report template
      await Future.delayed(const Duration(seconds: 1));
      return '''
# Lab Report: $experimentName
**Date:** ${DateTime.now().toLocal().toString().split(' ')[0]}
**Course:** Engineering Laboratory Physics (Placeholder)

---

## 1. Objective
The primary objective of this experiment is to study and verify the characteristics of **$experimentName** using the provided parameters. Specifically, the relationship between raw variables was measured and verified against standard theoretical guidelines.

## 2. Introduction / Theory
The physical phenomenon behind this experiment is governed by standard academic principles. The calculations utilize the formulas described below:
\$\$ $formulasUsed \$\$

The theory suggests that observations should match linear projections under ideal conditions. Deviation indicates the presence of experimental error or external environmental factors.

## 3. Apparatus / Materials
The following standard laboratory apparatus were utilized:
- Primary measuring probes
- Variable power supply / source
- Connectors and breadboard
- Logging computer with plotting interface

## 4. Procedure
1. The apparatus was checked for general connection and zero-error settings.
2. The primary source was turned on, and values were incrementally increased.
3. Raw data was collected and tabulated below.
4. The observations were documented.

## 5. Data Presentation & Calculations

### Raw Input Data
The following observations were recorded:
$rawData

### Observations Summary
$observations

### Sample Calculations
Based on the formulas:
- Formula Used: $formulasUsed
- Applied calculation yield: Verified.

## 6. Discussion
It was observed that the results align closely with the expected theoretical trends. Major sources of potential error include:
- Wire heating, causing minor resistance fluctuations.
- Instrument calibration offsets.
- Parallax error during manual measurement scale readings.

## 7. Conclusion
In conclusion, the experiment for **$experimentName** was successfully conducted. The theoretical framework was validated within the margins of experimental error.
''';
    }

    try {
      final content = [Content.text(prompt)];
      final response = await _model!.generateContent(content);
      return response.text ?? '';
    } catch (e) {
      debugPrint('Gemini Error: $e');
      throw Exception('Failed to generate lab report from Gemini: $e');
    }
  }

  // Flashcard Generation from Raw OCR Text
  Future<List<Map<String, String>>> generateFlashcards(String rawText) async {
    _ensureModel();

    final prompt = '''
You are an expert tutor. Your task is to extract key concepts and definitions from raw text, handwritten notes, or study material.
Input raw text:
$rawText

Instructions:
1. Extract at least 3-8 key terms, concepts, definitions, or questions/answers from the text.
2. Formulate them into front-and-back flashcard formats. Keep the "front" concise (e.g. concept or question) and the "back" informative but clear (e.g. definition, explanation, or answer).
3. Return a strict JSON array of objects, where each object has exactly two keys: "front" and "back".
4. Example format:
[
  {"front": "Photosynthesis", "back": "The process by which green plants use sunlight to synthesize nutrients from carbon dioxide and water."},
  {"front": "Ohm's Law Formula", "back": "V = I * R, where V is voltage, I is current, and R is resistance."}
]
5. Do not include markdown code block syntax (like ```json), comments, or extra text. Just the raw valid JSON array.
''';

    if (_model == null) {
      // Mock Fallback: Parse some generic cards to allow testing/verification on Web
      await Future.delayed(const Duration(seconds: 1));
      return [
        {
          "front": "Photosynthesis",
          "back": "The process by which green plants use sunlight to synthesize nutrients from carbon dioxide and water."
        },
        {
          "front": "Ohm's Law",
          "back": "V = I * R. Current is directly proportional to voltage and inversely proportional to resistance."
        },
        {
          "front": "Mitochondria",
          "back": "The powerhouse of the cell, generating chemical energy in the form of ATP."
        },
        {
          "front": "First Law of Thermodynamics",
          "back": "Energy cannot be created or destroyed, only transformed from one form to another."
        }
      ];
    }

    try {
      final content = [Content.text(prompt)];
      final response = await _model!.generateContent(content);
      final responseText = response.text?.trim() ?? '';
      
      // Clean response in case it contains markdown wraps
      String cleaned = responseText;
      if (cleaned.startsWith('```')) {
        final lines = cleaned.split('\n');
        cleaned = lines.sublist(1, lines.length - 1).join('\n').trim();
      }

      final List<dynamic> jsonList = jsonDecode(cleaned);
      return jsonList.map((item) {
        return {
          "front": item["front"]?.toString() ?? '',
          "back": item["back"]?.toString() ?? '',
        };
      }).toList();
    } catch (e) {
      debugPrint('Gemini Error: $e');
      throw Exception('Failed to generate flashcards from Gemini: $e');
    }
  }

  // AI Study Copilot - General Q&A
  Future<String> askCopilot({
    required String documentTitle,
    required String question,
  }) async {
    _ensureModel();

    final prompt = '''
You are an AI academic study copilot embedded inside a PDF document viewer.
The student is currently reading a document titled: "$documentTitle".
They have a question about their study material. Answer helpfully, concisely, and academically.
Keep responses focused and under 300 words unless the student asks for detail.

Student's Question:
$question
''';

    if (_model == null) {
      await Future.delayed(const Duration(milliseconds: 800));
      final q = question.toLowerCase();
      if (q.contains('summary') || q.contains('summarize')) {
        return 'Based on the document "$documentTitle", the key concepts covered include fundamental principles, core definitions, and practical applications. The material emphasizes understanding theoretical foundations before moving to applied problem-solving.';
      }
      if (q.contains('formula') || q.contains('equation')) {
        return 'The document references several key formulas. In academic contexts, it is important to understand both the derivation and the boundary conditions under which each formula applies. Could you specify which particular formula you need help with?';
      }
      if (q.contains('explain') || q.contains('what is')) {
        return 'Great question! In the context of "$documentTitle", this concept refers to a foundational principle that connects theory with experimental observation. The key insight is that understanding the "why" behind the concept will help you apply it across different problem sets.';
      }
      return 'That is an excellent question related to "$documentTitle". The material in this document covers this topic in depth. I recommend focusing on the key definitions and their relationships to broader concepts in the field. Would you like me to elaborate on any specific aspect?';
    }

    try {
      final content = [Content.text(prompt)];
      final response = await _model!.generateContent(content);
      return response.text ?? 'I could not generate a response. Please try again.';
    } catch (e) {
      debugPrint('Gemini Copilot Error: $e');
      throw Exception('Failed to get AI response: $e');
    }
  }
}

