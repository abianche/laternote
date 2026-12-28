import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/ui/fade_out_bottom.dart';
import '../../../core/ui/stitches.dart';
import '../../../core/ui/wordmark.dart';
import '../../../l10n/app_localizations.dart';
import '../../messages/application/guest_capsule.dart';
import '../../messages/presentation/inbox_list.dart';
import '../../messages/presentation/upcoming_messages_list.dart';
import 'pocket_bar.dart';

/// Home's tabs, in order.
enum HomeTab { inbox, sealed }

/// Landing page: the inbox of released messages and the list of
/// sealed ones, switched with the two pockets below them or a swipe, with a
/// blank page behind the pockets for a new letter. The app bar leads to the guest-book capsule and marks one still collecting letters.
class HomeShell extends ConsumerWidget {
  const HomeShell({super.key, this.initialTab = HomeTab.inbox});

  final HomeTab initialTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final collecting = ref.watch(guestCapsuleProvider).value != null;
    return DefaultTabController(
      length: HomeTab.values.length,
      initialIndex: initialTab.index,
      animationDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : null,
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
        ),
        body: const Woven(
          child: FadeOutBottom(
            child: TabBarView(children: [InboxList(), UpcomingMessagesList()]),
          ),
        ),
        bottomNavigationBar: const PocketBar(),
      ),
    );
  }
}
