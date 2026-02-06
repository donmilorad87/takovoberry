import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';

import 'package:workspace/widgets/media_preview.dart';

import 'test_app.dart';
import 'test_helpers.dart';

void main() {
  testWidgets('media preview shows snackbar for empty urls', (tester) async {
    await tester.pumpWidget(
      buildTestApp(
        Builder(
          builder: (context) => Column(
            children: [
              ElevatedButton(
                onPressed: () => showPdfPreview(context, ''),
                child: const Text('PDF'),
              ),
              ElevatedButton(
                onPressed: () => showImagePreview(context, ''),
                child: const Text('IMG'),
              ),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.text('PDF'));
    await tester.pump();
    await tester.tap(find.text('IMG'));
    await tester.pump();

    expect(find.byType(SnackBar), findsWidgets);
  });

  testWidgets('media preview opens pdf dialog with override builder', (tester) async {
    pdfViewerBuilderOverride = (url, controller) {
      return const Center(child: Text('PDF viewer'));
    };

    await tester.pumpWidget(
      buildTestApp(
        Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => showPdfPreview(context, 'https://example.com/doc.pdf'),
            child: const Text('Open PDF'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open PDF'));
    await tester.pumpAndSettle();

    expect(find.text('PDF viewer'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    pdfViewerBuilderOverride = null;
  });

  testWidgets('media preview opens image dialog and renders error icon', (tester) async {
    await HttpOverrides.runZoned(
      () async {
        await tester.pumpWidget(
          buildTestApp(
            Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => showImagePreview(context, 'https://example.com/img.png'),
                child: const Text('Open Image'),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Image'));
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.image), findsOneWidget);
        await tester.tap(find.byIcon(Icons.close));
        await tester.pumpAndSettle();
      },
      createHttpClient: (context) {
        return TestHttpOverrides(responseBytes: transparentImageBytes()).createHttpClient(context);
      },
    );
  });

  test('buildImageLoading returns child when progress is null', () {
    final child = Container();
    final result = buildImageLoading(child, null);
    expect(identical(result, child), isTrue);
  });

  test('buildImageLoading returns progress indicator when loading', () {
    final child = Container();
    final result = buildImageLoading(
      child,
      const ImageChunkEvent(cumulativeBytesLoaded: 1, expectedTotalBytes: 2),
    );
    expect(result, isA<Center>());
  });

  test('buildPdfViewer falls back to syncfusion widget', () {
    pdfViewerBuilderOverride = null;
    final widget = buildPdfViewer('https://example.com/doc.pdf', PdfViewerController());
    expect(widget, isA<SfPdfViewer>());
  });
}
