import 'package:fl_clash/models/models.dart';

import 'connection_app_group.dart';

class ConnectionHistory {
  static const retention = Duration(minutes: 30);

  final _entries = <String, ({TrackerInfo info, DateTime lastSeen})>{};
  Set<String> _activeIds = {};

  bool isActive(String id) => _activeIds.contains(id);

  static String keyOf(TrackerInfo connection) {
    final appKey = ConnectionAppGroup.keyOf(connection);
    final prefix = '${appKey.length}:$appKey|';
    final host = connection.metadata.host.trim().toLowerCase().replaceFirst(
      RegExp(r'\.$'),
      '',
    );
    if (host.isNotEmpty) {
      return '${prefix}host:$host';
    }
    final ip = connection.metadata.destinationIP.trim().toLowerCase();
    return ip.isNotEmpty ? '${prefix}ip:$ip' : 'id:${connection.id}';
  }

  List<TrackerInfo> update(List<TrackerInfo> connections, DateTime now) {
    _activeIds = {for (final connection in connections) connection.id};
    final activeKeys = <String>{};
    for (final connection in connections) {
      final key = keyOf(connection);
      activeKeys.add(key);
      final previous = _entries[key]?.info;
      final info =
          previous == null ||
              connection.id == previous.id ||
              _compare(connection, previous) < 0
          ? connection
          : previous;
      _entries[key] = (info: info, lastSeen: now);
    }
    _entries.removeWhere(
      (key, entry) =>
          !activeKeys.contains(key) &&
          now.difference(entry.lastSeen) > retention,
    );
    return _entries.values.map((entry) => entry.info).toList()..sort(_compare);
  }

  static int _compare(TrackerInfo a, TrackerInfo b) {
    final start = b.start.compareTo(a.start);
    return start != 0 ? start : a.id.compareTo(b.id);
  }
}
