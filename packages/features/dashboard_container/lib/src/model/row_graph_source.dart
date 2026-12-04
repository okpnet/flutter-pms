import 'package:graph_provider/graph_provider.dart'
    show BoxLineData, BoxStat, GraphPeriod, GraphSeries;

import 'graph_source.dart';

/// グラフの文字の言語(元が表題・凡例・軸の名前を、使用言語の文字で作るときに使う)。
/// アプリが、使用言語(`feature_shared` の `localeProvider`)から作って、元に渡す。
class GraphLocale {
  const GraphLocale(this.languageCode);

  /// 日本語。
  static const ja = GraphLocale('ja');

  final String languageCode;

  /// 使用言語の文字を選ぶ。日本語以外は [en]。
  String pick({required String ja, required String en}) =>
      languageCode.toLowerCase().startsWith('ja') ? ja : en;
}

/// 取得した 1 ページ分の行と、条件に合う全件数。生成モデルの型を機能の外へ出さないための型。
class GraphRowPage<R> {
  const GraphRowPage({required this.rows, required this.totalCount});

  final List<R> rows;
  final int totalCount;
}

/// 範囲で絞って 1 ページ読む関数。[filter] は PostGraphile の `filter`(列 → 演算子)。
typedef GraphRowFetch<R> =
    Future<GraphRowPage<R>> Function({
      required int first,
      required int offset,
      required Map<String, dynamic> filter,
    });

/// 範囲([GraphPeriod.from] 以上 [GraphPeriod.to] 未満)で、列 [field] を絞る `filter`。
/// 日付の列は [dateOnly] を true(`yyyy-MM-dd`)、日時の列は false(UTC の ISO 8601)。
Map<String, dynamic> graphRangeFilter(
  String field,
  GraphPeriod period, {
  bool dateOnly = false,
}) {
  String text(DateTime t) => dateOnly
      ? '${t.year.toString().padLeft(4, '0')}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}'
      : t.toUtc().toIso8601String();
  return {
    field: {
      'greaterThanOrEqualTo': text(period.from),
      'lessThan': text(period.to),
    },
  };
}

/// 日付・日時の文字を読む(読めない・無いときは null)。日時の文字は端末の時刻にする。
DateTime? parseGraphDate(String? text) {
  final t = DateTime.tryParse(text ?? '');
  return t == null ? null : (t.isUtc ? t.toLocal() : t);
}

/// 数値(DB の BigFloat は文字列で届く)を読む。読めない・無いときは 0。
double graphNum(String? text) => double.tryParse(text ?? '') ?? 0;

/// 日付の列で範囲に絞って行を読み、グラフの中身を作る標準の元(Template Method)。
///
/// 機能は、行の型・読む関数([fetch])・行からグラフの中身を作る関数([build])を渡す。
/// 全ページを [pageSize] ずつ、条件に合う全件数まで読む([maxPages] が安全の上限)。
class RowGraphSource<R> implements IGraphSource {
  RowGraphSource({
    required this.key,
    required this.label,
    required this.kind,
    required this.dateField,
    required this.fetch,
    required this.build,
    this.dateOnly = false,
    this.pageSize = 500,
    this.maxPages = 40,
  });

  @override
  final String key;

  @override
  final String label;

  @override
  final GraphKind kind;

  /// 範囲で絞る列(PostGraphile の列名。例 `deliveryDate`)。
  final String dateField;

  /// 日付の列か(true)、日時の列か(false)。
  final bool dateOnly;

  final GraphRowFetch<R> fetch;

  /// 範囲と行から、グラフの中身を作る(純粋な関数。区切りへの振り分けは [GraphPeriod.bucketIndexOf])。
  final GraphContent Function(GraphPeriod period, List<R> rows) build;

  final int pageSize;
  final int maxPages;

