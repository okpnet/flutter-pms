import 'package:flutter/material.dart';
import 'package:theme_lib/theme_lib.dart';

/// 台帳の定型の外枠(Template Method のように、中身の表と見出し行の部品だけを差し込む)。
///
/// 画面の見出し([ScreenScaffold])の下に、内容の幅いっぱい・左右 24・上 8・下 24 の余白で
/// カードを 1 つ置き、カードの中に上から、見出し行(右に検索窓・操作)・件数の文・種別のチップ・
/// 区切り線・操作バー・表・合計の帯を並べる。カードの高さは画面に追随する。カードに見出しは付けない。
/// 台帳・表の中の表・専用の表の画面が、同じ見た目になるように、ここで 1 か所だけ決める。
class LedgerFrame extends StatelessWidget {
  const LedgerFrame({
    super.key,
    required this.body,
    this.searchHint,
    this.onSearchChanged,
    this.searchKey,
    this.actions = const [],
    this.countText,
    this.chips,
    this.actionBar,
    this.footer,
    this.extraHeight = 0,
    this.height,
    this.padding = const EdgeInsets.fromLTRB(24, 8, 24, 24),
  });

  /// 検索窓の幅。
  static const double searchWidth = 320;

  /// 表(カードの残りの高さいっぱいに広げる)。
  final Widget body;

  /// 検索窓のヒント。null のとき検索窓を出さない。
  final String? searchHint;
  final ValueChanged<String>? onSearchChanged;
  final Key? searchKey;

  /// 見出し行の右に、検索窓のあとに並べる操作(プレビュー・印刷・編集・新規など)。
  final List<Widget> actions;

  /// 件数の文(「全 N 件のうち N 件を表示。」など)。
  final String? countText;

  /// 種別のチップ(表の直上の細い帯)。
  final Widget? chips;

  /// 区切り線の下・表の上の操作バー(選んだ行への操作)。
  final Widget? actionBar;

  /// 表の下の帯(合計など)。
  final Widget? footer;

  /// 高さが決まらないときだけ、行数に合わせる高さに足す分(合計の帯など)。
  final double extraHeight;

  /// カードの高さの指定。null のときは画面に追随する。縦にスクロールする画面の中に置くとき(画面の一部の表)に指定する。
  final double? height;

  /// カードの外側の余白。画面いっぱいに置くときの標準は、左右 24・上 8・下 24。
  final EdgeInsetsGeometry padding;

  /// カードの高さ。画面の高さに追随する(上下にストレッチ)。高さが決まらない(無限)ときだけ、行数に合わせる。
  static double cardHeight(double available, int rows, {double extra = 0}) {
    const head = 150.0; // 見出し・件数・区切り・チップ
    const rowHeight = 44.0;
    if (!available.isFinite) return head + extra + (rows + 1) * rowHeight;
    final max = available - 32; // 上下の余白
    return max < 200 ? 200 : max;
  }

  /// 行数(高さが決まらないときの高さの計算に使う)。
  static const _unknownRows = 5;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasHeader = searchHint != null || actions.isNotEmpty;
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardH =
            height ??
            cardHeight(constraints.maxHeight, _unknownRows, extra: extraHeight);
        return Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            // 内容の幅は、見出しの枠(ScreenScaffold)が決める
            width: constraints.maxWidth,
            child: Padding(
              padding: padding,
              child: SizedBox(
                height: cardH,
                child: Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 見出し・件数・チップが多い(狭い幅で折り返す)ときも、表の高さを残す(上は半分まで。超えたらスクロール)
                      ConstrainedBox(
                        constraints: BoxConstraints(maxHeight: cardH / 2),
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  20,
                                  16,
                                  20,
                                  4,
                                ),
                                // 操作が多く 1 行に収まらないときは、折り返す(はみ出さない)
                                child: Wrap(
                                  alignment: WrapAlignment.end,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  runSpacing: 8,
                                  children: [
                                    // 画面の見出しと重ねないため、カードには見出しを付けない(検索・操作を右に寄せる余白だけ)
                                    const SizedBox.shrink(
                                      key: ValueKey('listHeader'),
                                    ),
                                    if (searchHint != null) ...[
                                      SizedBox(
                                        width: searchWidth,
                                        child: TextField(
                                          key:
                                              searchKey ??
                                              const ValueKey('listSearch'),
                                          decoration: InputDecoration(
                                            prefixIcon: const Icon(
                                              Icons.search,
                                            ),
                                            hintText: searchHint,
                                            isDense: true,
                                          ),
                                          onChanged: onSearchChanged,
                                        ).toSearch(context),
                                      ),
                                      if (actions.isNotEmpty)
                                        const SizedBox(width: 12),
                                    ],
                                    for (
                                      var i = 0;
                                      i < actions.length;
                                      i++
                                    ) ...[
                                      if (i > 0) const SizedBox(width: 8),
                                      actions[i],
                                    ],
                                  ],
                                ),
                              ),
                              if (countText != null)
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    20,
                                    0,
                                    20,
                                    12,
                                  ),
                                  child: Text(
                                    countText!,
                                    key: const ValueKey('listCount'),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                )
                              else if (hasHeader)
                                const SizedBox(height: 12),
                              ?chips,
                            ],
                          ),
                        ),
                      ),
                      const Divider(height: 1),
                      ?actionBar,
                      Expanded(child: body),
                      ?footer,
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
