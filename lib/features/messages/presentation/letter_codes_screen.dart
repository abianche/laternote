import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_zxing/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/ui/knit.dart';
import '../../../core/ui/stitches.dart';
import '../../../l10n/app_localizations.dart';

/// How long each code of a letter stays on screen: several camera frames, so
/// none is missed twice in a row.
const _codeTime = Duration(milliseconds: 200);

/// Shows a letter as [codes] for someone to scan, one after another in a
/// loop when there are several. Pops true once the user says the other
/// person has it, or null when they leave.
class LetterCodesScreen extends StatefulWidget {
  const LetterCodesScreen(this.codes, {super.key});

  final List<Uint8List> codes;

  @override
  State<LetterCodesScreen> createState() => _LetterCodesScreenState();
}

class _LetterCodesScreenState extends State<LetterCodesScreen> {
  // Not an animation: the codes are the letter, so they also take turns when
  // the OS turns animations off.
  Timer? _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    final count = widget.codes.length;
    if (count == 1) return;
    _timer = Timer.periodic(
      _codeTime,
      (_) => setState(() => _index = (_index + 1) % count),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final count = widget.codes.length;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.codesTitle)),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // As large as fits on screen whole, also in landscape.
                    SizedBox.square(
                      dimension: min(
                        480,
                        constraints.biggest.shortestSide - 32,
                      ),
                      child: _CodePatch(widget.codes[_index]),
                    ),
                    const SizedBox(height: 24),
                    Text(l10n.codesBody, textAlign: TextAlign.center),
                    if (count > 1) ...[
                      const SizedBox(height: 12),
                      Text(l10n.codesMany(count), textAlign: TextAlign.center),
                    ],
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: Text(l10n.codesDone),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One QR code sewn on as a fabric patch. Dark on light in both themes, with
/// a margin the stitches stay out of: scanners need both.
class _CodePatch extends StatelessWidget {
  const _CodePatch(this.code);

  final Uint8List code;

  @override
  Widget build(BuildContext context) {
    final knit = Knit.light;
    return Card(
      margin: EdgeInsets.zero,
      color: knit.fabric,
      shape: StitchedBorder(radius: 22, stitch: knit.stitch),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: RepaintBoundary(
          child: BarcodeView.bytes(
            code,
            // Low: a screen has no scratches, and bigger modules are easier
            // to read.
            writer: const BarcodeWriter(
              BarcodeFormat.qrCode,
              errorCorrection: ErrorCorrection.low,
            ),
            style: BarcodeStyle(
              color: knit.outline,
              backgroundColor: knit.fabric,
              moduleShape: ModuleShape.rounded,
              finderShape: FinderShape.rounded,
            ),
            semanticLabel: AppLocalizations.of(context).codesLabel,
          ),
        ),
      ),
    );
  }
}
