import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:laternote/core/app_error.dart';
import 'package:laternote/features/messages/application/inbox_grouping.dart';
import 'package:laternote/features/messages/application/inbox_groups.dart';
import 'package:laternote/features/messages/data/inbox_grouping_repository.dart';
import 'package:laternote/features/messages/data/messages_repository.dart';

import '../fake_inbox_grouping_repository.dart';
import '../fake_messages_repository.dart';

/// What [g] is named after: a year, a place, or null for no place.
Object? nameOf(InboxGroup g) => switch (g.label) {
  YearGroupLabel(:final year) => year,
  PlaceGroupLabel(:final place) => place,
  NoPlaceGroupLabel() => null,
};

void main() {
  ProviderContainer container(
    InboxGroupingRepository grouping, {
    FakeMessagesRepository? messages,
  }) => ProviderContainer.test(
    overrides: [
      inboxGroupingRepositoryProvider.overrideWithValue(grouping),
      messagesRepositoryProvider.overrideWithValue(
        messages ?? FakeMessagesRepository(),
      ),
    ],
  );

  test('reads the saved choice', () async {
    final c = container(
      FakeInboxGroupingRepository(grouping: InboxGrouping.place),
    );

    expect(
      await c.read(inboxGroupingControllerProvider.future),
      InboxGrouping.place,
    );
  });

  test('a choice that cannot be read counts as none made', () async {
    final c = container(FakeInboxGroupingRepository(failRead: true));

    expect(
      await c.read(inboxGroupingControllerProvider.future),
      InboxGrouping.yearWritten,
    );
  });

  test('choosing a grouping applies and saves it', () async {
    final repository = FakeInboxGroupingRepository();
    final c = container(repository);
    await c.read(inboxGroupingControllerProvider.future);

    await c
        .read(inboxGroupingControllerProvider.notifier)
        .choose(InboxGrouping.yearOpened);

    expect(
      c.read(inboxGroupingControllerProvider).value,
      InboxGrouping.yearOpened,
    );
    expect(repository.grouping, InboxGrouping.yearOpened);
  });

  test('a choice that cannot be saved still applies, and throws', () async {
    final c = container(FakeInboxGroupingRepository(failSave: true));
    await c.read(inboxGroupingControllerProvider.future);

    await expectLater(
      c
          .read(inboxGroupingControllerProvider.notifier)
          .choose(InboxGrouping.place),
      throwsA(isA<UnexpectedError>()),
    );
    expect(c.read(inboxGroupingControllerProvider).value, InboxGrouping.place);
  });

  group('inboxSections', () {
    test('keeps new letters apart and groups the opened ones', () async {
      final messages = FakeMessagesRepository()
        ..available.addAll([
          released('new'),
          released('read', openedAt: DateTime(2030, 1, 5), place: 'Rome'),
        ]);
      final repository = FakeInboxGroupingRepository(
        grouping: InboxGrouping.place,
      );
      final c = container(repository, messages: messages);

      final sections = await c.read(inboxSectionsProvider.future);

      expect([for (final m in sections.fresh) m.id], ['new']);
      expect([for (final g in sections.groups) nameOf(g)], ['Rome']);
    });

    test('regroups when the grouping changes', () async {
      final messages = FakeMessagesRepository()
        ..available.add(released('read', openedAt: DateTime(2030, 1, 5)));
      final c = container(FakeInboxGroupingRepository(), messages: messages);
      c.listen(inboxSectionsProvider, (_, _) {});
      expect(
        nameOf((await c.read(inboxSectionsProvider.future)).groups.single),
        2029,
      );

      await c
          .read(inboxGroupingControllerProvider.notifier)
          .choose(InboxGrouping.yearOpened);

      expect(
        nameOf((await c.read(inboxSectionsProvider.future)).groups.single),
        2030,
      );
    });
  });
}
