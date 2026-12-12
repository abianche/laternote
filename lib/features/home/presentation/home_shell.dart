import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../app/routes.dart';
import '../../../core/ui/hint_arrow.dart';
import '../../../core/ui/stitches.dart';
import '../../../core/ui/wordmark.dart';
import '../../../l10n/app_localizations.dart';
import '../../messages/presentation/inbox_list.dart';
import '../../messages/presentation/upcoming_messages_list.dart';
import '../../tutorial/application/new_message_hint.dart';

/// Home's tabs, in order.
enum HomeTab { inbox, sealed }

/// Landing page: the inbox of released messages and the list of
/// sealed ones, in two tabs. Until compose is first opened, an arrow points
/// a new user at the New message button.
class HomeShell extends ConsumerWidget {
  const HomeShell({super.key, this.initialTab = HomeTab.inbox});

  final HomeTab initialTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final hint = ref.watch(showNewMessageHintProvider);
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
            if (hint) const HintArrow(),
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
