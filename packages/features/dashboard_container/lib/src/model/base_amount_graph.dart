import 'package:graph_provider/graph_provider.dart';

import 'graph_source.dart';
import 'row_graph_source.dart';

/// 基準通貨に換算した金額の 1 行(出荷実績・受入実績など)。換算は DB のビューが済ませている。
class BaseAmountGraphRow {
  const BaseAmountGraphRow({
    required this.date,
    required this.amountBase,
    required this.provisional,
  });

  /// 日付(出荷日・受入日)。
  final DateTime? date;

  /// 基準通貨の金額。換算のレートが無いときは null。
  final double? amountBase;

  /// 仮のレート(その月のレートが無く、前の月以前で代用している)。
  final bool provisional;
}

/// 基準通貨の金額の時系列(バー+ライン)。棒は区切りごとの金額を「確定のレート」と「仮のレート」に積み、
/// 折れ線はレートが無く換算できない件数(右の軸。金額には含めない)。
/// Dart では換算しない(DB のビューの `amount_base` の合計だけ)。
GraphContent baseAmountContent(
  GraphPeriod period,
  List<BaseAmountGraphRow> rows,
  GraphLocale locale, {
  required String confirmedLabel,
}) {
  DateTime? dateOf(BaseAmountGraphRow r) => r.date;
  List<double> amount(bool provisional) => sumByBucket(
    period,
    rows,
    dateOf,
    (r) => r.amountBase != null && r.provisional == provisional
        ? r.amountBase!
        : 0,
  );
  return BarLineContent(
    data: BarLineData(
      categories: period.bucketLabels,
      stacks: [
        GraphSeries(label: confirmedLabel, values: amount(false)),
        GraphSeries(
          label: locale.pick(ja: '仮のレートで換算', en: 'Provisional rate'),
          values: amount(true),
        ),
      ],
      line: GraphSeries(
        label: locale.pick(ja: '換算できない件数', en: 'Not convertible'),
        values: sumByBucket(
          period,
          rows,
          dateOf,
          (r) => r.amountBase == null ? 1 : 0,
        ),
      ),
    ),
    valueAxisName: locale.pick(ja: '金額(基準通貨)', en: 'Amount (base currency)'),
    lineAxisName: locale.pick(ja: '換算できない件数', en: 'Not convertible'),
  );
}
