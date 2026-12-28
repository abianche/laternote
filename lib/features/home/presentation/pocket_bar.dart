import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/ui/button_seal.dart';
import '../../../core/ui/hint_arrow.dart';
import '../../../core/ui/knit.dart';
import '../../../core/ui/knit_pocket.dart';
import '../../../core/ui/stitches.dart';
import '../../../l10n/app_localizations.dart';
import '../../tutorial/application/new_message_hint.dart';
import '../application/pocket_counts.dart';
import 'home_shell.dart';

/// Home's bottom bar: the Inbox and Sealed pockets, which switch the tab of
/// the [DefaultTabController] above and follow it, and the New message button
/// between them. Until compose is first opened, a "Start here" arrow points a
/// new user at that button.
class PocketBar extends ConsumerWidget {
  const PocketBar({super.key});

  static const _margin = 8.0;

  /// Between the pockets; the button covers it and a bit of each.
  static const _gap = 36.0;

  /// Room between the list above and the envelopes.
  static const _top = 6.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final knit = Knit.of(context);
    final counts = ref.watch(pocketCountsProvider);
    final hint = ref.watch(showNewMessageHintProvider);
    final tabs = DefaultTabController.of(context);

    // Landscape phones leave little room for the lists.
    final flat = MediaQuery.sizeOf(context).height < 480;
    final button = flat ? 52.0 : 60.0;
    final pockets = KnitPocket.heightOf(context, flat: flat);
    final pouch = KnitPocket.pouchHeightOf(context, flat: flat);
    // The arrow comes down between the cuffs, as far as the button lets it.
    final arrowBottom = max(pouch - 20, button + 4);
    final height = max(
      pockets + _top,
      hint ? arrowBottom + HintArrow.size.height : 0.0,
    );

    return RepaintBoundary(
      child: CustomPaint(
        painter: WeavePainter(knit.weave),
        child: SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(_margin, 0, _margin, _margin),
          child: Align(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: SizedBox(
                height: height,
                child: Stack(
                  alignment: Alignment.bottomCenter,
                  children: [
                    SizedBox(
                      height: pockets,
                      child: AnimatedBuilder(
                        animation: tabs,
                        builder: (context, _) => Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: _gap,
                          children: [
                            Expanded(
                              child: KnitPocket(
                                name: l10n.homeInboxTab,
                                count: counts.fresh ?? 0,
                                countText: switch (counts.fresh) {
                                  null => null,
                                  final count => l10n.homeNewCount(count),
                                },
                                selected: tabs.index == HomeTab.inbox.index,
                                onTap: () =>
                                    tabs.animateTo(HomeTab.inbox.index),
                                flat: flat,
                              ),
                            ),
                            Expanded(
                              child: KnitPocket(
                                name: l10n.homeSealedTab,
                                count: counts.sealed ?? 0,
                                countText: switch (counts.sealed) {
                                  null => null,
                                  final count => l10n.homeSealedCount(count),
                                },
                                selected: tabs.index == HomeTab.sealed.index,
                                onTap: () =>
                                    tabs.animateTo(HomeTab.sealed.index),
                                calm: true,
                                flat: flat,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    SewnAddButton(
                      size: button,
                      tooltip: l10n.homeNewMessage,
                      onPressed: () => context.go(Routes.compose),
                    ),
                    if (hint)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: arrowBottom,
                        child: _StartHere(
                          wordsHeight:
                              arrowBottom + HintArrow.size.height - pouch,
                        ),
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

/// "Start here", handwritten beside the arrow, whose tip is in the middle.
/// Screen readers skip it: the button says what it does. The words shrink to
/// [wordsHeight] and the room beside the arrow, so large text covers nothing.
class _StartHere extends StatelessWidget {
  const _StartHere({required this.wordsHeight});

  final double wordsHeight;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, constraints) => Padding(
          padding: EdgeInsets.only(
            right:
                constraints.maxWidth / 2 -
                HintArrow.size.width * (1 - HintArrow.tip),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Flexible(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: wordsHeight),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      AppLocalizations.of(context).homeStartHere,
                      style: Knit.of(context).letter,
                    ),
                  ),
                ),
              ),
              const HintArrow(),
            ],
          ),
        ),
      ),
    ),
  );
}
