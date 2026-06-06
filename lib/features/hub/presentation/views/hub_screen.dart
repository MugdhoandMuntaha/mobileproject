import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/providers/app_providers.dart';
import '../controllers/hub_controller.dart';
import 'utils/pdf_launcher_util.dart';

class HubScreen extends ConsumerStatefulWidget {
  const HubScreen({super.key});

  @override
  ConsumerState<HubScreen> createState() => _HubScreenState();
}

class _HubScreenState extends ConsumerState<HubScreen> {
  bool _isUploading = false;

  Future<void> _pickAndUploadFile() async {
    try {
      final FilePickerResult? result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        withData: true, // Required for Web execution
      );

      if (result == null || result.files.isEmpty) return;

      final pickedFile = result.files.first;
      final String originalName = pickedFile.name;
      final Uint8List? fileBytes = pickedFile.bytes;

      // Extract bytes from path on native if needed
      Uint8List? finalBytes = fileBytes;
      if (finalBytes == null && pickedFile.path != null) {
        finalBytes = await File(pickedFile.path!).readAsBytes();
      }

      if (finalBytes == null) {
        throw Exception('Could not read file data. Please try again.');
      }

      if (mounted) {
        _showUploadDialog(originalName, finalBytes);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('File picking failed: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _showUploadDialog(String originalName, Uint8List fileBytes) {
    final titleController = TextEditingController(text: originalName);
    final courseController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final colorScheme = Theme.of(context).colorScheme;
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (statefulContext, setDialogState) => AlertDialog(
          title: Text(
            'Share Academic PDF',
            style: TextStyle(fontWeight: FontWeight.bold, color: colorScheme.primary),
          ),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: titleController,
                  decoration: const InputDecoration(
                    labelText: 'File Name',
                    hintText: 'e.g. Lecture 3 Summary.pdf',
                  ),
                  validator: (value) =>
                      value == null || value.trim().isEmpty ? 'Please enter a file name' : null,
                ),
                const SizedBox(height: AppConstants.spaceS),
                TextFormField(
                  controller: courseController,
                  decoration: const InputDecoration(
                    labelText: 'Course Code',
                    hintText: 'e.g. CSE 101',
                  ),
                  textCapitalization: TextCapitalization.characters,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) return 'Please enter a course code';
                    if (value.trim().length < 3) return 'Invalid code';
                    return null;
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                
                final String finalFileName = titleController.text.trim();
                final String courseCode = courseController.text.trim().toUpperCase();

                Navigator.of(dialogContext).pop(); // Dismiss dialog
                
                setState(() {
                  _isUploading = true;
                });

                try {
                  await ref.read(hubControllerProvider.notifier).uploadAndShareDocument(
                        fileName: finalFileName,
                        fileBytes: fileBytes,
                        courseCode: courseCode,
                      );
                  if (mounted) {
                    scaffoldMessenger.showSnackBar(
                      const SnackBar(
                        content: Text('PDF Shared Successfully!'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    scaffoldMessenger.showSnackBar(
                      SnackBar(content: Text('Upload failed: $e'), backgroundColor: Colors.red),
                    );
                  }
                } finally {
                  if (mounted) {
                    setState(() {
                      _isUploading = false;
                    });
                  }
                }
              },
              child: const Text('Upload'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final documentsState = ref.watch(hubControllerProvider);
    final activeFilter = ref.watch(selectedCourseCodeProvider);
    final colorScheme = Theme.of(context).colorScheme;

    final coursesAsync = ref.watch(coursesProvider);
    final coursesList = coursesAsync.value ?? [];
    final filterOptions = ['ALL', ...coursesList.map((c) => c['code'] as String)];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Academic Collaborative Hub'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(hubControllerProvider.notifier).refresh(),
            tooltip: 'Refresh Drive',
          ),
        ],
      ),
      body: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Search Filter Bar
              Container(
                padding: const EdgeInsets.symmetric(vertical: AppConstants.spaceS),
                color: colorScheme.surfaceContainerLowest,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: AppConstants.spaceM),
                  child: Row(
                    children: List.generate(filterOptions.length, (index) {
                      final courseName = filterOptions[index];
                      final isSelected = (courseName == 'ALL' && activeFilter == null) ||
                          (activeFilter == courseName);

                      return Padding(
                        padding: const EdgeInsets.only(right: AppConstants.spaceS),
                        child: ChoiceChip(
                          label: Text(
                            courseName,
                            style: TextStyle(
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              color: isSelected ? colorScheme.onPrimary : colorScheme.onSurface,
                            ),
                          ),
                          selected: isSelected,
                          selectedColor: colorScheme.primary,
                          onSelected: (selected) {
                            if (selected) {
                              ref.read(selectedCourseCodeProvider.notifier).select(
                                  courseName == 'ALL' ? null : courseName);
                            }
                          },
                        ),
                      );
                    }),
                  ),
                ),
              ),

              // Files listing feed
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () => ref.read(hubControllerProvider.notifier).refresh(),
                  child: documentsState.when(
                    data: (docs) {
                      if (docs.isEmpty) {
                        return _buildEmptyState(colorScheme);
                      }
                      return ListView.builder(
                        padding: const EdgeInsets.all(AppConstants.spaceM),
                        itemCount: docs.length,
                        itemBuilder: (context, index) {
                          final doc = docs[index];
                          final dateStr = DateFormat.yMMMd().format(DateTime.parse(doc.createdAt));

                          return Card(
                            margin: const EdgeInsets.only(bottom: AppConstants.spaceM),
                            elevation: 1,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppConstants.radiusM),
                            ),
                            child: InkWell(
                              onTap: () => PdfLauncherUtil.launchPdf(
                                context,
                                doc.downloadUrl,
                                doc.fileName,
                                documentId: doc.id,
                              ),
                              borderRadius: BorderRadius.circular(AppConstants.radiusM),
                              child: Padding(
                                padding: const EdgeInsets.all(AppConstants.spaceM),
                                child: Row(
                                  children: [
                                    // File Format Icon Badge
                                    Container(
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: colorScheme.errorContainer.withValues(alpha: 0.4),
                                        borderRadius: BorderRadius.circular(AppConstants.radiusS),
                                      ),
                                      child: Icon(
                                        Icons.picture_as_pdf,
                                        color: colorScheme.error,
                                        size: 28,
                                      ),
                                    ),
                                    const SizedBox(width: AppConstants.spaceM),

                                    // File info
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            doc.fileName,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 15,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 4),
                                          Row(
                                            children: [
                                              // Course Tag
                                              Container(
                                                padding: const EdgeInsets.symmetric(
                                                    horizontal: 6, vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: colorScheme.primaryContainer,
                                                  borderRadius: BorderRadius.circular(4),
                                                ),
                                                child: Text(
                                                  doc.courseCode,
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    fontWeight: FontWeight.bold,
                                                    color: colorScheme.onPrimaryContainer,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                'Uploaded: $dateStr',
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  color: Colors.grey,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    
                                    const SizedBox(width: AppConstants.spaceS),
                                    
                                    // Launch action
                                    Icon(
                                      Icons.arrow_forward_ios_rounded,
                                      size: 16,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                    loading: () => const Center(child: CircularProgressIndicator()),
                    error: (err, _) => Center(
                      child: Padding(
                        padding: const EdgeInsets.all(AppConstants.spaceXL),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.error_outline, color: colorScheme.error, size: 48),
                            const SizedBox(height: AppConstants.spaceS),
                            const Text('Error loading shared files', style: TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(height: AppConstants.spaceS),
                            Text(err.toString(), textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),

          // Uploading loading Overlay
          if (_isUploading)
            Container(
              color: Colors.black38,
              child: Center(
                child: Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppConstants.radiusM),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(AppConstants.spaceXL),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: AppConstants.spaceM),
                        Text(
                          'Uploading PDF to cloud storage...',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isUploading ? null : _pickAndUploadFile,
        label: const Text('Share PDF'),
        icon: const Icon(Icons.upload_file),
      ),
    );
  }

  Widget _buildEmptyState(ColorScheme colorScheme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spaceXL),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(AppConstants.spaceL),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer.withValues(alpha: 0.3),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.cloud_upload_outlined,
                size: 64,
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(height: AppConstants.spaceL),
            const Text(
              'No Files Found',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: AppConstants.spaceS),
            Text(
              'No PDFs have been shared for this course code yet. Be the first to share your notes!',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600], fontSize: 13),
            ),
            const SizedBox(height: AppConstants.spaceL),
            ElevatedButton.icon(
              onPressed: _pickAndUploadFile,
              icon: const Icon(Icons.upload),
              label: const Text('Upload PDF Notes'),
              style: ElevatedButton.styleFrom(
                backgroundColor: colorScheme.primary,
                foregroundColor: colorScheme.onPrimary,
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