  @override
  Future<GraphContent> load(GraphPeriod period) async {
    final filter = graphRangeFilter(dateField, period, dateOnly: dateOnly);
    final rows = <R>[];
    for (var page = 0; page < maxPages; page++) {
      final result = await fetch(
        first: pageSize,
        offset: rows.length,
        filter: filter,
      );
      rows.addAll(result.rows);
      if (result.rows.isEmpty || rows.length >= result.totalCount) break;
    }
    return build(period, rows);
  }
}

/// 行を、日付で横軸の区切りに振り分けて、値を合計する(長さは [GraphPeriod.bucketCount])。範囲の外・日付の無い行は数えない。
List<double> sumByBucket<R>(
  GraphPeriod period,
  Iterable<R> rows,
  DateTime? Function(R) dateOf,
  double Function(R) valueOf,
) {
  final sums = List<double>.filled(period.bucketCount, 0);
  for (final r in rows) {
    final date = dateOf(r);
    final i = date == null ? null : period.bucketIndexOf(date);
    if (i != null) sums[i] += valueOf(r);
  }
  return sums;
}

/// 行を、日付で横軸の区切りに振り分けて、区切りごとの値の並びにする(箱ひげなど、分布を作るため)。
/// [valueOf] が null の行は数えない。
List<List<double>> groupByBucket<R>(
  GraphPeriod period,
  Iterable<R> rows,
  DateTime? Function(R) dateOf,
  double? Function(R) valueOf,
) {
  final groups = List.generate(period.bucketCount, (_) => <double>[]);
  for (final r in rows) {
    final date = dateOf(r);
    final i = date == null ? null : period.bucketIndexOf(date);
    final v = i == null ? null : valueOf(r);
    if (i != null && v != null) groups[i].add(v);
  }
  return groups;
}

/// 割合(率。%)の箱ひげ+ラインを作る。行ごとの割合(分子 ÷ 分母 × 100。分母が 0 の行は除く)の分布を箱ひげに、
/// 区切りごとの全体の割合(分子の合計 ÷ 分母の合計 × 100)を折れ線にする。
///
/// 行が無い区切りは、範囲全体の割合で補う(グラフの部品は、空の区切りを持てないため)。行がまったく無いときは 0。
BoxLineContent ratioBoxLine<R>({
  required GraphPeriod period,
  required Iterable<R> rows,
  required DateTime? Function(R) dateOf,
  required double Function(R) numeratorOf,
  required double Function(R) denominatorOf,
  required String lineLabel,
  String boxLabel = '',
  String? valueAxisName,
  String? categoryAxisName,
}) {
  final list = rows.toList();
  final perRow = groupByBucket<R>(
    period,
    list,
    dateOf,
    (r) =>
        denominatorOf(r) > 0 ? numeratorOf(r) / denominatorOf(r) * 100 : null,
  );
  final num = sumByBucket<R>(period, list, dateOf, numeratorOf);
  final den = sumByBucket<R>(period, list, dateOf, denominatorOf);
  final totalDen = den.fold<double>(0, (a, b) => a + b);
  final overall = totalDen > 0
      ? num.fold<double>(0, (a, b) => a + b) / totalDen * 100
      : 0.0;
  return BoxLineContent(
    data: BoxLineData(
      categories: period.bucketLabels,
      boxes: [
        for (final values in perRow)
          values.isEmpty
              ? BoxStat(
                  min: overall,
                  q1: overall,
                  median: overall,
                  q3: overall,
                  max: overall,
                )
              : BoxStat.fromValues(values),
      ],
      line: GraphSeries(
        label: lineLabel,
        values: [
          for (var i = 0; i < period.bucketCount; i++)
            den[i] > 0 ? num[i] / den[i] * 100 : overall,
        ],
      ),
    ),
    valueFormat: (v) => '${v.toStringAsFixed(0)}%',
    boxLabel: boxLabel,
    valueAxisName: valueAxisName,
    categoryAxisName: categoryAxisName,
  );
}
