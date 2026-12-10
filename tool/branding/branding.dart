import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:laternote/core/ui/app_icon.dart';
import 'package:laternote/core/ui/button_seal.dart';
import 'package:laternote/core/ui/envelope.dart';
import 'package:laternote/core/ui/knit.dart';
import 'package:laternote/core/ui/stitches.dart';
import 'package:material_ui/material_ui.dart';

import 'rgb_png.dart';

/// Source art for the app icons, launch screen and store listing, drawn with
/// the app's own painters. `flutter_launcher_icons` and
/// `flutter_native_splash` turn the icons and splash into platform assets.
const iconSize = 1024.0;
const splashSize = 1152.0;

/// The sizes Google Play requires for the listing icon and feature graphic.
const playIconSize = 512.0;
const featureGraphicSize = Size(1024, 500);

/// App Store product page header and search results art, at sizes App Store
/// Connect accepts.
const appStoreHeaderSize = Size(5244, 2950);
const appStoreSearchSize = Size(3840, 2560);

/// File name in `assets/branding/` → PNG bytes.
Future<Map<String, Uint8List>> renderBranding() async {
  await _loadFredoka();
  return {
    for (final dev in [false, true]) ...{
      'icon-${_flavor(dev)}.png': await _png(
        iconSize,
        (c) => _paintIcon(c, dev: dev),
      ),
      'icon-${_flavor(dev)}-foreground.png': await _png(
        iconSize,
        (c) => _paintForeground(c, dev: dev),
      ),
      'icon-${_flavor(dev)}-dark.png': await _png(
        iconSize,
        (c) => _paintDarkIcon(c, dev: dev),
      ),
      'icon-${_flavor(dev)}-monochrome.png': await _png(
        iconSize,
        (c) => _paintMonochrome(c, dev: dev),
      ),
    },
    'splash.png': await _png(splashSize, _paintSplash),
  };
}

/// The production icon at the size the Google Play listing takes.
Future<Uint8List> renderPlayIcon() => _png(playIconSize, (c) {
  c.scale(playIconSize / iconSize);
  _paintIcon(c, dev: false);
});

/// The Google Play feature graphic as a PNG without alpha, which Play
/// requires. It has no tagline, so one image serves every listing language.
Future<Uint8List> renderFeatureGraphic() =>
    _banner(featureGraphicSize, unit: 1);

/// App Store header and search results art. The App Store crops them
/// differently per device and orientation, so the content is small and
/// centred.
Future<Uint8List> renderAppStoreHeader() =>
    _banner(appStoreHeaderSize, unit: appStoreHeaderSize.width / 2600);
Future<Uint8List> renderAppStoreSearch() =>
    _banner(appStoreSearchSize, unit: appStoreSearchSize.width / 2200);

/// The banner as an RGB PNG without alpha; [unit] scales the envelope and
/// wordmark (1 fits the 1024×500 feature graphic).
Future<Uint8List> _banner(Size size, {required double unit}) async {
  await _loadFredoka();
  final image = await _image(size, (c) => _paintBanner(c, size, unit));
  final pixels = await image.toByteData();
  final png = encodeRgbPng(
    pixels!.buffer.asUint8List(),
    width: image.width,
    height: image.height,
  );
  image.dispose();
  return png;
}

/// Opaque background colors, also used for adaptive icon backgrounds.
const productionBackground = Palette.oat;
const developmentBackground = Palette.sage;

String _flavor(bool dev) => dev ? 'development' : 'production';

final _k = Knit.light;

Future<ui.Image> _image(Size size, void Function(Canvas) paint) {
  final recorder = ui.PictureRecorder();
  paint(Canvas(recorder, Offset.zero & size));
  return recorder.endRecording().toImage(
    size.width.toInt(),
    size.height.toInt(),
  );
}

Future<Uint8List> _png(double size, void Function(Canvas) paint) async {
  final image = await _image(Size.square(size), paint);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}

/// The full icon; the development one is sage with a "DEV" patch.
void _paintIcon(Canvas canvas, {required bool dev}) {
  if (dev) {
    paintAppIcon(
      canvas,
      iconSize,
      background: developmentBackground,
      rim: Palette.sageDeep,
    );
    _paintDevPatch(canvas, scale: appIconMarkScale);
  } else {
    paintAppIcon(canvas, iconSize);
  }
}

/// The iOS dark icon: the rim and mark in the dark colors on a transparent
/// background, which iOS fills with its own dark gradient. The development
/// one has a sage rim and the "DEV" patch.
void _paintDarkIcon(Canvas canvas, {required bool dev}) {
  paintAppIcon(
    canvas,
    iconSize,
    background: const Color(0x00000000),
    rim: dev ? Palette.sageBright : Palette.seamLight,
    knit: Knit.dark,
  );
  if (dev) _paintDevPatch(canvas, scale: appIconMarkScale);
}

