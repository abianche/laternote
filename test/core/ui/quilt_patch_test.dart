import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/app/theme.dart';
import 'package:laternote/core/ui/quilt_patch.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('a fabric never changes for an ID', () {
    // Written down, so a new hash or order of fabrics fails here.
    expect(
      [
        for (final id in [
          '0b9d3c52-6f0e-4b43-9c1b-0d6a5a7f1e01',
          '5f2c8a1e-93d7-4e0a-8b65-1c4e9f7d2a02',
          'e7a1f4b8-2c6d-4f9e-a3b0-7d8c5e6f9b03',
        ])
          QuiltFabric.of(id),
      ],
      [
        QuiltFabric.mustardDots,
        QuiltFabric.tomatoGingham,
        QuiltFabric.sageKnit,
      ],
    );
  });

  test('IDs use every fabric', () {
    expect({
      for (var i = 0; i < 500; i++) QuiltFabric.of('letter-$i'),
    }, QuiltFabric.values.toSet());
  });

  for (final (mode, theme) in [('light', appTheme), ('dark', appDarkTheme)]) {
    testWidgets('every fabric paints in $mode, flat and lifted', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Wrap(
            children: [
              for (final lifted in [false, true])
                for (final fabric in QuiltFabric.values)
                  SizedBox.square(
                    dimension: 56,
                    child: QuiltPatch(
                      fabric: fabric,
                      marks: const [Icons.image_outlined, Icons.graphic_eq],
                      lifted: lifted,
                    ),
                  ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  }
}
