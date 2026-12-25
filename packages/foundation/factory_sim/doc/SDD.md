# factory_sim ソフトウェア設計記述(SDD)

> このファイルは `tools/doc_gen`(`dart run tools/doc_gen/bin/doc_gen.dart`)が、ソース・pubspec・CLAUDE.md・テストから生成した。手で足す内容は、末尾の「補足(手書き)」の枠の中に書く(再生成しても残る)。

## 1. 概要

factory_sim: 工場の生産シミュレーター(決定的。入力は simulation_snapshot の JSON だけ。画面を持たない純 Dart)。

- 層: foundation(画面を持たない汎用部品)
- 要求は `doc/SRS.md`(同じフォルダ)に書く。システム全体の設計は、ルートの `doc/SDD.md`。

## 2. 構成

| 項目 | 内容 |
|---|---|
| 場所 | `packages/foundation/factory_sim` |
| Dart ファイル(生成物を除く) | 4 |
| `lib/src` の分け方 | (分けていない、または `lib/src` が無い) |
| 多言語(slang) | なし |
| example(単体で画面を確認するアプリ) | なし |
| 使い方・画面イメージ(`doc/contents`) | 1 件 |

## 3. 公開面と主要な型

### 3.1 手書きの公開面

| 名前 | 種類 | 責務 | 定義 |
|---|---|---|---|
| `SupplierDelayMode` | 列挙型 | 仕入先の遅れの見込み方。 | `lib/src/sim_settings.dart` |
| `FutureOrderTemplate` | クラス | 将来の受注の 1 件ぶんの型(週ごとの到着の件数に応じて、確定値の受注として足す)。 | `lib/src/sim_settings.dart` |
| `SimulationSettings` | クラス | シミュレーションの設定(`info_app.settings` の `simulation`)。 | `lib/src/sim_settings.dart` |
| `Granularity` | 列挙型 | 時系列の粒度。 | `lib/src/sim_result.dart` |
| `PathStep` | クラス | 完了までの道筋の 1 区間(最も遅くなる原因の連なり)。 | `lib/src/sim_result.dart` |
| `JobResult` | クラス | 受注 1 件(または候補・将来の受注)の結果。 | `lib/src/sim_result.dart` |
| `LoadSegment` | クラス | 設備の稼働の 1 区間(カレンダーの窓の中)。 | `lib/src/sim_result.dart` |
| `LoadBucket` | クラス | 設備の負荷の 1 区切り。 | `lib/src/sim_result.dart` |
| `Assumption` | クラス | 前提の 1 件(使った値と、入力が足りないかどうか)。 | `lib/src/sim_result.dart` |
| `SimulationResult` | クラス | シミュレーションの結果。同じ入力なら必ず同じ。 | `lib/src/sim_result.dart` |
| `FactorySimulator` | クラス | 決定的な有限能力の前進スケジューリング(Strategy ではなく、1 つの計算方法)。 | `lib/src/factory_simulator.dart` |

## 4. デザインパターン

ソースのコメントに明記したパターンは無い。

## 5. 依存関係

- 依存先(ワークスペース内): なし
- 利用元: `simulation`(パッケージ)
- 外部パッケージ: なし

## 6. 設計上の決定(`CLAUDE.md` より)

パッケージの `CLAUDE.md` に、個別の決定は書かれていない(ルート・層の `CLAUDE.md` に従う)。

## 7. エラー処理・ログ

- このライブラリは、ログを直接出さない(エラーは例外・結果の型で呼び出し側へ返す)。
- エラーは、文字列ではなく種類(列挙型・例外の型)で持ち、画面が表示するときに文字にする。

## 8. テスト方針

テストファイル: `test/factory_simulator_test.dart`(23)

データの取得元は `IDataRepository`(`data_strategist`)で受け、テストは `data_test_harness`(`dev_dependencies` だけ)の代役を使う。サーバーを使うテストは `serverTest`(接続できなければ中止)で、サーバーのデータは変えない。

## 補足(手書き)

<!-- manual:begin -->
<!-- manual:end -->
