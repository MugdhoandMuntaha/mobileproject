import 'package:flutter/material.dart';
import 'pdf_launcher_stub.dart'
    if (dart.library.html) 'pdf_launcher_web.dart'
    if (dart.library.io) 'pdf_launcher_mobile.dart';

class PdfLauncherUtil {
  static void launchPdf(BuildContext context, String url, String fileName, {String? documentId}) {
    openPdfUrl(context, url, fileName, documentId: documentId);
  }
}
