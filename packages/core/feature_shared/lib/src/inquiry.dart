import 'package:baton_lib/baton_lib.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'feature_module.dart';

/// 閲覧のみの台帳(照会)を、メニューのグループごとにタブで 1 画面にまとめた画面へ。
///
/// [tabs] は、タブにする実体のキー(並び順どおり)。[tab] は、はじめに開くタブ(省略時は先頭)。
/// [title] は画面の見出し(メニューの項目名)。
final class InquiryDestination extends PageDestination<void> {
  const InquiryDestination(this.group, {required this.tabs, this.tab, this.title = ''});

  final String group;
  final List<String> tabs;
  final String? tab;
  final String title;

  @override
  Map<String, Object?> toJson() => {...super.toJson(), 'group': group, 'tabs': tabs, 'tab': tab, 'title': title};
}

/// 照会のタブの中身の元。機能が、台帳の画面の作り方と表示名を登録する(機能同士はコンパイル時に依存しない)。
class InquiryTabSource {
  const InquiryTabSource({required this.build, required this.label});

  /// 台帳の画面(閲覧のみ)。
  final Widget Function() build;

  /// タブの名前(言語ごと)。
  final String Function(WidgetRef ref) label;
}

/// 実体のキー → 照会のタブの中身の元。[EntityFeatureModule] が、登録時に全実体を書き込む。
final inquiryTabSourcesProvider = Provider<Map<String, InquiryTabSource>>((ref) => {});

/// 照会のパス: `/inquiry/<グループ>?tabs=a,b,c&tab=a&title=…`。
abstract final class InquiryPaths {
  static const root = '/inquiry';

  static String of(InquiryDestination d) => Uri(
    path: '$root/${d.group}',
    queryParameters: {
      'tabs': d.tabs.join(','),
      'tab': ?d.tab,
      if (d.title.isNotEmpty) 'title': d.title,
    },
  ).toString();

  /// パスのタブの実体のキー(照会のパスでなければ null)。
  static List<String>? tabsOf(String path) {
    final uri = Uri.parse(path);
    if (uri.pathSegments.isEmpty || uri.pathSegments.first != 'inquiry') return null;
    final raw = uri.queryParameters['tabs'] ?? '';
    return [for (final k in raw.split(',')) if (k.isNotEmpty) k];
  }
}

/// 照会の画面をアプリへ組み込む口。ルートと遷移先だけを持つ。
class InquiryFeatureModule implements FeatureModule {
  const InquiryFeatureModule();

  @override
  List<RouteBase> get routes => [
    GoRoute(
      path: '${InquiryPaths.root}/:group',
      builder: (context, state) {
        final q = state.uri.queryParameters;
        return InquiryTabsPage(
          // グループが変わったら別の状態にする(タブの数が違う画面へ、同じ状態のまま移ると TabController と合わなくなる)
          key: ValueKey('inquiry:${state.uri.path}'),
          tabs: InquiryPaths.tabsOf(state.uri.toString()) ?? const [],
          initial: q['tab'],
          title: q['title'] ?? '',
        );
      },
    ),
  ];

  @override
  String? locationOf(PageDestination<Object?> destination) =>
      destination is InquiryDestination ? InquiryPaths.of(destination) : null;

  @override
  void registerHandlers(CommandHandlerRegistry registry, Ref ref) {}
}

/// 照会のタブの画面。タブは、開いたときに作り、切り替えても状態(検索・並べ替え)を保つ。
class InquiryTabsPage extends ConsumerStatefulWidget {
  const InquiryTabsPage({super.key, required this.tabs, this.initial, this.title = ''});

  final List<String> tabs;
  final String? initial;
  final String title;

  @override
  ConsumerState<InquiryTabsPage> createState() => _InquiryTabsPageState();
}

class _InquiryTabsPageState extends ConsumerState<InquiryTabsPage> with SingleTickerProviderStateMixin {
  late final TabController _controller;
  final Set<int> _opened = {};

  /// 作ったタブの中身(開いたときに 1 回だけ作る)。
  final Map<String, Widget> _bodies = {};

  @override
  void initState() {
    super.initState();
    final i = widget.tabs.indexOf(widget.initial ?? '');
    _controller = TabController(length: widget.tabs.length, vsync: this, initialIndex: i < 0 ? 0 : i)
      ..addListener(() => setState(() => _opened.add(_controller.index)));
    _opened.add(_controller.index);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sources = ref.watch(inquiryTabSourcesProvider);
    final tabs = [
      for (final k in widget.tabs)
        if (sources[k] != null) k,
    ];
    if (tabs.length != widget.tabs.length || tabs.isEmpty) {
      return Scaffold(body: Center(child: Text(widget.title)));
    }
    return Scaffold(
      body: Column(
        children: [
          Material(
            color: Theme.of(context).colorScheme.surface,
            child: Align(
              alignment: Alignment.centerLeft,
              child: TabBar(
                key: const ValueKey('inquiryTabs'),
                controller: _controller,
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                tabs: [for (final k in tabs) Tab(key: ValueKey('inquiryTab-$k'), text: sources[k]!.label(ref))],
              ),
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: _controller.index,
              children: [
                for (var i = 0; i < tabs.length; i++)
                  _opened.contains(i)
                      ? _bodies.putIfAbsent(
                          tabs[i],
                          () => KeyedSubtree(key: ValueKey('inquiryBody-${tabs[i]}'), child: sources[tabs[i]]!.build()),
                        )
                      : const SizedBox.shrink(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
