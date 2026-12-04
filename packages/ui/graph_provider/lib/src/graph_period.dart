import 'package:flutter/foundation.dart';

/// グラフの範囲の単位。範囲の長さと、横軸の区切り(分類)は単位で決まる。
enum GraphRangeUnit {
  /// 1 時間(5 分ごと 12 区切り)。
  hour,

  /// 1 日(1 時間ごと 24 区切り)。
  day,

  /// 1 か月(1 日ごと。月の日数)。
  month,

  /// 1 年(1 か月ごと 12 区切り)。
  year,
}

/// グラフの範囲(時・日・月・年)。[end] を含む直前の 1 単位。標準は 1 か月([GraphPeriod.defaultPeriod])。
///
/// 範囲の「設定」(どの単位を選んでいるか)は、このライブラリを使う側(ダッシュボードのカスタマイズ)が保存する。
/// ここは範囲から横軸の区切り・時間の幅を決めるだけ。
@immutable
class GraphPeriod {
  const GraphPeriod(this.unit, this.end);

  /// 標準: 1 か月。[end] の月。
  factory GraphPeriod.defaultPeriod(DateTime end) =>
      GraphPeriod(GraphRangeUnit.month, end);

  final GraphRangeUnit unit;

  /// 範囲の基準の日時(この日時を含む単位)。
  final DateTime end;

  /// 範囲の始まり(含む)。
  DateTime get from => switch (unit) {
    GraphRangeUnit.hour => DateTime(end.year, end.month, end.day, end.hour),
    GraphRangeUnit.day => DateTime(end.year, end.month, end.day),
    GraphRangeUnit.month => DateTime(end.year, end.month),
    GraphRangeUnit.year => DateTime(end.year),
  };

  /// 範囲の終わり(含まない)。
  DateTime get to => switch (unit) {
    GraphRangeUnit.hour => from.add(const Duration(hours: 1)),
    GraphRangeUnit.day => DateTime(from.year, from.month, from.day + 1),
    GraphRangeUnit.month => DateTime(from.year, from.month + 1),
    GraphRangeUnit.year => DateTime(from.year + 1),
  };

  /// 横軸の区切りの数。
  int get bucketCount => switch (unit) {
    GraphRangeUnit.hour => 12,
    GraphRangeUnit.day => 24,
    GraphRangeUnit.month => DateTime(from.year, from.month + 1, 0).day,
    GraphRangeUnit.year => 12,
  };

  /// [index] 番目の区切りの始まり。
  DateTime bucketStart(int index) => switch (unit) {
    GraphRangeUnit.hour => from.add(Duration(minutes: 5 * index)),
    GraphRangeUnit.day => from.add(Duration(hours: index)),
    GraphRangeUnit.month => DateTime(from.year, from.month, 1 + index),
    GraphRangeUnit.year => DateTime(from.year, 1 + index),
  };

  /// [time] が入る区切りの番号(0 から)。範囲([from] 以上 [to] 未満)の外は null。
  /// データの時間(日付・日時)を、横軸の区切りに振り分けるのに使う。
  int? bucketIndexOf(DateTime time) {
    if (time.isBefore(from) || !time.isBefore(to)) return null;
    return switch (unit) {
      GraphRangeUnit.hour => time.minute ~/ 5,
      GraphRangeUnit.day => time.hour,
      GraphRangeUnit.month => time.day - 1,
      GraphRangeUnit.year => time.month - 1,
    };
  }

  /// 横軸の短い名前(数字だけ。単位の文字は呼び出し側が多言語にして付ける)。
  List<String> get bucketLabels => [
    for (var i = 0; i < bucketCount; i++)
      switch (unit) {
        GraphRangeUnit.hour => '${bucketStart(i).minute}',
        GraphRangeUnit.day => '${bucketStart(i).hour}',
        GraphRangeUnit.month => '${bucketStart(i).day}',
        GraphRangeUnit.year => '${bucketStart(i).month}',
      },
  ];

  Map<String, Object?> toJson() => {
    'unit': unit.name,
    'end': end.toIso8601String(),
  };
}
