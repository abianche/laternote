import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/ui/button_seal.dart';
import '../../../core/ui/date_patch.dart';
import '../../../core/ui/envelope.dart';
import '../../../core/ui/stitches.dart';
import '../../../core/ui/wordmark.dart';
import '../../../l10n/app_localizations.dart';

/// How Laternote works, one step per page. [onDone] is called by both Skip
/// and Finish.
class TutorialScreen extends StatefulWidget {
  const TutorialScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  State<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends State<TutorialScreen> {
  final _pages = PageController();
  var _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  /// Jumps there instead when the OS turns animations off.
  void _goTo(int page) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(page);
    } else {
      unawaited(
        _pages.animateToPage(
          page,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final steps = [
      (
        const DatePatch(date: null, size: 120),
        l10n.tutorialWriteTitle,
        l10n.tutorialWriteBody,
      ),
      (
        const Envelope(width: 160, calm: true),
        l10n.tutorialSealTitle,
        l10n.tutorialSealBody,
      ),
      (
        const Envelope(
          width: 140,
          flap: 1,
          sealed: false,
          letter: 1,
          stamped: true,
        ),
        l10n.tutorialOpenTitle,
        l10n.tutorialOpenBody,
      ),
      (
        const ButtonSeal(size: 120),
        l10n.tutorialDeviceTitle,
        l10n.tutorialDeviceBody,
      ),
    ];
    final last = _page == steps.length - 1;

    return Scaffold(
      appBar: AppBar(
        title: const Wordmark(),
        actions: [
          TextButton(onPressed: widget.onDone, child: Text(l10n.tutorialSkip)),
        ],
      ),
      body: Woven(
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              Expanded(
                child: PageView(
                  controller: _pages,
                  onPageChanged: (page) => setState(() => _page = page),
                  children: [
                    for (final (art, title, body) in steps)
                      _Step(art: art, title: title, body: body),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                child: Column(
                  children: [
                    _Dots(count: steps.length, current: _page),
                    const SizedBox(height: 8),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        l10n.tutorialStep(_page + 1, steps.length),
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Stacks the buttons when large text won't fit them side
                    // by side.
                    SizedBox(
                      width: double.infinity,
                      child: OverflowBar(
                        alignment: MainAxisAlignment.spaceBetween,
                        overflowAlignment: OverflowBarAlignment.center,
                        spacing: 12,
                        overflowSpacing: 8,
                        children: [
                          OutlinedButton(
                            onPressed: _page == 0
                                ? null
                                : () => _goTo(_page - 1),
                            child: Text(l10n.tutorialBack),
                          ),
                          FilledButton(
                            onPressed: last
                                ? widget.onDone
                                : () => _goTo(_page + 1),
                            child: Text(
                              last ? l10n.tutorialFinish : l10n.tutorialNext,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One page: a drawing, a heading and a short explanation, scrollable when
/// they don't fit.
class _Step extends StatelessWidget {
  const _Step({required this.art, required this.title, required this.body});

  final Widget art;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
        child: Column(
          children: [
            // Same height on every page, with room for a letter rising out of
            // its envelope.
            SizedBox(
              height: 180,
              child: Align(alignment: Alignment.bottomCenter, child: art),
            ),
            const SizedBox(height: 32),
            Semantics(
              header: true,
              child: Text(
                title,
                style: text.headlineSmall,
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 12),
            Text(body, style: text.bodyLarge, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

/// A dot per step, the current one stretched. Decorative: the step is also
/// written out.
class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < count; i++)
            Container(
              width: i == current ? 24 : 10,
              height: 10,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: ShapeDecoration(
                color: i == current ? scheme.primary : scheme.outlineVariant,
                shape: const StadiumBorder(),
              ),
            ),
        ],
      ),
    );
  }
}