/// Android's themed icon layer: the adaptive foreground as a white mask
/// whose opacity follows the art's brightness, so the launcher's tint keeps
/// the envelope's outline and button. Android uses only its alpha.
void _paintMonochrome(Canvas canvas, {required bool dev}) {
  canvas.saveLayer(
    Offset.zero & const Size.square(iconSize),
    Paint()
      ..colorFilter = const ColorFilter.matrix([
        0, 0, 0, 0, 255, //
        0, 0, 0, 0, 255, //
        0, 0, 0, 0, 255, //
        0.299, 0.587, 0.114, 0, 0,
      ]),
  );
  _paintForeground(canvas, dev: dev);
  canvas.restore();
}

/// The adaptive icon's foreground: the mark alone. At 0.72, after the 16%
/// inset Android adds, it stays in the adaptive safe zone.
void _paintForeground(Canvas canvas, {required bool dev}) {
  const scale = 0.72;
  paintAppIconMark(canvas, iconSize, scale: scale);
  if (dev) _paintDevPatch(canvas, scale: scale);
}

/// A "DEV" patch sewn over the lower edge of a mark painted at [scale].
void _paintDevPatch(Canvas canvas, {required double scale}) {
  final envelopeWidth = iconSize * scale;
  final center = Offset(
    iconSize / 2,
    iconSize / 2 + envelopeWidth * 0.64 * 0.5,
  );
  final w = envelopeWidth * 0.52;
  final h = envelopeWidth * 0.2;
  final patch = RRect.fromRectAndRadius(
    Rect.fromCenter(center: center, width: w, height: h),
    Radius.circular(h / 2),
  );
  canvas
    ..drawShadow(
      Path()..addRRect(patch),
      const Color(0xFF000000),
      h / 12,
      false,
    )
    ..drawRRect(patch, Paint()..color = Palette.mustard)
    ..drawRRect(
      patch,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = h / 16
        ..color = _k.outline,
    );
  drawStitches(
    canvas,
    Path()..addRRect(patch.deflate(h * 0.14)),
    stitchPaint(_k.outline.withValues(alpha: 0.7), width: h / 28),
    dash: h / 7,
    gap: h / 10,
  );
  final text = TextPainter(
    text: TextSpan(
      text: 'DEV',
      style: fredoka(
        700,
        size: h * 0.55,
      ).copyWith(color: _k.outline, letterSpacing: h * 0.05),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  text.paint(canvas, center - Offset(text.width / 2, text.height / 2));
  text.dispose();
}

/// A button seal centred on a transparent canvas. Android 12+ shows it in a
/// circle two-thirds as wide, so it stays well inside that.
void _paintSplash(Canvas canvas) => paintButtonSeal(
  canvas,
  const Offset(splashSize / 2, splashSize / 2),
  splashSize * 0.2,
  _k,
);

/// The delivered envelope beside the wordmark on woven wool, centred and
/// kept clear of the edges, which the stores may crop.
void _paintBanner(Canvas canvas, Size size, double unit) {
  final envelopeWidth = 300.0 * unit;
  final gap = 56.0 * unit;
  // The weave at twice its on-screen size on the 1024-wide feature graphic,
  // so it survives downscaling; larger banners scale it with their width.
  final weaveScale = 2 * size.width / featureGraphicSize.width;
  canvas
    ..drawRect(Offset.zero & size, Paint()..color = productionBackground)
    ..save()
    ..scale(weaveScale);
  WeavePainter(_k.weave).paint(canvas, size / weaveScale);
  canvas.restore();

  final text = TextPainter(
    text: TextSpan(
      text: 'Laternote',
      style: _k.wordmark.copyWith(fontSize: 112 * unit),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final left = (size.width - envelopeWidth - gap - text.width) / 2;
  text.paint(
    canvas,
    Offset(left + envelopeWidth + gap, (size.height - text.height) / 2),
  );
  text.dispose();

  final bodyHeight = envelopeWidth * 0.64;
  final envelopeHeight = envelopeWidth * Envelope.aspect;
  canvas
    ..save()
    ..translate(left, (size.height + bodyHeight) / 2 - envelopeHeight);
  EnvelopePainter(
    _k,
    flap: 0,
    sealed: true,
    undone: 0,
    glow: 0,
    stamped: true,
    calm: false,
    letter: null,
  ).paint(canvas, Size(envelopeWidth, envelopeHeight));
  canvas.restore();
}

Future<void> _loadFredoka() async {
  final bytes = await File('assets/fonts/Fredoka.ttf').readAsBytes();
  await (FontLoader(
    'Fredoka',
  )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
}
