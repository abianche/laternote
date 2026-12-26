import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/ui/hint_arrow.dart';
import '../../../core/ui/knit.dart';
import '../../../core/ui/stitches.dart';
import '../../../core/ui/wordmark.dart';
import '../../../l10n/app_localizations.dart';
import '../../messages/application/guest_capsule.dart';
import '../../messages/presentation/inbox_list.dart';
import '../../messages/presentation/upcoming_messages_list.dart';
import '../../tutorial/application/new_message_hint.dart';

/// Home's tabs, in order.
enum HomeTab { inbox, sealed }

/// Landing page: the inbox of released messages and the list of
/// sealed ones, in two tabs. Until compose is first opened, a "Start here"
/// arrow points a new user at the New message button. The app bar leads to the
/// guest-book capsule and marks one still collecting letters.
class HomeShell extends ConsumerWidget {
  const HomeShell({super.key, this.initialTab = HomeTab.inbox});

  final HomeTab initialTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final hint = ref.watch(showNewMessageHintProvider);
    final collecting = ref.watch(guestCapsuleProvider).value != null;
    // The extended button is always 56 high, at any text size.
    final buttonRoom =
        56 + kFloatingActionButtonMargin + MediaQuery.paddingOf(context).bottom;
    return DefaultTabController(
      length: HomeTab.values.length,
      initialIndex: initialTab.index,
      child: Scaffold(
        appBar: AppBar(
          title: const Wordmark(),
          actions: [
            IconButton(
              // Marked while unsealed letters wait in one.
              icon: Badge(
                isLabelVisible: collecting,
                child: const Icon(Icons.groups_outlined),
              ),
              tooltip: collecting
                  ? l10n.homeCapsuleInProgressTooltip
                  : l10n.homeCapsuleTooltip,
              onPressed: () => context.go(Routes.capsule),
            ),
            IconButton(
              icon: const Icon(Icons.settings_outlined),
              tooltip: l10n.homeSettingsTooltip,
              onPressed: () => context.go(Routes.settings),
            ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(text: l10n.homeInboxTab),
              Tab(text: l10n.homeSealedTab),
            ],
          ),
        ),
        body: Woven(
          child: Column(
            children: [
              const Expanded(
                child: TabBarView(
                  children: [InboxList(), UpcomingMessagesList()],
                ),
              ),
              // The lists end above the arrow and button, so neither covers
              // the empty-state text.
              if (hint) SizedBox(height: HintArrow.size.height + buttonRoom),
            ],
          ),
        ),
        floatingActionButton: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (hint) const _StartHere(),
            FloatingActionButton.extended(
              onPressed: () => context.go(Routes.compose),
              icon: const Icon(Icons.history_edu),
              label: Text(l10n.homeNewMessage),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Start here", handwritten beside the arrow to the New message button.
/// Screen readers skip it: the button says what it does. The words shrink to
/// the arrow's height and the screen's width, so large text covers nothing.
class _StartHere extends StatelessWidget {
  const _StartHere();

  @override
  Widget build(BuildContext context) {
    final width =
        MediaQuery.sizeOf(context).width -
        MediaQuery.paddingOf(context).horizontal -
        2 * kFloatingActionButtonMargin;
    return IgnorePointer(
      child: ExcludeSemantics(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: width,
            maxHeight: HintArrow.size.height,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    AppLocalizations.of(context).homeStartHere,
                    style: Knit.of(context).letter,
                  ),
                ),
              ),
              const HintArrow(),
            ],
          ),
        ),
      ),
    );
  }
}
