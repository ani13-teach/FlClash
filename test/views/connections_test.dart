import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/core/controller.dart';
import 'package:fl_clash/core/interface.dart';
import 'package:fl_clash/features/features.dart';
import 'package:fl_clash/features/connection/connection_app_list.dart';
import 'package:fl_clash/providers/app.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/core.dart';
import 'package:fl_clash/providers/database.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/views/connection/connections.dart';
import 'package:fl_clash/widgets/null_status.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/test_app.dart';
import '../helpers/test_profiles.dart';

class MockCoreHandlerInterface extends Mock implements CoreHandlerInterface {}

TrackerInfo _tracker({
  required String id,
  String host = 'example.com',
  String process = 'curl',
  List<String> chains = const ['Proxy'],
  int upload = 0,
  int download = 0,
  DateTime? start,
}) {
  return TrackerInfo(
    id: id,
    upload: upload,
    download: download,
    start: start ?? DateTime.utc(2026),
    metadata: Metadata(
      network: 'tcp',
      host: host,
      destinationIP: '1.1.1.1',
      destinationPort: '443',
      process: process,
    ),
    chains: chains,
    rule: 'DOMAIN',
    rulePayload: host,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockCoreHandlerInterface core;
  late ProviderContainer container;

  setUp(() {
    core = MockCoreHandlerInterface();
    container = ProviderContainer(
      overrides: [
        profilesProvider.overrideWith(TestProfiles.new),
        coreHandlerProvider.overrideWithValue(CoreController.scoped(core)),
      ],
    );
    globalState.container = container;
  });

  tearDown(() => container.dispose());

  Future<void> pumpConnections(
    WidgetTester tester, {
    bool openApp = true,
    Size size = const Size(1400, 1000),
  }) async {
    final sizeSubscription = container.listen(viewSizeProvider, (_, _) {});
    addTearDown(sizeSubscription.close);
    container.read(viewSizeProvider.notifier).value = size;
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const TestApp(child: ConnectionsView()),
      ),
    );
    await tester.pump();
    await tester.pump();
    if (openApp && find.text('curl').evaluate().isNotEmpty) {
      await tester.tap(find.text('curl'));
      await tester.pumpAndSettle();
    }
  }

  Future<void> teardownView(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));
  }

  testWidgets('shows the empty state when core reports no connections', (
    tester,
  ) async {
    when(core.getConnections).thenAnswer((_) async => const <TrackerInfo>[]);

    await pumpConnections(tester);

    expect(find.byType(NullStatus), findsOneWidget);
    expect(tester.takeException(), null);

    await teardownView(tester);
  });

  testWidgets('renders one row per connection inside an app', (tester) async {
    when(core.getConnections).thenAnswer(
      (_) async => [
        _tracker(id: 'a', host: 'alpha.test'),
        _tracker(id: 'b', host: 'beta.test'),
      ],
    );

    await pumpConnections(tester);
    await tester.pump(commonDuration);
    await tester.pump(commonDuration);

    expect(find.byType(NullStatus), findsNothing);
    expect(find.textContaining('alpha.test'), findsWidgets);
    expect(find.textContaining('beta.test'), findsWidgets);
    expect(tester.takeException(), null);

    await teardownView(tester);
  });

  testWidgets('groups apps and opens connections before basic details', (
    tester,
  ) async {
    when(core.getConnections).thenAnswer(
      (_) async => [
        for (var index = 0; index < 12; index++)
          _tracker(
            id: '$index',
            host: 'host$index.test',
            process: 'cn.kuwo.player',
          ),
        _tracker(id: 'browser', process: 'browser'),
      ],
    );
    final subscription = container.listen(packagesProvider, (_, _) {});
    addTearDown(subscription.close);
    container.read(packagesProvider.notifier).value = const [
      Package(
        packageName: 'cn.kuwo.player',
        label: '酷我音乐',
        system: false,
        internet: true,
        lastUpdateTime: 0,
      ),
    ];
    await pumpConnections(tester, openApp: false);
    expect(find.text('酷我音乐'), findsOneWidget);
    expect(find.text('12 connections'), findsOneWidget);
    expect(find.text('browser'), findsOneWidget);
    expect(find.byType(TrackerInfoItem), findsNothing);

    await tester.tap(find.text('酷我音乐'));
    await tester.pumpAndSettle();
    final list = tester.widget<TrackerInfoAnimatedList>(
      find.byType(TrackerInfoAnimatedList),
    );
    expect(list.trackerInfos, hasLength(12));
    expect(
      list.trackerInfos.every(
        (item) => item.metadata.process == 'cn.kuwo.player',
      ),
      isTrue,
    );
    expect(find.byType(TrackerInfoDetailView), findsNothing);
    await tester.tap(find.textContaining('host0.test').first);
    await tester.pumpAndSettle();
    expect(find.byType(TrackerInfoDetailView), findsOneWidget);
    expect(find.text('Basic info'), findsOneWidget);
    expect(find.text('Address'), findsOneWidget);
    expect(tester.takeException(), null);
    await teardownView(tester);
  });

  testWidgets(
    'keeps same-host records in separate apps and updates an open app',
    (tester) async {
      var connections = [
        _tracker(id: 'a', process: 'first'),
        _tracker(id: 'b', process: 'second'),
      ];
      when(core.getConnections).thenAnswer((_) async => connections);
      await pumpConnections(tester, openApp: false);
      expect(find.text('first'), findsOneWidget);
      expect(find.text('second'), findsOneWidget);
      await tester.tap(find.text('first'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('a')), findsOneWidget);
      expect(find.byKey(const Key('b')), findsNothing);
      connections = [
        ...connections,
        _tracker(id: 'c', process: 'first', host: 'new.test'),
      ];
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('c')), findsOneWidget);
      expect(tester.takeException(), null);
      await teardownView(tester);
    },
  );

  testWidgets('app-name search also keeps connections visible after opening', (
    tester,
  ) async {
    when(core.getConnections).thenAnswer((_) async => [_tracker(id: 'a')]);
    await pumpConnections(tester, openApp: false);
    final list = tester.widget<ConnectionAppList>(
      find.byType(ConnectionAppList),
    );
    list.listController.search('curl');
    await tester.pumpAndSettle();
    await tester.tap(find.text('curl'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('a')), findsOneWidget);
    expect(tester.takeException(), null);
    await teardownView(tester);
  });

  for (final size in [
    const Size(320, 740),
    const Size(390, 844),
    const Size(1400, 1000),
  ]) {
    testWidgets('opens details and returns through both levels at $size', (
      tester,
    ) async {
      const process = 'an.application.with.a.very.long.process.name';
      when(core.getConnections).thenAnswer(
        (_) async => [
          _tracker(
            id: 'long',
            process: process,
            host: 'a.very.long.destination.name.example.test',
          ),
        ],
      );
      await pumpConnections(tester, openApp: false, size: size);
      await tester.tap(find.text(process));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('long')), findsOneWidget);
      await tester.tap(find.textContaining('destination.name').first);
      await tester.pumpAndSettle();
      expect(find.byType(TrackerInfoDetailView), findsOneWidget);
      final detailContext = tester.element(find.byType(TrackerInfoDetailView));
      Navigator.of(detailContext).pop();
      await tester.pumpAndSettle();
      expect(find.byType(TrackerInfoDetailView), findsNothing);
      expect(find.byKey(const Key('long')), findsOneWidget);
      final connectionContext = tester.element(find.byKey(const Key('long')));
      Navigator.of(connectionContext).pop();
      await tester.pumpAndSettle();
      expect(find.byType(TrackerInfoItem), findsNothing);
      expect(find.text(process), findsOneWidget);
      expect(tester.takeException(), null);
      await teardownView(tester);
    });
  }

  IconButton blockButton(WidgetTester tester, String id) {
    final row = tester.widget<TrackerInfoItem>(find.byKey(Key(id)));
    return row.trailing! as IconButton;
  }

  testWidgets('shows only the latest connection for each host', (tester) async {
    final old = _tracker(
      id: 'old',
      host: 'apm-fe.xiaohongshu.com',
      download: 9000,
    );
    final newest = old.copyWith(
      id: 'newest',
      start: old.start.add(const Duration(seconds: 1)),
      download: 10,
      chains: ['DIRECT'],
    );
    when(core.getConnections).thenAnswer((_) async => [newest, old]);

    await pumpConnections(tester);

    expect(find.byType(TrackerInfoItem), findsOneWidget);
    expect(
      tester.widget<TrackerInfoItem>(find.byType(TrackerInfoItem)).trackerInfo,
      newest,
    );
    expect(find.byKey(const Key('old')), findsNothing);
    expect(tester.takeException(), null);

    await teardownView(tester);
  });

  testWidgets('updates a host row without a duplicate during animation', (
    tester,
  ) async {
    final old = _tracker(id: 'old', host: 'example.com');
    final newest = old.copyWith(
      id: 'newest',
      start: old.start.add(const Duration(seconds: 1)),
      upload: 100,
    );
    var connections = [old];
    when(core.getConnections).thenAnswer((_) async => connections);
    await pumpConnections(tester);

    connections = [old, newest];
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();

    expect(find.byType(TrackerInfoItem), findsOneWidget);
    expect(find.byKey(const Key('old')), findsNothing);
    expect(blockButton(tester, 'newest').onPressed, isNotNull);
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.byType(TrackerInfoItem), findsOneWidget);

    connections = [old];
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();

    expect(find.byType(TrackerInfoItem), findsOneWidget);
    expect(blockButton(tester, 'newest').onPressed, isNull);
    expect(tester.takeException(), null);

    await teardownView(tester);
  });

  testWidgets('blocks the latest connection represented by the host row', (
    tester,
  ) async {
    final old = _tracker(id: 'old', host: 'example.com');
    final newest = old.copyWith(
      id: 'newest',
      start: old.start.add(const Duration(seconds: 1)),
    );
    var connections = [old, newest];
    when(core.getConnections).thenAnswer((_) async => connections);
    when(() => core.closeConnection('newest')).thenAnswer((_) async {
      connections = [old];
      return true;
    });
    await pumpConnections(tester);

    await tester.tap(find.byIcon(Icons.block));
    await tester.pump();

    verify(() => core.closeConnection('newest')).called(1);
    verifyNever(() => core.closeConnection('old'));
    expect(find.byType(TrackerInfoItem), findsOneWidget);
    expect(blockButton(tester, 'newest').onPressed, isNull);
    expect(tester.takeException(), null);

    await teardownView(tester);
  });

  testWidgets('orders rows by newest start regardless of traffic', (
    tester,
  ) async {
    when(core.getConnections).thenAnswer(
      (_) async => [
        _tracker(id: 'a', host: 'alpha.test', download: 100),
        _tracker(id: 'b', host: 'beta.test', upload: 300, download: 300),
        _tracker(
          id: 'c',
          host: 'gamma.test',
          download: 100,
          start: DateTime.utc(2026, 2),
        ),
      ],
    );

    await pumpConnections(tester);

    double topOf(String host) =>
        tester.getTopLeft(find.textContaining(host).first).dy;
    expect(topOf('gamma.test'), lessThan(topOf('alpha.test')));
    expect(topOf('alpha.test'), lessThan(topOf('beta.test')));
    expect(tester.takeException(), null);

    await teardownView(tester);
  });

  testWidgets('keeps ended rows and disables their block buttons', (
    tester,
  ) async {
    var connections = [
      _tracker(id: 'a', host: 'alpha.test'),
      _tracker(id: 'b', host: 'beta.test'),
    ];
    when(core.getConnections).thenAnswer((_) async => connections);
    await pumpConnections(tester);

    expect(blockButton(tester, 'a').onPressed, isNotNull);
    connections = [connections.last];
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();

    expect(find.textContaining('alpha.test'), findsWidgets);
    expect(blockButton(tester, 'a').onPressed, isNull);
    expect(blockButton(tester, 'b').onPressed, isNotNull);
    expect(tester.takeException(), null);

    await teardownView(tester);
  });

  testWidgets('closing one connection preserves its displayed record', (
    tester,
  ) async {
    var connections = [_tracker(id: 'a', host: 'alpha.test')];
    when(core.getConnections).thenAnswer((_) async => connections);
    when(() => core.closeConnection('a')).thenAnswer((_) async {
      connections = [];
      return true;
    });
    await pumpConnections(tester);

    await tester.tap(find.byIcon(Icons.block));
    await tester.pump();
    await tester.pump(commonDuration);

    verify(() => core.closeConnection('a')).called(1);
    expect(find.textContaining('alpha.test'), findsWidgets);
    expect(blockButton(tester, 'a').onPressed, isNull);
    expect(tester.takeException(), null);

    await teardownView(tester);
  });

  testWidgets('closing all connections preserves their displayed records', (
    tester,
  ) async {
    var connections = [_tracker(id: 'a', host: 'alpha.test')];
    when(core.getConnections).thenAnswer((_) async => connections);
    when(core.closeConnections).thenAnswer((_) async {
      connections = [];
      return true;
    });
    await pumpConnections(tester, openApp: false);

    await tester.tap(find.byIcon(Icons.delete_sweep_outlined));
    await tester.pump();
    await tester.pump(commonDuration);

    verify(core.closeConnections).called(1);
    await tester.tap(find.text('curl'));
    await tester.pumpAndSettle();
    expect(find.textContaining('alpha.test'), findsWidgets);
    expect(blockButton(tester, 'a').onPressed, isNull);
    expect(tester.takeException(), null);

    await teardownView(tester);
  });

  testWidgets('keeps existing records when a later poll fails', (tester) async {
    when(
      core.getConnections,
    ).thenAnswer((_) async => [_tracker(id: 'a', host: 'alpha.test')]);
    await pumpConnections(tester);
    when(core.getConnections).thenThrow(StateError('core down'));

    await tester.pump(const Duration(seconds: 1));
    await tester.pump();

    expect(find.textContaining('alpha.test'), findsWidgets);
    expect(tester.takeException(), null);

    await teardownView(tester);
  });

  testWidgets('keeps the empty state when core throws', (tester) async {
    when(core.getConnections).thenThrow(StateError('core down'));

    await pumpConnections(tester);

    expect(find.byType(NullStatus), findsOneWidget);
    expect(tester.takeException(), null);

    await teardownView(tester);
  });

  testWidgets('stops polling once the view is disposed', (tester) async {
    when(core.getConnections).thenAnswer((_) async => const <TrackerInfo>[]);

    await pumpConnections(tester);
    await teardownView(tester);
    clearInteractions(core);

    await tester.pump(const Duration(seconds: 3));

    verifyNever(core.getConnections);
  });
}
