import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

import '../l10n/app_localizations.dart';

/// Shared PDF preview dialog with zoom controls.
Future<void> showPdfPreview(BuildContext context, String url) async {
  if (url.trim().isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.tr('media.no_pdf'))),
    );
    return;
  }

  final controller = PdfViewerController();
  const minZoom = 1.0;
  const maxZoom = 4.0;

  void zoomBy(double delta) {
    final next = (controller.zoomLevel + delta).clamp(minZoom, maxZoom);
    controller.zoomLevel = next;
  }

  await showDialog<void>(
    context: context,
    builder: (context) {
      return Dialog(
        child: SizedBox(
          width: 800,
          height: 600,
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: Theme.of(context).dividerColor),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.picture_as_pdf, size: 18, color: Colors.redAccent),
                    const SizedBox(width: 8),
                    Expanded(child: Text(context.tr('media.pdf_preview'))),
                    IconButton(
                      tooltip: context.tr('media.zoom_out'),
                      icon: const Icon(Icons.zoom_out),
                      onPressed: () => zoomBy(-0.25),
                    ),
                    IconButton(
                      tooltip: context.tr('media.zoom_in'),
                      icon: const Icon(Icons.zoom_in),
                      onPressed: () => zoomBy(0.25),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Expanded(
                child: buildPdfViewer(url, controller),
              ),
            ],
          ),
        ),
      );
    },
  );
}

typedef PdfViewerBuilder = Widget Function(String url, PdfViewerController controller);

@visibleForTesting
PdfViewerBuilder? pdfViewerBuilderOverride;

@visibleForTesting
Widget buildPdfViewer(String url, PdfViewerController controller) {
  final builder = pdfViewerBuilderOverride;
  if (builder != null) {
    return builder(url, controller);
  }
  return SfPdfViewer.network(
    url,
    controller: controller,
    interactionMode: PdfInteractionMode.pan,
  );
}

/// Shared image lightbox dialog with pinch zoom.
Future<void> showImagePreview(BuildContext context, String url) async {
  if (url.trim().isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.tr('media.no_image'))),
    );
    return;
  }

  await showDialog<void>(
    context: context,
    builder: (context) {
      final theme = Theme.of(context);
      return Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900, maxHeight: 640),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: theme.dividerColor),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.image, size: 18),
                    const SizedBox(width: 8),
                    Expanded(child: Text(context.tr('media.image_preview'))),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: InteractiveViewer(
                  minScale: 1,
                  maxScale: 4,
                  child: Image.network(
                    url,
                    fit: BoxFit.contain,
                    width: double.infinity,
                    errorBuilder: (_, __, ___) => Center(
                      child: Icon(
                        Icons.broken_image,
                        color: theme.colorScheme.error,
                      ),
                    ),
                    loadingBuilder: (context, child, progress) {
                      return buildImageLoading(child, progress);
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

@visibleForTesting
Widget buildImageLoading(Widget child, ImageChunkEvent? progress) {
  if (progress == null) {
    return child;
  }
  return const Center(
    child: SizedBox(
      width: 28,
      height: 28,
      child: CircularProgressIndicator(strokeWidth: 2),
    ),
  );
}
