import 'package:flutter/material.dart';
import '../pdf_viewer_screen.dart';

void openPdfUrl(BuildContext context, String url, String fileName, {String? documentId}) {
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (context) => PdfViewerScreen(url: url, title: fileName, documentId: documentId),
    ),
  );
}
