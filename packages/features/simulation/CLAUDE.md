# CLAUDE.md

生産シミュレーション(納期の調整・MRP の事前検証)。ルートの `CLAUDE.md` の規則を適用する。計算は `packages/foundation/factory_sim`(決定的。方針は `issue/202612.md#20261218_0002`)、画面は MVVM(`screen_mvvm`)。メニューは「生産」、パスは `/simulation`。

## 構成
| 場所 | 内容 |
|---|---|
| `lib/simulation_api.dart` | 契約(遷移先 `simulationDestination`・パス) |
| `lib/simulation.dart` | 実装の入口(アプリだけが読み込む) |
| `lib/src/simulation_gateway.dart` | `ISimulationGateway`(条件の取得 `snapshot`・MRP の事前検証 `mrpPreview`・結果の保存 `saveRun`・一覧 `listRuns`・見積の登録 `registerQuotation`・一覧 `listQuotations`・受注への変換 `quotationToOrder`・顧客の一覧 `listCustomers`・設定の読み書き `loadSettings`・`saveSettings`)。`GraphqlSimulationGateway`(`simulation_model`)・`SampleSimulationGateway`(メモリの見本。`demoSimulationSnapshot`)・差し込み口 `simulationGatewayProvider` |
| `lib/src/simulation_view_model.dart` | 状態・操作(条件の読み込み・候補・設定の上書き・再計算・MRP の事前検証) |
| `lib/src/simulation_view.dart` | 画面(タブ: 納期の調整・MRP の事前検証・履歴・見積・設定) |
| `lib/src/simulation_labels.dart` | 固定ラベル(日本語・英語) |

## 仕様
1.  条件は DB から 1 回だけ読み(`simulation_snapshot`)、候補・設定を変えての再計算は、読み込んだ条件の上で行う(通信しない。同じ入力は同じ結果)。条件を新しくするのは「条件を読み込む」。
1.  納期の調整: 候補の注文(品目・数量・希望納期・特急)を入れて計算すると、候補の完了日と、**既存の受注の余裕日数の変化**(候補なしの結果との差)が出る。特急の候補は先頭に入り、既存の受注が遅れるかどうかが分かる。
1.  設備の負荷は `graph_provider` の `BarLineGraph`(棒 = 稼働時間、折れ線 = 能力の時間。軸を共有)で、時・日・週・月・年と設備を切り替えて出す。帯(P10〜P90)は無い(乱数を使わない)。
1.  「モデルの前提」を結果と一緒に常に出す。入力が足りない条件(移動時間・段取り替えなど)は「要入力」の印で示し、既定の値で計算したことを伝える。
1.  MRP の事前検証(`sim_mrp_preview`): 候補を仮の受注にして MRP を実行し、提案・ペギング・負荷の件数を出す。運用のデータは巻き戻る。顧客・希望納期が要る。**待ち時間が長い**(全受注の MRP は 100 件で約 5 秒)ため、GraphQL クライアントの待ち時間の上限(標準 20 秒)に注意する。
1.  履歴: 「結果を保存」で `sim_save`(追記のみ。条件・結果・要約を DB に残す。試行回数は 1)を呼び、履歴のタブに `sim_run` の一覧(新しい順 50 件)を出す。書き換え・削除は無い。GraphQL 版の保存・一覧は、サーバーのデータを変えるため通信テストを書いていない(ローカルでの確認が要る)。
1.  見積: 「見積」のタブで、納期調整の候補(顧客・品目・数量・希望納期・特急・単価)から `quotation_register` で見積を登録する。明細の回答納期は、シミュレーションの完了日(先に「計算する」)。顧客は 1 社だけ(混在は止める)。「提出する」を付けると提出済みで登録する(承認パターンがあれば承認が始まる)。一覧の「受注にする」は `quotation_to_order`(1 見積 = 1 受注・複数明細。承認が済んでいない・すでに受注・失注・単価の無い明細は DB が止める)。登録・変換はサーバーのデータを変えるため、GraphQL 版の通信テストは書いていない(ローカルでの確認が要る)。
1.  設定: 「設定」のタブで、`info_app.settings` の `simulation` の節(移動時間・段取り替え・残業・作業者・修理時間・仕入先の遅れ・不良率・実績の補正・故障・将来の受注とその型)を編集する。読み書きは設定の全体の JSON で、`simulation` の節だけを差し替える(他の節・この画面が知らないキーはそのまま残す)。書き換えは管理者だけ(`simulationCanManageProvider`。DB もトリガーで止める。一般ユーザーは閲覧のみ)。計算では、「納期の調整」のタブの入力が DB の設定より優先される。保存すると、条件を読み直して計算し直す。
1.  顧客の表示: 顧客の選択・見積の一覧には、顧客の「コード 名称」を出す(`SimulationCustomerPage`。言語コードの名称。名称が読めないときは受注の顧客の ID の先頭で代える)。
1.  状態・区分をコード値で判定しない。入力の不備は例外の種類(`SimulationInputError`。設定の不正な値は `badSettings`)で持ち、画面が固定ラベル(`sim.error.<名前>`)にする。

1.  見積の明細・失注・改訂: 一覧の「明細」で品目・数量・単価・特急・希望納期・回答納期を開閉する。「失注にする」は `lost` の印を付ける(戻せる。受注済みは DB の CHECK が止める。更新は `QuotationLostPageEdit`)。「改訂」は見積の明細を候補に読み込み、計算し直して「見積を登録」を押すと、改訂元(`parent_trans_quotation_id`)つきの新しい見積になる(元の見積は書き換えない)。ローカルの PostGraphile で、明細の取得・失注の切り替え・改訂元つきの登録を確認した。

## 未実施
DB の `info_access_path` への `/simulation` の登録(管理者以外がメニューで開くのに要る)。

使い方は `doc/contents/usage.md`、記録は `doc/log`。
