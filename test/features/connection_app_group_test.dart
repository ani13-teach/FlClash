import 'package:fl_clash/features/connection/connection_app_group.dart';
import 'package:fl_clash/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

TrackerInfo _connection(
  String id, {
  String process = 'cn.kuwo.player',
  String path = '',
  int uid = 0,
  String host = 'example.com',
}) => TrackerInfo(
  id: id,
  start: DateTime.utc(2026),
  metadata: Metadata(
    process: process,
    processPath: path,
    uid: uid,
    host: host,
    network: 'tcp',
  ),
  chains: const ['DIRECT'],
  rule: 'MATCH',
  rulePayload: '',
);

List<ConnectionAppGroup> _groups(
  List<TrackerInfo> connections, {
  String query = '',
  List<String> keywords = const [],
}) => ConnectionAppGroup.fromState(
  TrackerInfosState(
    trackerInfos: connections,
    query: query,
    keywords: keywords,
  ),
  const {'cn.kuwo.player': '酷我音乐'},
  unknownLabel: 'Unknown',
);

void main() {
  test('combines twelve connections under one app without losing records', () {
    final connections = List.generate(12, (index) => _connection('$index'));
    final groups = _groups(connections);
    expect(groups, hasLength(1));
    expect(groups.single.name, '酷我音乐');
    expect(groups.single.connections, connections);
  });

  test('keeps separate apps with the same host and follows input order', () {
    final a = _connection('a');
    final b = _connection('b', process: 'browser');
    final groups = _groups([b, a]);
    expect(groups.map((group) => group.name), ['browser', '酷我音乐']);
    expect(groups.last.connections, [a]);
  });

  test('separates identical process names from different paths', () {
    final a = _connection('a', process: 'app.exe', path: r'C:\one\app.exe');
    final b = _connection('b', process: 'app.exe', path: r'C:\two\app.exe');
    expect(_groups([a, b]), hasLength(2));
    final noProcess = _connection('c', process: '', path: '/usr/bin/browser');
    expect(_groups([noProcess]).single.name, 'browser');
  });

  test('uses UID then unknown when process information is missing', () {
    final groups = _groups([
      _connection('a', process: '', uid: 10001),
      _connection('b', process: '', uid: 10002),
      _connection('c', process: ''),
      _connection('d', process: ''),
    ]);
    expect(groups.map((group) => group.name), [
      'UID 10001',
      'UID 10002',
      'Unknown',
    ]);
    expect(groups.last.connections, hasLength(2));
  });

  test('searches display names, packages, destinations and proxy chains', () {
    final a = _connection('a', host: 'alpha.test');
    final b = _connection('b', host: 'beta.test');
    for (final query in ['酷我', 'CN.KUWO', 'direct']) {
      expect(_groups([a, b], query: query).single.connections, [a, b]);
    }
    expect(_groups([a, b], query: 'alpha').single.connections, [a]);
    expect(_groups([a, b], query: 'missing'), isEmpty);
  });

  test('applies keywords even when searching by app name', () {
    final a = _connection('a');
    final b = _connection('b').copyWith(chains: ['Proxy']);
    expect(
      _groups([a, b], query: '酷我', keywords: ['DIRECT']).single.connections,
      [a],
    );
    expect(_groups([a], keywords: ['missing']), isEmpty);
    expect(_groups([]), isEmpty);
  });
}
