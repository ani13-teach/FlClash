import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'connection_app_group.dart';
import 'connection_history.dart';
import 'tracker_info_list.dart';

class ConnectionAppList extends ConsumerWidget {
  final TrackerInfoListController listController;
  final ScrollController scrollController;
  final ValueListenable<Set<String>> activeIds;
  final Future<void> Function(String id) onBlock;

  const ConnectionAppList({
    super.key,
    required this.listController,
    required this.scrollController,
    required this.activeIds,
    required this.onBlock,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final labels = {
      for (final package in ref.watch(packagesProvider))
        package.packageName: package.label,
    };
    final l10n = context.appLocalizations;
    return ValueListenableBuilder<TrackerInfosState>(
      valueListenable: listController,
      builder: (context, state, _) {
        final groups = ConnectionAppGroup.fromState(
          state,
          labels,
          unknownLabel: l10n.unknown,
        );
        return NullStatusSwitcher(
          isEmpty: groups.isEmpty,
          nullStatus: NullStatus(
            label: l10n.nullTip(l10n.connections),
            illustration: NullStatusIllustration.connections,
          ),
          child: KeyedAnimatedList<ConnectionAppGroup>(
            controller: scrollController,
            items: groups,
            keyOf: (group) => group.key,
            separator: const Divider(height: 0),
            itemBuilder: (context, group) => ListItem(
              key: ValueKey('app:${group.key}'),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              leading: PackageIcon(
                packageName: group.process,
                size: 44,
                placeholder: SizedBox(
                  width: 44,
                  height: 44,
                  child: Icon(
                    Icons.apps,
                    color: context.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              title: Text(
                group.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(l10n.connectionsCount(group.connections.length)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => showExtend(
                context,
                props: const ExtendProps(maxWidth: 560),
                builder: (_) => _AppConnectionsView(
                  appKey: group.key,
                  onClickKeyword: (keyword) {
                    context.commonScaffoldState?.addKeyword(keyword);
                  },
                  title: group.name,
                  listController: listController,
                  activeIds: activeIds,
                  onBlock: onBlock,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _AppConnectionsView extends ConsumerWidget {
  final String appKey;
  final String title;
  final ValueChanged<String> onClickKeyword;
  final TrackerInfoListController listController;
  final ValueListenable<Set<String>> activeIds;
  final Future<void> Function(String id) onBlock;

  const _AppConnectionsView({
    required this.appKey,
    required this.onClickKeyword,
    required this.title,
    required this.listController,
    required this.activeIds,
    required this.onBlock,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final labels = {
      for (final package in ref.watch(packagesProvider))
        package.packageName: package.label,
    };
    final l10n = context.appLocalizations;
    return AdaptiveSheetScaffold(
      title: title,
      body: ListenableBuilder(
        listenable: Listenable.merge([listController, activeIds]),
        builder: (context, _) {
          final state = listController.value;
          final groups = ConnectionAppGroup.fromState(
            state,
            labels,
            unknownLabel: l10n.unknown,
          );
          final connections = groups
              .where((group) => group.key == appKey)
              .expand((group) => group.connections)
              .toList();
          return NullStatusSwitcher(
            isEmpty: connections.isEmpty,
            nullStatus: NullStatus(
              label: l10n.nullTip(l10n.connections),
              illustration: NullStatusIllustration.connections,
            ),
            child: TrackerInfoAnimatedList(
              padding: EdgeInsets.only(top: context.sheetTopPadding),
              trackerInfos: connections,
              keyOf: ConnectionHistory.keyOf,
              onClickKeyword: onClickKeyword,
              detailTitle: l10n.details(l10n.connection),
              trailingBuilder: (connection) => IconButton(
                tooltip: l10n.blockConnection,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.block, size: 20),
                onPressed: activeIds.value.contains(connection.id)
                    ? () => onBlock(connection.id)
                    : null,
              ),
            ),
          );
        },
      ),
    );
  }
}
