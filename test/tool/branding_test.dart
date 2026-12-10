import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

import '../../tool/branding/branding.dart';

void main() {
  test('renders every branding image as a square PNG', () async {
    final images = await renderBranding();

    expect(images.keys, {
      'icon-production.png',
      'icon-production-foreground.png',
      'icon-development.png',
      'icon-development-foreground.png',
      'icon-production-dark.png',
      'icon-development-dark.png',
      'icon-production-monochrome.png',
      'icon-development-monochrome.png',
      'splash.png',
    });
    for (final MapEntry(:key, :value) in images.entries) {
      final size = key == 'splash.png' ? splashSize : iconSize;
      final image = await _decode(value);
      expect((image.width, image.height), (size, size), reason: key);
    }
  });

  test('development and production icons differ', () async {
    final images = await renderBranding();

    expect(
      images['icon-development.png'],
      isNot(images['icon-production.png']),
    );
  });

  test('paints dark icons on a transparent background', () async {
    final images = await renderBranding();

    for (final flavor in ['production', 'development']) {
      final name = 'icon-$flavor-dark.png';
      final pixels = await _pixels(images[name]!);
      expect(pixels.at(5, 5)[3], 0, reason: name);
      expect(pixels.at(512, 512)[3], 255, reason: name);
      expect(images[name], isNot(images['icon-$flavor.png']), reason: name);
    }
    expect(
      images['icon-development-dark.png'],
      isNot(images['icon-production-dark.png']),
    );
  });

  test('paints monochrome icons as a white mask of the mark', () async {
    final images = await renderBranding();

    for (final flavor in ['production', 'development']) {
      final name = 'icon-$flavor-monochrome.png';
      final pixels = await _pixels(images[name]!);
      expect(pixels.at(5, 5)[3], 0, reason: name);
      var opaque = 0;
      for (var y = 0; y < 1024; y += 8) {
        for (var x = 0; x < 1024; x += 8) {
          final [r, g, b, a] = pixels.at(x, y);
          if (a == 0) continue;
          opaque++;
          expect([r, g, b], [255, 255, 255], reason: '$name ($x, $y)');
        }
      }
      expect(opaque, greaterThan(1000), reason: name);
    }
  });

  test(
    'renders the Play icon as the whole production icon at 512x512',
    () async {
      final image = await _decode(await renderPlayIcon());

      expect((image.width, image.height), (512, 512));
      final pixels = (await image.toByteData())!;
      List<int> pixel(int x, int y) => [
        for (var i = 0; i < 4; i++) pixels.getUint8((y * 512 + x) * 4 + i),
      ];
      const oat = [0xEF, 0xE6, 0xD6, 0xFF];
      expect(pixel(5, 5), oat);
      expect(pixel(506, 506), oat);
      expect(pixel(256, 256), isNot(oat));
    },
  );

  test('renders the feature graphic as a 1024x500 PNG without alpha', () async {
    final png = await renderFeatureGraphic();

    // Byte 25 is the header's color type; 2 is RGB.
    expect(png[25], 2);
    final image = await _decode(png);
    expect((image.width, image.height), (1024, 500));
    final pixels = (await image.toByteData())!;
    // (10, 10) is bare wool between the weave's threads.
    const offset = (10 * 1024 + 10) * 4;
    expect(
      [for (var i = 0; i < 4; i++) pixels.getUint8(offset + i)],
      [0xEF, 0xE6, 0xD6, 0xFF],
    );
  });
}

/// Straight (not premultiplied) RGBA pixels of a 1024-wide PNG.
Future<ByteData> _pixels(Uint8List png) async {
  final image = await _decode(png);
  return (await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba))!;
}

extension on ByteData {
  List<int> at(int x, int y) => [
    for (var i = 0; i < 4; i++) getUint8((y * 1024 + x) * 4 + i),
  ];
}

Future<ui.Image> _decode(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  return (await codec.getNextFrame()).image;
}
