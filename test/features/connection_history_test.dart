import 'package:fl_clash/features/connection/connection_history.dart';
import 'package:fl_clash/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

TrackerInfo _tracker(
  String id,
  DateTime start, {
  int download = 0,
  String? host,
  String destinationIP = '',
}) {
  return TrackerInfo(
    id: id,
    start: start,
    download: download,
    metadata: Metadata(
      network: 'tcp',
      host: host ?? '$id.example.com',
      destinationIP: destinationIP,
    ),
    chains: const ['DIRECT'],
    rule: 'MATCH',
    rulePayload: '',
  );
}

void main() {
  late ConnectionHistory history;
  final now = DateTime.utc(2026, 10, 20, 12);

  setUp(() {
    history = ConnectionHistory();
  });

  test('sorts by newest start regardless of traffic or snapshot order', () {
    final old = _tracker('old', now, download: 10000);
    final recent = _tracker('recent', now.add(const Duration(seconds: 1)));
    final newest = _tracker('newest', now.add(const Duration(seconds: 2)));

    expect(history.update([old, newest, recent], now), [newest, recent, old]);
    expect(history.update([recent, old, newest], now), [newest, recent, old]);
  });

  test('breaks equal start times by id', () {
    final a = _tracker('a', now);
    final b = _tracker('b', now);

    expect(history.update([b, a], now), [a, b]);
    expect(history.update([a, b], now), [a, b]);
  });

  test('refreshes traffic without duplicating or reordering rows', () {
    final old = _tracker('old', now);
    final recent = _tracker('recent', now.add(const Duration(seconds: 1)));
    history.update([old, recent], now);
    final updated = old.copyWith(upload: 100000, download: 200000);

    expect(
      history.update([recent, updated], now.add(const Duration(seconds: 1))),
      [recent, updated],
    );
    expect(history.isActive('old'), isTrue);
  });

  test('retains ended connections through the 30 minute boundary', () {
    final connection = _tracker('a', now);
    history.update([connection], now);

    expect(history.update([], now.add(const Duration(minutes: 29))), [
      connection,
    ]);
    expect(history.isActive('a'), isFalse);
    expect(history.update([], now.add(ConnectionHistory.retention)), [
      connection,
    ]);
    expect(
      history.update(
        [],
        now.add(ConnectionHistory.retention + const Duration(microseconds: 1)),
      ),
      isEmpty,
    );
  });

  test('retention starts from the last active snapshot', () {
    final connection = _tracker('a', now.subtract(const Duration(hours: 2)));
    history.update([connection], now);
    final lastSeen = now.add(const Duration(hours: 1));
    final updated = connection.copyWith(download: 500);
    history.update([updated], lastSeen);

    expect(history.update([], lastSeen.add(const Duration(minutes: 30))), [
      updated,
    ]);
    expect(
      history.update([], lastSeen.add(const Duration(minutes: 31))),
      isEmpty,
    );
  });

  test('never expires a connection that is still active', () {
    final connection = _tracker('a', now.subtract(const Duration(hours: 2)));
    history.update([connection], now);

    expect(history.update([connection], now.add(const Duration(days: 1))), [
      connection,
    ]);
    expect(history.isActive('a'), isTrue);
  });

  test('merges recent history and new connections in time order', () {
    final ended = _tracker('ended', now);
    final active = _tracker('active', now.add(const Duration(minutes: 1)));
    final newest = _tracker('newest', now.add(const Duration(minutes: 2)));
    history.update([active, ended], now);

    expect(
      history.update([newest, active], now.add(const Duration(minutes: 2))),
      [newest, active, ended],
    );
    expect(history.isActive('ended'), isFalse);
    expect(history.isActive('active'), isTrue);
    expect(history.isActive('newest'), isTrue);
  });

  test('a reappearing id updates its entry and retention window', () {
    final connection = _tracker('a', now);
    history.update([connection], now);
    history.update([], now.add(const Duration(minutes: 1)));
    final updated = connection.copyWith(download: 100);
    history.update([updated], now.add(const Duration(minutes: 29)));

    expect(history.isActive('a'), isTrue);
    expect(history.update([], now.add(const Duration(minutes: 59))), [updated]);
    expect(history.update([], now.add(const Duration(minutes: 60))), isEmpty);
  });

  test('keeps only the newest connection for each host in any order', () {
    final old = _tracker('old', now, host: 'apm-fe.xiaohongshu.com');
    final newest = _tracker(
      'newest',
      now.add(const Duration(seconds: 1)),
      host: old.metadata.host,
    );
    final other = _tracker('other', now, host: 'another.test');

    expect(history.update([newest, other, old], now), [newest, other]);
    expect(history.update([old, other, newest], now), [newest, other]);
  });

  test('replaces history with all fields from the latest connection', () {
    final old = _tracker('old', now, host: 'example.com', download: 9000);
    history.update([old], now);
    final newest = _tracker(
      'newest',
      now.add(const Duration(seconds: 1)),
      host: old.metadata.host,
      download: 10,
    ).copyWith(upload: 20, chains: ['Proxy'], rule: 'DOMAIN');

    expect(history.update([newest], now), [newest]);
    final updated = newest.copyWith(download: 50);
    expect(history.update([old, updated], now), [updated]);
    expect(history.isActive('newest'), isTrue);
    expect(history.update([], now), [updated]);
    expect(history.isActive('newest'), isFalse);
  });

  test('keeps latest history while an older connection is still active', () {
    final old = _tracker('old', now, host: 'example.com');
    final newest = _tracker(
      'newest',
      now.add(const Duration(seconds: 1)),
      host: old.metadata.host,
    );
    history.update([old, newest], now);
    final later = now.add(const Duration(hours: 1));

    expect(history.update([old.copyWith(download: 10000)], later), [newest]);
    expect(history.isActive('newest'), isFalse);
    expect(history.update([], later.add(ConnectionHistory.retention)), [
      newest,
    ]);
    expect(history.update([], later.add(const Duration(minutes: 31))), isEmpty);
  });

  test('normalizes host case, whitespace and trailing dots', () {
    final old = _tracker('old', now, host: ' Example.COM. ');
    final newest = _tracker(
      'newest',
      now.add(const Duration(seconds: 1)),
      host: 'example.com',
    );

    expect(history.update([newest, old], now), [newest]);
  });

  test('deduplicates a host across protocols, ports and IPs within an app', () {
    final old = _tracker('old', now, host: 'example.com');
    final newest = old.copyWith(
      id: 'newest',
      start: now.add(const Duration(seconds: 1)),
      metadata: old.metadata.copyWith(
        network: 'udp',
        destinationIP: '192.0.2.1',
        destinationPort: '8443',
        sourcePort: '60000',
      ),
    );

    expect(history.update([old, newest], now), [newest]);
  });

  test('keeps the same host separate for different apps', () {
    final first = _tracker('first', now, host: 'example.com').copyWith(
      metadata: const Metadata(host: 'example.com', process: 'first.app'),
    );
    final second = first.copyWith(
      id: 'second',
      metadata: first.metadata.copyWith(process: 'second.app'),
    );
    expect(history.update([second, first], now), [first, second]);
    expect(history.update([second], now), [first, second]);
    expect(history.isActive('first'), isFalse);
    expect(history.isActive('second'), isTrue);
  });

  test('uses destination IP when the host is missing', () {
    final old = _tracker('old', now, host: '', destinationIP: '192.0.2.1');
    final newest = _tracker(
      'newest',
      now.add(const Duration(seconds: 1)),
      host: ' ',
      destinationIP: '192.0.2.1',
    );
    final other = _tracker('other', now, host: '', destinationIP: '192.0.2.2');

    expect(history.update([old, other, newest], now), [newest, other]);
  });

  test('keeps different hosts sharing an IP and different subdomains', () {
    final a = _tracker(
      'a',
      now,
      host: 'a.example.com',
      destinationIP: '192.0.2.1',
    );
    final b = _tracker(
      'b',
      now,
      host: 'b.example.com',
      destinationIP: '192.0.2.1',
    );
    final ip = _tracker('ip', now, host: '', destinationIP: '192.0.2.1');

    expect(history.update([ip, b, a], now), [a, b, ip]);
  });

  test('keeps unknown destinations separate by connection id', () {
    final a = _tracker('a', now, host: '');
    final b = _tracker('b', now, host: '');

    expect(history.update([b, a], now), [a, b]);
    final updated = a.copyWith(download: 10);
    expect(history.update([updated, b], now), [updated, b]);
  });

  test('breaks equal start times for a host consistently', () {
    final a = _tracker('a', now, host: 'example.com');
    final b = _tracker('b', now, host: a.metadata.host);

    expect(history.update([b, a], now), [a]);
    expect(history.update([a, b], now), [a]);
  });

  test('only expires old history when another connection remains active', () {
    final old = _tracker('old', now);
    final active = _tracker('active', now);
    history.update([old, active], now);

    expect(history.update([active], now.add(const Duration(minutes: 31))), [
      active,
    ]);
    expect(history.isActive('old'), isFalse);
    expect(history.isActive('active'), isTrue);
  });
}
