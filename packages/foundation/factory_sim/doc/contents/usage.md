# 使い方

```dart
final snapshot = jsonDecode(snapshotJson) as Map<String, Object?>; // simulation_snapshot の戻り
final result = FactorySimulator(snapshot).run();
// 設定を上書きするとき: FactorySimulator(snapshot, settings: SimulationSettings(transferHours: 1));

for (final j in result.jobs) { j.completionAt; j.slackDays; j.isLate; j.criticalPath; }
result.candidates;                      // 候補の注文(特急は express = true)
result.loadSeries(Granularity.week);    // 設備の負荷(equipmentId で絞る)
result.assumptions;                     // モデルの前提(missingInput = 入力が足りない)
```

## 設定(`simulation`)
| キー | 内容 | 既定 |
|---|---|---|
| `transferHours` | 工程間・出荷までの移動時間(全体で 1 つ) | 未入力(0) |
| `workers` | 同時に動ける作業者の上限(null = 制限なし) | 制限なし |
| `setupHours` | 1 回の作業の段取り替え | 未入力(0) |
| `equipmentFailure` + `repairHours` | 故障を稼働の減りとして見込む(期待値) | 見込まない |
| `supplierDelay` | `none` / `expected` / `mean` | none |
| `useDefectRate` | 不良率で作業時間を 1 ÷ (1 − 不良率) 倍 | false |
| `useCalibration` | 標準時間 × 実績の比 | true |
| `useFutureOrders` + `futureOrderTemplate` | 週ごとの到着の平均 × 型(`item_id`・`quantity`・`due_offset_days`) | false |
| `overtimeHoursPerDay` | 稼働日ごとの追加時間 | 0 |

候補の注文: `item_id`・`quantity`・`express`(特急は先頭に入る)・`desired_due`。
