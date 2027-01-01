import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/ui/hint_arrow.dart';
import '../../../core/ui/knit.dart';
import '../../../core/ui/knit_pocket.dart';
import '../../../core/ui/stitches.dart';
import '../../../l10n/app_localizations.dart';
import '../../tutorial/application/new_message_hint.dart';
import '../application/pocket_counts.dart';
import 'home_shell.dart';
import 'new_letter_page.dart';

/// Home's bottom bar: the Inbox and Sealed pockets, which switch the tab of
/// the [DefaultTabController] above and follow it, and a blank page tucked
/// behind them that starts a new letter. Until compose is first opened, a
/// "Start here" arrow points a new user at that page.
class PocketBar extends ConsumerWidget {
  const PocketBar({super.key});

  static const _margin = 8.0;

  static const _gap = 10.0;

  /// Room between the list above and the page.
  static const _top = 4.0;

  /// A tap selects its tab at once. During a swipe it's the tab that fills
  /// most of the width, since [TabController.index] changes only when the
  /// lists settle.
  static HomeTab _selected(TabController tabs) =>
      HomeTab.values[tabs.indexIsChanging
          ? tabs.index
          : tabs.animation!.value.round()];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final knit = Knit.of(context);
    final counts = ref.watch(pocketCountsProvider);
    final hint = ref.watch(showNewMessageHintProvider);
    final tabs = DefaultTabController.of(context);

    // Split screen on a phone leaves little room for the lists.
    final flat = MediaQuery.sizeOf(context).height < 480;
    final pockets = KnitPocket.heightOf(context, flat: flat);
    final head = NewLetterPage.headHeightOf(context, flat: flat);
    final arrow = flat ? 40.0 : HintArrow.size.height;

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
                height: (hint ? arrow : _top) + head + pockets,
                child: Stack(
                  alignment: Alignment.bottomCenter,
                  children: [
                    Positioned(
                      left: 10,
                      right: 10,
                      // The words are above the pockets; the page's end shows
                      // between them.
                      bottom: pockets * 0.5,
                      height: head + pockets * 0.5,
                      child: NewLetterPage(
                        flat: flat,
                        onOpen: () => context.go(Routes.compose),
                      ),
                    ),
                    SizedBox(
                      height: pockets,
                      child: AnimatedBuilder(
                        animation: Listenable.merge([tabs, tabs.animation]),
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
                                selected: _selected(tabs) == HomeTab.inbox,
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
                                selected: _selected(tabs) == HomeTab.sealed,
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
                    if (hint)
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        height: arrow,
                        child: const _StartHere(),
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
/// Screen readers skip it: the page says what it does. The arrow is as high as
/// this, and large words shrink to fit beside it.
class _StartHere extends StatelessWidget {
  const _StartHere();

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final arrow =
              HintArrow.size * (constraints.maxHeight / HintArrow.size.height);
          return Padding(
            padding: EdgeInsets.only(
              right:
                  constraints.maxWidth / 2 - arrow.width * (1 - HintArrow.tip),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Flexible(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: arrow.height),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        AppLocalizations.of(context).homeStartHere,
                        style: Knit.of(context).letter,
                      ),
                    ),
                  ),
                ),
                SizedBox.fromSize(
                  size: arrow,
                  child: const FittedBox(child: HintArrow()),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
}
