# graph_provider の使い方

```dart
import 'package:graph_provider/graph_provider.dart';

// 幅は置く側が決める(高さは幅の 1/3)。表題は上部の中央。
SizedBox(
  width: 600,
  child: BarLineGraph(
    title: '売上(円)',
    data: BarLineData(
      categories: ['1', '2', '3'],
      // 折れ線: その区切りの値(累計ではない)。棒と同じ単位なら sharedAxis: true
      line: GraphSeries(label: '件数', values: [3, 5, 4]),
      stacks: [
        GraphSeries(label: '国内', values: [10, 20, 15]),
        GraphSeries(label: '海外', values: [5, 5, 10]),
      ],
    ),
  ),
)
```

| 部品 | データ | 補足 |
|---|---|---|
| `RadarGraph(title, panels: List<RadarData>, columns, legendPosition)` | 軸(3 つ以上)× 系列。データごとに 1 つのレーダー(`RadarData.subtitle` がサブタイトル)。`columns` は幅 1/2 で 2(`columnsForHalf`)・1/1 で 4(`columnsForFull`)。多いときは先頭から `columns` 個。凡例は左・右・上(`GraphLegendPosition`) | 担当者の力量など |
| `BarLineGraph(title, data: BarLineData, valueFormat?)` | 分類 × 区分(積み上げ)+ 折れ線(その区切りの値) | 折れ線は既定で右に別の軸。棒と同じ単位なら `sharedAxis: true` |
| `BoxLineGraph(title, data: BoxLineData, valueFormat?, boxLabel?)` | 分類ごとの `BoxStat` + 折れ線 | `BoxStat.fromValues(値の並び)` で四分位を作る |

## 範囲
`GraphPeriod(GraphRangeUnit.month, 基準の日時)`(標準 `GraphPeriod.defaultPeriod(now)`)。`bucketCount`・`bucketLabels`・`bucketStart(i)`・`from`・`to` で、範囲に合わせたデータを作る(時 = 5 分ごと 12、日 = 1 時間ごと 24、月 = 1 日ごと、年 = 1 か月ごと 12)。

## 見た目の差し替え(テーマ)
`GraphTheme` を `ThemeData.extensions` に入れる。入れなければ `ColorScheme` から作る。`theme_lib` のテーマは自動で入る。

```dart
ThemeData(extensions: [
  GraphTheme.fromScheme(scheme, textTheme).copyWith(barWidth: 20, lineWidth: 3),
])
```

太さ(`barWidth`・`lineWidth`・`pointRadius`・`whiskerWidth`・`boxBorderWidth`・`gridWidth`)、系列の色(`palette`)、レーダー(`radarFillOpacity`・`radarBorderWidth`・`ringCount`)、文字(`titleStyle`・`labelStyle`)。区分は色だけで伝えず、凡例(自動)・吹き出しの値を併記する。

## 文字(ローカライズ)・マーク・棒の角
- ライブラリは文言を持たない。表題・凡例(系列名)・軸の名前(`valueAxisName`・`lineAxisName`・`categoryAxisName`。`GraphFrame` の `leftAxisName` など)・サブタイトルは、呼び出し側が、使用言語に合わせた文字にして**生成の前に**渡す(カスタマイズ Widget は、他のカスタマイズ Widget と同じ仕組みで文字列を作って渡す)。
- 折れ線のマークの大きさは、標準が `GraphTheme.pointRadius`(2)。`BarLineGraph`・`BoxLineGraph` の `markRadius` で変えられる(区切りが多く幅が狭いときは、重ならないように小さくなる)。
- 棒・箱の角は標準でシャープ(`GraphTheme.barRadius` = 0)。丸めたいときはテーマで値を入れる。
