import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/ui/button_seal.dart';
import '../../../core/ui/knit.dart';
import '../../../core/ui/stitches.dart';
import '../../../l10n/app_localizations.dart';
import '../application/compose_controllers.dart';
import '../application/voice_controllers.dart';
import 'voice_recorder_card.dart';

/// Compose's bottom bar, for [Scaffold.bottomNavigationBar]: what can be added
/// to the letter, and "Seal…". It sits above the keyboard, and says when the
/// draft isn't saved.
///
/// An item already in the letter is marked, and shows its card instead of
/// adding another. "Seal…" goes below the items when it doesn't fit beside
/// them. When the keyboard leaves little room, the items are only icons and
/// "Seal…" only text.
class ComposeBar extends ConsumerWidget {
  const ComposeBar({
    super.key,
    required this.placeOpen,
    required this.onAddPlace,
    required this.onShowVoice,
    required this.onShowImage,
    required this.onShowPlace,
    required this.onSeal,
  });

  /// Whether the place's card is shown, also while still blank.
  final bool placeOpen;
  final VoidCallback onAddPlace;
  final VoidCallback onShowVoice;
  final VoidCallback onShowImage;
  final VoidCallback onShowPlace;
  final VoidCallback onSeal;

  /// With the keyboard open and less height than this left, the text being
  /// written needs the room more than the items' names do.
  static const _shortHeight = 340.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final draft = ref.watch(composeDraftProvider).requireValue;
    final recorder = ref.watch(voiceRecorderProvider.select((r) => r.phase));
    final attaching = ref.watch(attachImageControllerProvider).isLoading;
    final saveFailed = ref.watch(draftSaveFailedProvider);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final short =
        keyboard > 0 &&
        MediaQuery.sizeOf(context).height - keyboard < _shortHeight;

    final hasVoice = draft.audio != null;
    final hasImage = draft.image != null;
    final items = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        _BarItem(
          icon: Icons.mic_none,
          label: l10n.composeVoice,
          tooltip: hasVoice || recorder == RecorderPhase.recording
              ? l10n.composeShowVoice
              : l10n.voiceRecord,
          added: hasVoice,
          iconOnly: short,
          onPressed: switch (recorder) {
            RecorderPhase.busy => null,
            RecorderPhase.recording => onShowVoice,
            RecorderPhase.idle =>
              hasVoice ? onShowVoice : () => recordVoice(context, ref),
          },
        ),
        _BarItem(
          icon: Icons.image_outlined,
          label: l10n.composePhoto,
          tooltip: hasImage ? l10n.composeShowImage : l10n.composeAddImage,
          added: hasImage,
          iconOnly: short,
          onPressed: attaching
              ? null
              : hasImage
              ? onShowImage
              : () {
                  // The keyboard would cover the photo.
                  FocusManager.instance.primaryFocus?.unfocus();
                  ref.read(attachImageControllerProvider.notifier).pick();
                },
        ),
        _BarItem(
          icon: Icons.place_outlined,
          label: l10n.composePlace,
          tooltip: placeOpen ? l10n.composeShowPlace : l10n.composeAddPlace,
          added: draft.sealedPlace != null,
          iconOnly: short,
          onPressed: placeOpen ? onShowPlace : onAddPlace,
        ),
      ],
    );
    final seal = FilledButton.icon(
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 18),
      ),
      // What is being recorded or attached isn't in the draft yet.
      onPressed: recorder != RecorderPhase.idle || attaching ? null : onSeal,
      // A cream disc so the red sewn button shows on the red one.
      icon: short
          ? null
          : DecoratedBox(
              decoration: BoxDecoration(
                color: scheme.onPrimary,
                shape: BoxShape.circle,
              ),
              child: const Padding(
                padding: EdgeInsets.all(1),
                child: ButtonSeal(size: 22),
              ),
            ),
      label: Text(l10n.composeSeal),
    );

    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surface,
          border: Border(
            top: BorderSide(color: scheme.outlineVariant, width: 1.5),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: 12,
              vertical: short ? 2 : 8,
            ),
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: short ? 1.3 : double.infinity,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (saveFailed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          l10n.composeSaveFailed,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.error,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  OverflowBar(
                    alignment: MainAxisAlignment.spaceBetween,
                    spacing: 4,
                    overflowSpacing: 4,
                    overflowAlignment: OverflowBarAlignment.center,
                    children: [items, seal],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Something the letter can hold: an icon over its name, on a mustard patch
/// with a check once [added]. Faded while [onPressed] is null.
class _BarItem extends StatelessWidget {
  const _BarItem({
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.added,
    required this.iconOnly,
    required this.onPressed,
  });

  final IconData icon;
  final String label;

  /// What it does, also for screen readers.
  final String tooltip;
  final bool added;

  /// Leaves [label] to screen readers.
  final bool iconOnly;
  final VoidCallback? onPressed;

  static const _radius = 14.0;

  @override
  Widget build(BuildContext context) {
    final knit = Knit.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ink = added ? knit.outline : scheme.onSurface;
    return Flexible(
      // The tooltip would be a node of its own.
      child: MergeSemantics(
        child: Semantics(
          button: true,
          enabled: onPressed != null,
          label: iconOnly ? label : null,
          value: added ? AppLocalizations.of(context).composeInLetter : null,
          child: Tooltip(
            message: tooltip,
            child: Material(
              type: MaterialType.transparency,
              child: Ink(
                decoration: ShapeDecoration(
                  color: added ? knit.patch : null,
                  shape: StitchedBorder(
                    radius: _radius,
                    stitch: added
                        ? knit.outline.withValues(alpha: 0.4)
                        : Colors.transparent,
                    inset: 3.5,
                  ),
                ),
                child: InkWell(
                  onTap: onPressed,
                  borderRadius: const BorderRadius.all(
                    Radius.circular(_radius),
                  ),
                  child: Opacity(
                    opacity: onPressed == null ? 0.4 : 1,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: 52,
                        minHeight: 48,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Icon(icon, color: ink),
                                if (added)
                                  const Positioned(
                                    top: -4,
                                    right: -10,
                                    child: _AddedMark(),
                                  ),
                              ],
                            ),
                            if (!iconOnly)
                              // Very large names shrink to a third of the bar.
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  label,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: ink,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AddedMark extends StatelessWidget {
  const _AddedMark();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.secondary,
        shape: BoxShape.circle,
      ),
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Icon(Icons.check, size: 11, color: scheme.onSecondary),
      ),
    );
  }
}
