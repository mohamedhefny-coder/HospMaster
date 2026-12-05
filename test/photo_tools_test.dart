import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:hospmaster/shared/photo_tools.dart';

void main() {
  testWidgets('photo gallery opens at a selected image and can be swiped', (
    tester,
  ) async {
    final bytes = img.encodePng(img.Image(width: 2, height: 2));
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showPhotoGalleryViewer(
                context,
                images: [Future.value(bytes), Future.value(bytes)],
                initialIndex: 0,
              ),
              child: const Text('Open gallery'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open gallery'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 2'), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsOneWidget);

    await tester.drag(find.byType(PageView), const Offset(-400, 0));
    await tester.pumpAndSettle();
    expect(find.text('2 / 2'), findsOneWidget);
  });

  testWidgets('photo selection thumbnails open a zoomable full-screen view', (
    tester,
  ) async {
    final bytes = img.encodePng(img.Image(width: 2, height: 2));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PhotoSelectionGallery(
            files: [XFile.fromData(bytes, name: 'patient.png')],
            onRemove: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(Image));
    await tester.pumpAndSettle();

    expect(find.byType(InteractiveViewer), findsOneWidget);
  });
}
