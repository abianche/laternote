import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/error_message.dart';
import '../../../core/ui/envelope.dart';
import '../../../core/ui/stitches.dart';
import '../../../l10n/app_localizations.dart';
import '../application/inbox.dart';
import 'envelope_tile.dart';
import 'list_notice.dart';

/// The letters of a capsule that opened, by who wrote them. Showing them
/// opens them all; each is read on its own screen, and back returns here.
class OpenedCapsuleScreen extends ConsumerWidget {
  const OpenedCapsuleScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final letters = ref.watch(openedCapsuleProvider(id));
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          letters.value?.firstOrNull?.capsule?.name ?? l10n.capsuleTitle,
        ),
      ),
      body: Woven(
        child: switch (letters) {
          AsyncData(value: []) => ListNotice(
            illustration: const Envelope(width: 120),
            text: l10n.capsuleUnavailable,
          ),
          AsyncData(:final value) => ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 12),
            itemCount: value.length,
            itemBuilder: (context, i) => EnvelopeTile(
              envelope: const Envelope(
                width: 56,
                flap: 1,
                undone: 1,
                stamped: true,
              ),
              title: l10n.capsuleLetterFrom(value[i].sender!),
              subtitle: l10n.inboxWrittenOn(
                MaterialLocalizations.of(
                  context,
                ).formatShortDate(value[i].createdAt),
              ),
              onTap: () => context.push(Routes.message(value[i].id)),
            ),
          ),
          AsyncError() when !letters.isLoading => ListNotice(
            icon: Icons.error_outline,
            text: errorMessage(context, letters)!,
            action: TextButton(
              onPressed: () => ref.invalidate(openedCapsuleProvider(id)),
              child: Text(l10n.commonRetry),
            ),
          ),
          _ => ListNotice(progress: true, text: l10n.capsuleOpening),
        },
      ),
    );
  }
}
