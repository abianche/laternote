import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/error_message.dart';
import '../../../l10n/app_localizations.dart';
import '../application/delete_opened_message_controller.dart';

/// Asks to confirm, then deletes opened letter [id] and says how it went.
/// [onDeleted] runs once the letter is gone, e.g. to leave its screen.
Future<void> confirmDeleteOpenedMessage(
  BuildContext context,
  WidgetRef ref,
  String id, {
  VoidCallback? onDeleted,
}) async {
  // Read before awaiting: the caller may be gone once the dialog closes.
  final controller = ref.read(deleteOpenedMessageControllerProvider.notifier);
  final messenger = ScaffoldMessenger.of(context);
  final l10n = AppLocalizations.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.messageDeleteTitle),
      content: Text(l10n.messageDeleteContent),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.commonCancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(l10n.commonDelete),
        ),
      ],
    ),
  );
  if (!(confirmed ?? false)) return;
  final result = await controller.delete(id);
  if (result.isLoading) return;
  // No context from here on: an inbox row is gone once its letter is.
  final error = asyncErrorText(l10n, result);
  if (error == null) onDeleted?.call();
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(error ?? l10n.messageDeleted)));
}
