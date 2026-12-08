// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'appearance.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Whether the app is light, dark or follows the system. A choice that can't
/// be read counts as [ThemeMode.system].

@ProviderFor(Appearance)
final appearanceProvider = AppearanceProvider._();

/// Whether the app is light, dark or follows the system. A choice that can't
/// be read counts as [ThemeMode.system].
final class AppearanceProvider
    extends $AsyncNotifierProvider<Appearance, ThemeMode> {
  /// Whether the app is light, dark or follows the system. A choice that can't
  /// be read counts as [ThemeMode.system].
  AppearanceProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'appearanceProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$appearanceHash();

  @$internal
  @override
  Appearance create() => Appearance();
}

String _$appearanceHash() => r'2366ab3754a089123ca42074df406463943fb8a7';

/// Whether the app is light, dark or follows the system. A choice that can't
/// be read counts as [ThemeMode.system].

abstract class _$Appearance extends $AsyncNotifier<ThemeMode> {
  FutureOr<ThemeMode> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<ThemeMode>, ThemeMode>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<ThemeMode>, ThemeMode>,
              AsyncValue<ThemeMode>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
