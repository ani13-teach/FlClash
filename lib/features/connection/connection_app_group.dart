import 'package:fl_clash/models/models.dart';

class ConnectionAppGroup {
  final String key;
  final String process;
  final String name;
  final List<TrackerInfo> connections;

  const ConnectionAppGroup({
    required this.key,
    required this.process,
    required this.name,
    required this.connections,
  });

  static String keyOf(TrackerInfo connection) {
    final metadata = connection.metadata;
    final path = metadata.processPath.trim();
    if (path.isNotEmpty) return 'path:$path';
    final process = metadata.process.trim();
    if (process.isNotEmpty) return 'process:$process';
    if (metadata.uid != 0) return 'uid:${metadata.uid}';
    return 'unknown';
  }

  static List<ConnectionAppGroup> fromState(
    TrackerInfosState state,
    Map<String, String> labels, {
    required String unknownLabel,
  }) {
    final grouped = <String, List<TrackerInfo>>{};
    for (final connection in state.copyWith(query: '').list) {
      grouped.putIfAbsent(keyOf(connection), () => []).add(connection);
    }
    final result = <ConnectionAppGroup>[];
    for (final entry in grouped.entries) {
      final metadata = entry.value.first.metadata;
      final process = metadata.process.trim();
      final path = metadata.processPath.trim();
      final name =
          labels[process] ??
          (process.isNotEmpty
              ? process
              : path.isNotEmpty
              ? path.split(RegExp(r'[/\\]')).last
              : metadata.uid != 0
              ? 'UID ${metadata.uid}'
              : unknownLabel);
      final connections =
          name.toLowerCase().contains(state.query.trim().toLowerCase())
          ? entry.value
          : state.copyWith(trackerInfos: entry.value).list;
      if (connections.isEmpty) continue;
      result.add(
        ConnectionAppGroup(
          key: entry.key,
          process: process,
          name: name,
          connections: connections,
        ),
      );
    }
    return result;
  }
}
