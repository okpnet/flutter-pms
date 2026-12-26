///
/// Generated file. Do not edit.
///
// coverage:ignore-file
// ignore_for_file: type=lint, unused_import
// dart format off

part of 'strings.g.dart';

// Path: <root>
typedef BarcodeEntryStringsJa = BarcodeEntryStrings; // ignore: unused_element
class BarcodeEntryStrings with BaseTranslations<BarcodeEntryLocale, BarcodeEntryStrings> {
	/// You can call this constructor and build your own translation instance of this locale.
	/// Constructing via the enum [BarcodeEntryLocale.build] is preferred.
	BarcodeEntryStrings({Map<String, Node>? overrides, PluralResolver? cardinalResolver, PluralResolver? ordinalResolver, TranslationMetadata<BarcodeEntryLocale, BarcodeEntryStrings>? meta})
		: assert(overrides == null, 'Set "translation_overrides: true" in order to enable this feature.'),
		  _meta = meta ?? TranslationMetadata(
		    locale: BarcodeEntryLocale.ja,
		    overrides: overrides ?? {},
		    cardinalResolver: cardinalResolver,
		    ordinalResolver: ordinalResolver,
		  ) {
		_meta.setFlatMapFunction(_flatMapFunction);
	}

	/// Metadata for the translations of <ja>.
	final TranslationMetadata<BarcodeEntryLocale, BarcodeEntryStrings> _meta;
	@override TranslationMetadata<BarcodeEntryLocale, BarcodeEntryStrings> get $meta => _meta;

	/// Access flat map
	dynamic operator[](String key) => _meta.getTranslation(key);

	late final BarcodeEntryStrings _root = this; // ignore: unused_field

	BarcodeEntryStrings $copyWith({TranslationMetadata<BarcodeEntryLocale, BarcodeEntryStrings>? meta}) => BarcodeEntryStrings(meta: meta ?? this.$meta);

	// Translations
	late final BarcodeEntryStrings$menu$ja menu = BarcodeEntryStrings$menu$ja.internal(_root);

	/// ja: 'バーコード'
	String get title => 'バーコード';

	late final BarcodeEntryStrings$steps$ja steps = BarcodeEntryStrings$steps$ja.internal(_root);
	late final BarcodeEntryStrings$kinds$ja kinds = BarcodeEntryStrings$kinds$ja.internal(_root);
	late final BarcodeEntryStrings$modes$ja modes = BarcodeEntryStrings$modes$ja.internal(_root);
	late final BarcodeEntryStrings$input$ja input = BarcodeEntryStrings$input$ja.internal(_root);
	late final BarcodeEntryStrings$returnReasons$ja returnReasons = BarcodeEntryStrings$returnReasons$ja.internal(_root);
	late final BarcodeEntryStrings$ngReasons$ja ngReasons = BarcodeEntryStrings$ngReasons$ja.internal(_root);
	late final BarcodeEntryStrings$notice$ja notice = BarcodeEntryStrings$notice$ja.internal(_root);
	late final BarcodeEntryStrings$log$ja log = BarcodeEntryStrings$log$ja.internal(_root);
	late final BarcodeEntryStrings$queue$ja queue = BarcodeEntryStrings$queue$ja.internal(_root);
	late final BarcodeEntryStrings$staff$ja staff = BarcodeEntryStrings$staff$ja.internal(_root);
	late final BarcodeEntryStrings$recommend$ja recommend = BarcodeEntryStrings$recommend$ja.internal(_root);
	late final BarcodeEntryStrings$contents$ja contents = BarcodeEntryStrings$contents$ja.internal(_root);
	late final BarcodeEntryStrings$idle$ja idle = BarcodeEntryStrings$idle$ja.internal(_root);
	late final BarcodeEntryStrings$request$ja request = BarcodeEntryStrings$request$ja.internal(_root);
}

// Path: menu
class BarcodeEntryStrings$menu$ja {
	BarcodeEntryStrings$menu$ja.internal(this._root);

	final BarcodeEntryStrings _root; // ignore: unused_field

	// Translations

	/// ja: '作業実績'
	String get group => '作業実績';

	/// ja: 'バーコード'
	String get item => 'バーコード';
}

// Path: steps
class BarcodeEntryStrings$steps$ja {
	BarcodeEntryStrings$steps$ja.internal(this._root);

	final BarcodeEntryStrings _root; // ignore: unused_field

	// Translations

	/// ja: 'リーディングトップ'
	String get top => 'リーディングトップ';

	/// ja: '開始の選択'
	String get start => '開始の選択';

	/// ja: '棚出庫処理'
	String get issueShelf => '棚出庫処理';

	/// ja: '開始数量の入力'
	String get issueQty => '開始数量の入力';

	/// ja: '合格数量の入力'
	String get qty => '合格数量の入力';

	/// ja: '不合格の有無'
	String get eval => '不合格の有無';

	/// ja: '不合格数量の入力'
	String get failQty => '不合格数量の入力';

	/// ja: '不合格処理'
	String get ng => '不合格処理';

	/// ja: '差の理由'
	String get returnReason => '差の理由';

	/// ja: '棚移動リーディング(入庫処理)'
	String get putShelf => '棚移動リーディング(入庫処理)';

	/// ja: '製品/購入品リーディング'
	String get stockItem => '製品/購入品リーディング';

	/// ja: '数量入力'
	String get stockQty => '数量入力';

	/// ja: '受入検品(数量入力)'
	String get recvQty => '受入検品(数量入力)';

	/// ja: '受入検品(不合格の有無)'
	String get recvEval => '受入検品(不合格の有無)';

	/// ja: '設備点検'
	String get equipment => '設備点検';

	/// ja: '支給の受け入れ・検品'
	String get supplyChoice => '支給の受け入れ・検品';
}

// Path: kinds
class BarcodeEntryStrings$kinds$ja {
	BarcodeEntryStrings$kinds$ja.internal(this._root);

	final BarcodeEntryStrings _root; // ignore: unused_field

	// Translations

	/// ja: '作業指示'
	String get work => '作業指示';

	/// ja: '棚'
	String get shelf => '棚';

	/// ja: '購入品'
	String get purchase => '購入品';

	/// ja: '製品/購入品'
	String get item => '製品/購入品';

	/// ja: '設備'
	String get equipment => '設備';

	/// ja: '支給'
	String get supply => '支給';

	/// ja: '担当者'
	String get staff => '担当者';
}

// Path: modes
class BarcodeEntryStrings$modes$ja {
	BarcodeEntryStrings$modes$ja.internal(this._root);

	final BarcodeEntryStrings _root; // ignore: unused_field

	// Translations
	late final BarcodeEntryStrings$modes$work$ja work = BarcodeEntryStrings$modes$work$ja.internal(_root);
	late final BarcodeEntryStrings$modes$receive$ja receive = BarcodeEntryStrings$modes$receive$ja.internal(_root);
	late final BarcodeEntryStrings$modes$shelf$ja shelf = BarcodeEntryStrings$modes$shelf$ja.internal(_root);
	late final BarcodeEntryStrings$modes$equipment$ja equipment = BarcodeEntryStrings$modes$equipment$ja.internal(_root);
	late final BarcodeEntryStrings$modes$supply$ja supply = BarcodeEntryStrings$modes$supply$ja.internal(_root);
}

// Path: input
class BarcodeEntryStrings$input$ja {
	BarcodeEntryStrings$input$ja.internal(this._root);

	final BarcodeEntryStrings _root; // ignore: unused_field

	// Translations

	/// ja: 'バーコードの読込'
	String get topTitle => 'バーコードの読込';

	/// ja: 'バーコードリーダーで読み取るか、文字を入力して Enter を押します。種類は自動で判定します(上の種類を選ぶと、その種類だけを受け付けます)。'
	String get topHint => 'バーコードリーダーで読み取るか、文字を入力して Enter を押します。種類は自動で判定します(上の種類を選ぶと、その種類だけを受け付けます)。';

	/// ja: 'バーコード / 入力'
	String get label => 'バーコード / 入力';

	/// ja: '決定'
	String get commit => '決定';

	/// ja: 'カメラで読み取る'
	String get camera => 'カメラで読み取る';

	/// ja: 'カメラを閉じる'
	String get cameraClose => 'カメラを閉じる';

	/// ja: 'カメラを使えません。権限を確認するか、リーダー・手入力を使ってください。'
	String get cameraError => 'カメラを使えません。権限を確認するか、リーダー・手入力を使ってください。';

	/// ja: '取り消し'
	String get cancel => '取り消し';

	/// ja: '数量'
	String get qtyLabel => '数量';

	/// ja: '実績登録の画面を開く'
	String get openRegister => '実績登録の画面を開く';

	/// ja: 'この作業を開始しますか(材料を棚から出庫します)。'
	String get startQuestion => 'この作業を開始しますか(材料を棚から出庫します)。';

	/// ja: 'はい'
	String get answerYes => 'はい';

	/// ja: 'いいえ'
	String get answerNo => 'いいえ';

	/// ja: '不合格なし(登録へ)'
	String get pass => '不合格なし(登録へ)';

	/// ja: '不合格あり'
	String get fail => '不合格あり';

	/// ja: '不合格はありますか。'
	String get evalQuestion => '不合格はありますか。';

	/// ja: '不合格の理由'
	String get ngReason => '不合格の理由';

	/// ja: '不合格として進める'
	String get ngConfirm => '不合格として進める';

	/// ja: '「{item}」の材料を取り出す棚を読み取ると、出庫して作業を開始します。'
	String issueShelfHint({required Object item}) => '「${item}」の材料を取り出す棚を読み取ると、出庫して作業を開始します。';

	/// ja: '{judge}品{qty}{unit}を入れる棚を読み取ると、入庫処理をします。'
	String putShelfHint({required Object judge, required Object qty, required Object unit}) => '${judge}品${qty}${unit}を入れる棚を読み取ると、入庫処理をします。';

	/// ja: '「{shelf}」へ入れる製品/購入品を読み取ります。'
	String stockItemHint({required Object shelf}) => '「${shelf}」へ入れる製品/購入品を読み取ります。';

	/// ja: '残り {remain}{unit}(1以上の整数)'
	String qtyHint({required Object remain, required Object unit}) => '残り ${remain}${unit}(1以上の整数)';

	/// ja: '「{item}」の開始数量を入れてください(棚「{shelf}」から払い出す。最大 {max}{unit})'
	String issueQtyHint({required Object item, required Object shelf, required Object max, required Object unit}) => '「${item}」の開始数量を入れてください(棚「${shelf}」から払い出す。最大 ${max}${unit})';

	/// ja: '合格数量を入れてください(最大 {max}{unit}。全量が不合格のときは 0)'
	String passQtyHint({required Object max, required Object unit}) => '合格数量を入れてください(最大 ${max}${unit}。全量が不合格のときは 0)';

	/// ja: '不合格数量を入れてください(最大 {max}{unit})'
	String failQtyHint({required Object max, required Object unit}) => '不合格数量を入れてください(最大 ${max}${unit})';

	/// ja: '完了が取り出しより {diff}{unit} 少ないです。差は払出元の棚へ戻します。理由を選んでください。'
	String returnQuestion({required Object diff, required Object unit}) => '完了が取り出しより ${diff}${unit} 少ないです。差は払出元の棚へ戻します。理由を選んでください。';

	/// ja: '差の理由'
	String get returnReasonLabel => '差の理由';

	/// ja: 'この理由で登録'
	String get returnConfirm => 'この理由で登録';

	/// ja: '点検結果を記録'
	String get inspectionSave => '点検結果を記録';

	late final BarcodeEntryStrings$input$inspectionResults$ja inspectionResults = BarcodeEntryStrings$input$inspectionResults$ja.internal(_root);

	/// ja: '合格'
	String get judgePass => '合格';

	/// ja: '不合格'
	String get judgeFail => '不合格';

	/// ja: '{item}: 未受入 {remain}{unit}、検品待ち(仮止め) {held}{unit}'
	String supplySummary({required Object item, required Object remain, required Object unit, required Object held}) => '${item}: 未受入 ${remain}${unit}、検品待ち(仮止め) ${held}${unit}';

	/// ja: '操作を選んでください。'
	String get supplyChoiceLabel => '操作を選んでください。';

	/// ja: '受け入れる(仮止めにする)'
	String get supplyReceive => '受け入れる(仮止めにする)';

	/// ja: '検品に合格(仮止めを外す)'
	String get supplyAccept => '検品に合格(仮止めを外す)';

	/// ja: '検品で不合格(異常を登録。仮止めのまま)'
	String get supplyReject => '検品で不合格(異常を登録。仮止めのまま)';

	/// ja: '登録'
	String get supplyRegister => '登録';
}

// Path: returnReasons
class BarcodeEntryStrings$returnReasons$ja {
	BarcodeEntryStrings$returnReasons$ja.internal(this._root);

	final BarcodeEntryStrings _root; // ignore: unused_field

	// Translations

	/// ja: '日またぎ'
	String get overDay => '日またぎ';

	/// ja: '交代の引き継ぎ'
	String get handover => '交代の引き継ぎ';

	/// ja: '段取り替え'
	String get setup => '段取り替え';

	/// ja: 'その他'
	String get other => 'その他';
}

// Path: ngReasons
class BarcodeEntryStrings$ngReasons$ja {
	BarcodeEntryStrings$ngReasons$ja.internal(this._root);

	final BarcodeEntryStrings _root; // ignore: unused_field

	// Translations

	/// ja: '寸法不良'
	String get dimension => '寸法不良';

	/// ja: '外観不良'
	String get appearance => '外観不良';

	/// ja: '材料不良'
	String get material => '材料不良';

	/// ja: '数量不足'
	String get shortage => '数量不足';

	/// ja: 'その他'
	String get other => 'その他';
}

// Path: notice
class BarcodeEntryStrings$notice$ja {
	BarcodeEntryStrings$notice$ja.internal(this._root);

	final BarcodeEntryStrings _root; // ignore: unused_field

	// Translations

	/// ja: 'バーコードを読み取るか、文字を入力してください。'
	String get empty => 'バーコードを読み取るか、文字を入力してください。';

	/// ja: '「{value}」は登録されていないバーコードです。もう一度読み取ってください。'
	String unknown({required Object value}) => '「${value}」は登録されていないバーコードです。もう一度読み取ってください。';

	/// ja: '「{mode}」では{expected}のバーコードを読み取ります。読み取ったのは{actual}です。'
	String wrongKind({required Object mode, required Object expected, required Object actual}) => '「${mode}」では${expected}のバーコードを読み取ります。読み取ったのは${actual}です。';

	/// ja: '製品/購入品は、先に棚のバーコードを読み取ってください(棚移動)。'
	String get needShelfFirst => '製品/購入品は、先に棚のバーコードを読み取ってください(棚移動)。';

	/// ja: '{actual}のバーコードです。棚のバーコードを読み取ってください。'
	String expectShelf({required Object actual}) => '${actual}のバーコードです。棚のバーコードを読み取ってください。';

	/// ja: '{actual}のバーコードです。製品/購入品のバーコードを読み取ってください。'
	String expectItem({required Object actual}) => '${actual}のバーコードです。製品/購入品のバーコードを読み取ってください。';

	/// ja: '数量は1以上の整数で入力してください。'
	String get qtyInvalid => '数量は1以上の整数で入力してください。';

	/// ja: '指示数量の残りは{remain}{unit}です。それ以下の数量を入力してください。'
	String qtyOverWork({required Object remain, required Object unit}) => '指示数量の残りは${remain}${unit}です。それ以下の数量を入力してください。';

	/// ja: '発注数量の残りは{remain}{unit}です。それ以下の数量を入力してください。'
	String qtyOverPurchase({required Object remain, required Object unit}) => '発注数量の残りは${remain}${unit}です。それ以下の数量を入力してください。';

	/// ja: 'この作業指示は、指示数量まで完了しています。次のバーコードを読み取ってください。'
	String get workDone => 'この作業指示は、指示数量まで完了しています。次のバーコードを読み取ってください。';

	/// ja: 'この購入品は、発注数量まで受け入れ済みです。次のバーコードを読み取ってください。'
	String get purchaseDone => 'この購入品は、発注数量まで受け入れ済みです。次のバーコードを読み取ってください。';

	/// ja: 'この工程({task})は、作業指示の変更で無くなりました。作業指示書が変更されています。生産指示(作業指示書)を確認してください。いまの工程: {current}'
	String workReplacedChanged({required Object task, required Object current}) => 'この工程(${task})は、作業指示の変更で無くなりました。作業指示書が変更されています。生産指示(作業指示書)を確認してください。いまの工程: ${current}';

	/// ja: 'この工程({task})の生産は、取り消されました。生産指示(作業指示書)を確認してください。'
	String workReplacedCancelled({required Object task}) => 'この工程(${task})の生産は、取り消されました。生産指示(作業指示書)を確認してください。';

	/// ja: 'スキップしています。前の工程({symbols})に実績がありません。次の工程が前の工程へ処置を依頼してください。'
	String workSkipped({required Object symbols}) => 'スキップしています。前の工程(${symbols})に実績がありません。次の工程が前の工程へ処置を依頼してください。';

	/// ja: 'この作業指示は停止中です。停止を解除してから登録してください。次のバーコードを読み取ってください。'
	String get workStopped => 'この作業指示は停止中です。停止を解除してから登録してください。次のバーコードを読み取ってください。';

	/// ja: 'この作業指示は、打ち切りまたは受注のキャンセルで終了しています。登録できません。次のバーコードを読み取ってください。'
	String get workClosed => 'この作業指示は、打ち切りまたは受注のキャンセルで終了しています。登録できません。次のバーコードを読み取ってください。';

	/// ja: 'この発注明細は停止中です。停止を解除してから登録してください。次のバーコードを読み取ってください。'
	String get purchaseStopped => 'この発注明細は停止中です。停止を解除してから登録してください。次のバーコードを読み取ってください。';

	/// ja: 'この発注明細は全部キャンセル済みです。登録できません。次のバーコードを読み取ってください。'
	String get purchaseClosed => 'この発注明細は全部キャンセル済みです。登録できません。次のバーコードを読み取ってください。';

	/// ja: '取り消しました。最初から読み取ってください。'
	String get canceled => '取り消しました。最初から読み取ってください。';

	/// ja: '開始しませんでした。次のバーコードを読み取ってください。'
	String get notStarted => '開始しませんでした。次のバーコードを読み取ってください。';

	/// ja: '{shelf}から出庫し、作業を開始しました。次のバーコードを読み取ってください。'
	String started({required Object shelf}) => '${shelf}から出庫し、作業を開始しました。次のバーコードを読み取ってください。';

	/// ja: '{shelf}へ入庫しました。次のバーコードを読み取ってください。'
	String stored({required Object shelf}) => '${shelf}へ入庫しました。次のバーコードを読み取ってください。';

	/// ja: '点検結果を記録しました。次のバーコードを読み取ってください。'
	String get inspected => '点検結果を記録しました。次のバーコードを読み取ってください。';

	/// ja: '支給を登録しました。次のバーコードを読み取ってください。'
	String get supplied => '支給を登録しました。次のバーコードを読み取ってください。';

	/// ja: '登録できる数量は{remain}{unit}までです。それ以下の数量を入力してください。'
	String qtyOverSupply({required Object remain, required Object unit}) => '登録できる数量は${remain}${unit}までです。それ以下の数量を入力してください。';

	/// ja: '登録できませんでした。通信の状態を確認して、もう一度お試しください。'
	String get failed => '登録できませんでした。通信の状態を確認して、もう一度お試しください。';

	/// ja: '最初に担当者のバーコードを読み取ってください。処理待ちを消しました。'
	String get needOperator => '最初に担当者のバーコードを読み取ってください。処理待ちを消しました。';

	/// ja: '担当者: {name}。次のバーコードを読み取ってください。'
	String operatorSet({required Object name}) => '担当者: ${name}。次のバーコードを読み取ってください。';

	/// ja: '操作がなかったため、処理待ちと担当者を消して最初に戻りました(登録はしていません)。担当者のバーコードから読み取ってください。'
	String get idleCleared => '操作がなかったため、処理待ちと担当者を消して最初に戻りました(登録はしていません)。担当者のバーコードから読み取ってください。';

	/// ja: '処理待ちに追加しました({count}件)。次のバーコードを読み取ってください。'
	String queued({required Object count}) => '処理待ちに追加しました(${count}件)。次のバーコードを読み取ってください。';

	/// ja: '{total}件中{done}件を登録して、失敗しました。処理待ちを消しました。最初から読み取ってください。'
	String queueFailed({required Object total, required Object done}) => '${total}件中${done}件を登録して、失敗しました。処理待ちを消しました。最初から読み取ってください。';
}

// Path: log
class BarcodeEntryStrings$log$ja {
	BarcodeEntryStrings$log$ja.internal(this._root);

	final BarcodeEntryStrings _root; // ignore: unused_field

	// Translations

	/// ja: '履歴'
	String get title => '履歴';

	/// ja: 'まだ履歴はありません。'
	String get empty => 'まだ履歴はありません。';

	/// ja: '読み取れないバーコード: {value}'
	String unknown({required Object value}) => '読み取れないバーコード: ${value}';

	/// ja: '{sym} {item}／{task}: 指示数量が完了しています'
	String workDone({required Object sym, required Object item, required Object task}) => '${sym} ${item}／${task}: 指示数量が完了しています';

	/// ja: '{sym} {item}: 受入が完了しています'
	String purchaseDone({required Object sym, required Object item}) => '${sym} ${item}: 受入が完了しています';

	/// ja: '{sym} {item}／{task}: 停止中、または終了しているため登録できません'
	String workBlocked({required Object sym, required Object item, required Object task}) => '${sym} ${item}／${task}: 停止中、または終了しているため登録できません';

	/// ja: '{sym} {item}: 停止中、または全部キャンセル済みのため登録できません'
	String purchaseBlocked({required Object sym, required Object item}) => '${sym} ${item}: 停止中、または全部キャンセル済みのため登録できません';

	/// ja: '取り消しました'
	String get canceled => '取り消しました';

	/// ja: '{sym}: 開始しませんでした'
	String notStarted({required Object sym}) => '${sym}: 開始しませんでした';

	/// ja: '{sym} {item}／{task}: {shelf}から材料を出庫し、作業を開始'
	String started({required Object sym, required Object item, required Object task, required Object shelf}) => '${sym} ${item}／${task}: ${shelf}から材料を出庫し、作業を開始';

	/// ja: '{sym} {item}／{task}: {qty}{unit}を{judge}として{shelf}へ入庫'
	String storedWork({required Object sym, required Object item, required Object task, required Object qty, required Object unit, required Object judge, required Object shelf}) => '${sym} ${item}／${task}: ${qty}${unit}を${judge}として${shelf}へ入庫';

	/// ja: '{sym} {item}／{task}: {qty}{unit}を{judge}として{shelf}へ入庫(指示数量が完了)'
	String storedWorkDone({required Object sym, required Object item, required Object task, required Object qty, required Object unit, required Object judge, required Object shelf}) => '${sym} ${item}／${task}: ${qty}${unit}を${judge}として${shelf}へ入庫(指示数量が完了)';

	/// ja: '{sym} {item}: {qty}{unit}を受入検品({judge})、{shelf}へ入庫'
	String storedPurchase({required Object sym, required Object item, required Object qty, required Object unit, required Object judge, required Object shelf}) => '${sym} ${item}: ${qty}${unit}を受入検品(${judge})、${shelf}へ入庫';

	/// ja: '{shelf}: {item} {qty}{unit}を入庫'
	String storedItem({required Object shelf, required Object item, required Object qty, required Object unit}) => '${shelf}: ${item} ${qty}${unit}を入庫';

	/// ja: '設備点検 {code} {name}: {count}項目を記録(すべて合格)'
	String inspected({required Object code, required Object name, required Object count}) => '設備点検 ${code} ${name}: ${count}項目を記録(すべて合格)';

	/// ja: '設備点検 {code} {name}: {count}項目を記録(要確認 {issues}件)'
	String inspectedWithIssue({required Object code, required Object name, required Object count, required Object issues}) => '設備点検 ${code} ${name}: ${count}項目を記録(要確認 ${issues}件)';

	/// ja: '{sym} {item}: 支給 {qty}{unit}を登録'
	String supplied({required Object sym, required Object item, required Object qty, required Object unit}) => '${sym} ${item}: 支給 ${qty}${unit}を登録';

	/// ja: '登録に失敗: {sym}'
	String failed({required Object sym}) => '登録に失敗: ${sym}';

	/// ja: '処理待ちの登録に失敗({done}/{total}件): {sym}'
	String queueFailed({required Object done, required Object total, required Object sym}) => '処理待ちの登録に失敗(${done}/${total}件): ${sym}';
}

// Path: queue
class BarcodeEntryStrings$queue$ja {
	BarcodeEntryStrings$queue$ja.internal(this._root);

	final BarcodeEntryStrings _root; // ignore: unused_field

	// Translations

	/// ja: '処理待ち'
	String get title => '処理待ち';

	/// ja: 'まとめて登録({count}件)'
	String register({required Object count}) => 'まとめて登録(${count}件)';

	/// ja: '取り消す'
	String get remove => '取り消す';

	/// ja: '{sym} {qty}{unit} → {shelf}'
	String item({required Object sym, required Object qty, required Object unit, required Object shelf}) => '${sym} ${qty}${unit} → ${shelf}';

	/// ja: '{sym} 出庫 {qty} ← {shelf}'
	String issueItem({required Object sym, required Object qty, required Object shelf}) => '${sym} 出庫 ${qty} ← ${shelf}';

	/// ja: '{sym} 完了 合格 {pass} / 不合格 {fail}'
	String resultItem({required Object sym, required Object pass, required Object fail}) => '${sym} 完了 合格 ${pass} / 不合格 ${fail}';
}

// Path: staff
class BarcodeEntryStrings$staff$ja {
	BarcodeEntryStrings$staff$ja.internal(this._root);

	final BarcodeEntryStrings _root; // ignore: unused_field

	// Translations

	/// ja: '担当者: {name}'
	String label({required Object name}) => '担当者: ${name}';

	/// ja: '担当者を替える'
	String get change => '担当者を替える';

	/// ja: '入庫先: {name}'
	String shelf({required Object name}) => '入庫先: ${name}';

	/// ja: '入庫先を替える'
	String get changeShelf => '入庫先を替える';

	/// ja: '担当者のバーコードを読み取り'
	String get topTitle => '担当者のバーコードを読み取り';
}

// Path: recommend
class BarcodeEntryStrings$recommend$ja {
	BarcodeEntryStrings$recommend$ja.internal(this._root);

	final BarcodeEntryStrings _root; // ignore: unused_field

	// Translations

	/// ja: 'おすすめの入庫先'
	String get title => 'おすすめの入庫先';

	/// ja: '同じ品目が入っている棚'
	String get pass => '同じ品目が入っている棚';

	/// ja: '不良品棚'
	String get fail => '不良品棚';

	/// ja: '同じ品目が{qty}{unit}入っています'
	String sameItem({required Object qty, required Object unit}) => '同じ品目が${qty}${unit}入っています';

	/// ja: '不良品棚です'
	String get rejectShelf => '不良品棚です';

	/// ja: 'この棚へ入庫'
	String get pick => 'この棚へ入庫';
}

// Path: contents
class BarcodeEntryStrings$contents$ja {
	BarcodeEntryStrings$contents$ja.internal(this._root);

	final BarcodeEntryStrings _root; // ignore: unused_field

	// Translations

	/// ja: '{name}の中身'
	String title({required Object name}) => '${name}の中身';

	/// ja: '入っているものはありません。'
	String get empty => '入っているものはありません。';

	/// ja: '{item} {qty}{unit}'
	String item({required Object item, required Object qty, required Object unit}) => '${item} ${qty}${unit}';
}

// Path: idle
class BarcodeEntryStrings$idle$ja {
	BarcodeEntryStrings$idle$ja.internal(this._root);

	final BarcodeEntryStrings _root; // ignore: unused_field

	// Translations

	/// ja: '操作がないため、あと{sec}秒で処理待ちと担当者を消して最初に戻ります。'
	String warning({required Object sec}) => '操作がないため、あと${sec}秒で処理待ちと担当者を消して最初に戻ります。';
}

// Path: request
class BarcodeEntryStrings$request$ja {
	BarcodeEntryStrings$request$ja.internal(this._root);

	final BarcodeEntryStrings _root; // ignore: unused_field

	// Translations

	/// ja: '戻る'
	String get back => '戻る';

	/// ja: 'トップに戻る'
	String get top => 'トップに戻る';
}

// Path: modes.work
class BarcodeEntryStrings$modes$work$ja {
	BarcodeEntryStrings$modes$work$ja.internal(this._root);

	final BarcodeEntryStrings _root; // ignore: unused_field

	// Translations

	/// ja: '作業実績'
	String get label => '作業実績';

	/// ja: '作業指示(製造/委託品)のバーコードを読み取ります。'
	String get hint => '作業指示(製造/委託品)のバーコードを読み取ります。';
}

// Path: modes.receive
class BarcodeEntryStrings$modes$receive$ja {
	BarcodeEntryStrings$modes$receive$ja.internal(this._root);

	final BarcodeEntryStrings _root; // ignore: unused_field

	// Translations

	/// ja: '受入検品'
	String get label => '受入検品';

	/// ja: '購入品(発注明細)のバーコードを読み取ります。'
	String get hint => '購入品(発注明細)のバーコードを読み取ります。';
}

// Path: modes.shelf
class BarcodeEntryStrings$modes$shelf$ja {
	BarcodeEntryStrings$modes$shelf$ja.internal(this._root);

	final BarcodeEntryStrings _root; // ignore: unused_field

	// Translations

	/// ja: '棚移動'
	String get label => '棚移動';

	/// ja: '棚のバーコードを読み取り、続けて製品/購入品を読み取ります。'
	String get hint => '棚のバーコードを読み取り、続けて製品/購入品を読み取ります。';
}

// Path: modes.equipment
class BarcodeEntryStrings$modes$equipment$ja {
	BarcodeEntryStrings$modes$equipment$ja.internal(this._root);

	final BarcodeEntryStrings _root; // ignore: unused_field

	// Translations

	/// ja: '設備点検'
	String get label => '設備点検';

	/// ja: '設備のバーコードを読み取ります。'
	String get hint => '設備のバーコードを読み取ります。';
}

// Path: modes.supply
class BarcodeEntryStrings$modes$supply$ja {
	BarcodeEntryStrings$modes$supply$ja.internal(this._root);

	final BarcodeEntryStrings _root; // ignore: unused_field

	// Translations

	/// ja: '支給'
	String get label => '支給';

	/// ja: '支給明細のバーコードを読み取ります。'
	String get hint => '支給明細のバーコードを読み取ります。';
}

// Path: input.inspectionResults
class BarcodeEntryStrings$input$inspectionResults$ja {
	BarcodeEntryStrings$input$inspectionResults$ja.internal(this._root);

	final BarcodeEntryStrings _root; // ignore: unused_field

	// Translations

	/// ja: '合格'
	String get pass => '合格';

	/// ja: '不合格'
	String get fail => '不合格';

	/// ja: '要再点検'
	String get recheck => '要再点検';
}

/// The flat map containing all translations for locale <ja>.
/// Only for edge cases! For simple maps, use the map function of this library.
///
/// The Dart AOT compiler has issues with very large switch statements,
/// so the map is split into smaller functions (512 entries each).
extension on BarcodeEntryStrings {
	dynamic _flatMapFunction(String path) {
		return switch (path) {
			'menu.group' => '作業実績',
			'menu.item' => 'バーコード',
			'title' => 'バーコード',
			'steps.top' => 'リーディングトップ',
			'steps.start' => '開始の選択',
			'steps.issueShelf' => '棚出庫処理',
			'steps.issueQty' => '開始数量の入力',
			'steps.qty' => '合格数量の入力',
			'steps.eval' => '不合格の有無',
			'steps.failQty' => '不合格数量の入力',
			'steps.ng' => '不合格処理',
			'steps.returnReason' => '差の理由',
			'steps.putShelf' => '棚移動リーディング(入庫処理)',
			'steps.stockItem' => '製品/購入品リーディング',
			'steps.stockQty' => '数量入力',
			'steps.recvQty' => '受入検品(数量入力)',
			'steps.recvEval' => '受入検品(不合格の有無)',
			'steps.equipment' => '設備点検',
			'steps.supplyChoice' => '支給の受け入れ・検品',
			'kinds.work' => '作業指示',
			'kinds.shelf' => '棚',
			'kinds.purchase' => '購入品',
			'kinds.item' => '製品/購入品',
			'kinds.equipment' => '設備',
			'kinds.supply' => '支給',
			'kinds.staff' => '担当者',
			'modes.work.label' => '作業実績',
			'modes.work.hint' => '作業指示(製造/委託品)のバーコードを読み取ります。',
			'modes.receive.label' => '受入検品',
			'modes.receive.hint' => '購入品(発注明細)のバーコードを読み取ります。',
			'modes.shelf.label' => '棚移動',
			'modes.shelf.hint' => '棚のバーコードを読み取り、続けて製品/購入品を読み取ります。',
			'modes.equipment.label' => '設備点検',
			'modes.equipment.hint' => '設備のバーコードを読み取ります。',
			'modes.supply.label' => '支給',
			'modes.supply.hint' => '支給明細のバーコードを読み取ります。',
			'input.topTitle' => 'バーコードの読込',
			'input.topHint' => 'バーコードリーダーで読み取るか、文字を入力して Enter を押します。種類は自動で判定します(上の種類を選ぶと、その種類だけを受け付けます)。',
			'input.label' => 'バーコード / 入力',
			'input.commit' => '決定',
			'input.camera' => 'カメラで読み取る',
			'input.cameraClose' => 'カメラを閉じる',
			'input.cameraError' => 'カメラを使えません。権限を確認するか、リーダー・手入力を使ってください。',
			'input.cancel' => '取り消し',
			'input.qtyLabel' => '数量',
			'input.openRegister' => '実績登録の画面を開く',
			'input.startQuestion' => 'この作業を開始しますか(材料を棚から出庫します)。',
			'input.answerYes' => 'はい',
			'input.answerNo' => 'いいえ',
			'input.pass' => '不合格なし(登録へ)',
			'input.fail' => '不合格あり',
			'input.evalQuestion' => '不合格はありますか。',
			'input.ngReason' => '不合格の理由',
			'input.ngConfirm' => '不合格として進める',
			'input.issueShelfHint' => ({required Object item}) => '「${item}」の材料を取り出す棚を読み取ると、出庫して作業を開始します。',
			'input.putShelfHint' => ({required Object judge, required Object qty, required Object unit}) => '${judge}品${qty}${unit}を入れる棚を読み取ると、入庫処理をします。',
			'input.stockItemHint' => ({required Object shelf}) => '「${shelf}」へ入れる製品/購入品を読み取ります。',
			'input.qtyHint' => ({required Object remain, required Object unit}) => '残り ${remain}${unit}(1以上の整数)',
			'input.issueQtyHint' => ({required Object item, required Object shelf, required Object max, required Object unit}) => '「${item}」の開始数量を入れてください(棚「${shelf}」から払い出す。最大 ${max}${unit})',
			'input.passQtyHint' => ({required Object max, required Object unit}) => '合格数量を入れてください(最大 ${max}${unit}。全量が不合格のときは 0)',
			'input.failQtyHint' => ({required Object max, required Object unit}) => '不合格数量を入れてください(最大 ${max}${unit})',
			'input.returnQuestion' => ({required Object diff, required Object unit}) => '完了が取り出しより ${diff}${unit} 少ないです。差は払出元の棚へ戻します。理由を選んでください。',
			'input.returnReasonLabel' => '差の理由',
			'input.returnConfirm' => 'この理由で登録',
			'input.inspectionSave' => '点検結果を記録',
			'input.inspectionResults.pass' => '合格',
			'input.inspectionResults.fail' => '不合格',
			'input.inspectionResults.recheck' => '要再点検',
			'input.judgePass' => '合格',
			'input.judgeFail' => '不合格',
			'input.supplySummary' => ({required Object item, required Object remain, required Object unit, required Object held}) => '${item}: 未受入 ${remain}${unit}、検品待ち(仮止め) ${held}${unit}',
			'input.supplyChoiceLabel' => '操作を選んでください。',
			'input.supplyReceive' => '受け入れる(仮止めにする)',
			'input.supplyAccept' => '検品に合格(仮止めを外す)',
			'input.supplyReject' => '検品で不合格(異常を登録。仮止めのまま)',
			'input.supplyRegister' => '登録',
			'returnReasons.overDay' => '日またぎ',
			'returnReasons.handover' => '交代の引き継ぎ',
			'returnReasons.setup' => '段取り替え',
			'returnReasons.other' => 'その他',
			'ngReasons.dimension' => '寸法不良',
			'ngReasons.appearance' => '外観不良',
			'ngReasons.material' => '材料不良',
			'ngReasons.shortage' => '数量不足',
			'ngReasons.other' => 'その他',
			'notice.empty' => 'バーコードを読み取るか、文字を入力してください。',
			'notice.unknown' => ({required Object value}) => '「${value}」は登録されていないバーコードです。もう一度読み取ってください。',
			'notice.wrongKind' => ({required Object mode, required Object expected, required Object actual}) => '「${mode}」では${expected}のバーコードを読み取ります。読み取ったのは${actual}です。',
			'notice.needShelfFirst' => '製品/購入品は、先に棚のバーコードを読み取ってください(棚移動)。',
			'notice.expectShelf' => ({required Object actual}) => '${actual}のバーコードです。棚のバーコードを読み取ってください。',
			'notice.expectItem' => ({required Object actual}) => '${actual}のバーコードです。製品/購入品のバーコードを読み取ってください。',
			'notice.qtyInvalid' => '数量は1以上の整数で入力してください。',
			'notice.qtyOverWork' => ({required Object remain, required Object unit}) => '指示数量の残りは${remain}${unit}です。それ以下の数量を入力してください。',
			'notice.qtyOverPurchase' => ({required Object remain, required Object unit}) => '発注数量の残りは${remain}${unit}です。それ以下の数量を入力してください。',
			'notice.workDone' => 'この作業指示は、指示数量まで完了しています。次のバーコードを読み取ってください。',
			'notice.purchaseDone' => 'この購入品は、発注数量まで受け入れ済みです。次のバーコードを読み取ってください。',
			'notice.workReplacedChanged' => ({required Object task, required Object current}) => 'この工程(${task})は、作業指示の変更で無くなりました。作業指示書が変更されています。生産指示(作業指示書)を確認してください。いまの工程: ${current}',
			'notice.workReplacedCancelled' => ({required Object task}) => 'この工程(${task})の生産は、取り消されました。生産指示(作業指示書)を確認してください。',
			'notice.workSkipped' => ({required Object symbols}) => 'スキップしています。前の工程(${symbols})に実績がありません。次の工程が前の工程へ処置を依頼してください。',
			'notice.workStopped' => 'この作業指示は停止中です。停止を解除してから登録してください。次のバーコードを読み取ってください。',
			'notice.workClosed' => 'この作業指示は、打ち切りまたは受注のキャンセルで終了しています。登録できません。次のバーコードを読み取ってください。',
			'notice.purchaseStopped' => 'この発注明細は停止中です。停止を解除してから登録してください。次のバーコードを読み取ってください。',
			'notice.purchaseClosed' => 'この発注明細は全部キャンセル済みです。登録できません。次のバーコードを読み取ってください。',
			'notice.canceled' => '取り消しました。最初から読み取ってください。',
			'notice.notStarted' => '開始しませんでした。次のバーコードを読み取ってください。',
			'notice.started' => ({required Object shelf}) => '${shelf}から出庫し、作業を開始しました。次のバーコードを読み取ってください。',
			'notice.stored' => ({required Object shelf}) => '${shelf}へ入庫しました。次のバーコードを読み取ってください。',
			'notice.inspected' => '点検結果を記録しました。次のバーコードを読み取ってください。',
			'notice.supplied' => '支給を登録しました。次のバーコードを読み取ってください。',
			'notice.qtyOverSupply' => ({required Object remain, required Object unit}) => '登録できる数量は${remain}${unit}までです。それ以下の数量を入力してください。',
			'notice.failed' => '登録できませんでした。通信の状態を確認して、もう一度お試しください。',
			'notice.needOperator' => '最初に担当者のバーコードを読み取ってください。処理待ちを消しました。',
			'notice.operatorSet' => ({required Object name}) => '担当者: ${name}。次のバーコードを読み取ってください。',
			'notice.idleCleared' => '操作がなかったため、処理待ちと担当者を消して最初に戻りました(登録はしていません)。担当者のバーコードから読み取ってください。',
			'notice.queued' => ({required Object count}) => '処理待ちに追加しました(${count}件)。次のバーコードを読み取ってください。',
			'notice.queueFailed' => ({required Object total, required Object done}) => '${total}件中${done}件を登録して、失敗しました。処理待ちを消しました。最初から読み取ってください。',
			'log.title' => '履歴',
			'log.empty' => 'まだ履歴はありません。',
			'log.unknown' => ({required Object value}) => '読み取れないバーコード: ${value}',
			'log.workDone' => ({required Object sym, required Object item, required Object task}) => '${sym} ${item}／${task}: 指示数量が完了しています',
			'log.purchaseDone' => ({required Object sym, required Object item}) => '${sym} ${item}: 受入が完了しています',
			'log.workBlocked' => ({required Object sym, required Object item, required Object task}) => '${sym} ${item}／${task}: 停止中、または終了しているため登録できません',
			'log.purchaseBlocked' => ({required Object sym, required Object item}) => '${sym} ${item}: 停止中、または全部キャンセル済みのため登録できません',
			'log.canceled' => '取り消しました',
			'log.notStarted' => ({required Object sym}) => '${sym}: 開始しませんでした',
			'log.started' => ({required Object sym, required Object item, required Object task, required Object shelf}) => '${sym} ${item}／${task}: ${shelf}から材料を出庫し、作業を開始',
			'log.storedWork' => ({required Object sym, required Object item, required Object task, required Object qty, required Object unit, required Object judge, required Object shelf}) => '${sym} ${item}／${task}: ${qty}${unit}を${judge}として${shelf}へ入庫',
			'log.storedWorkDone' => ({required Object sym, required Object item, required Object task, required Object qty, required Object unit, required Object judge, required Object shelf}) => '${sym} ${item}／${task}: ${qty}${unit}を${judge}として${shelf}へ入庫(指示数量が完了)',
			'log.storedPurchase' => ({required Object sym, required Object item, required Object qty, required Object unit, required Object judge, required Object shelf}) => '${sym} ${item}: ${qty}${unit}を受入検品(${judge})、${shelf}へ入庫',
			'log.storedItem' => ({required Object shelf, required Object item, required Object qty, required Object unit}) => '${shelf}: ${item} ${qty}${unit}を入庫',
			'log.inspected' => ({required Object code, required Object name, required Object count}) => '設備点検 ${code} ${name}: ${count}項目を記録(すべて合格)',
			'log.inspectedWithIssue' => ({required Object code, required Object name, required Object count, required Object issues}) => '設備点検 ${code} ${name}: ${count}項目を記録(要確認 ${issues}件)',
			'log.supplied' => ({required Object sym, required Object item, required Object qty, required Object unit}) => '${sym} ${item}: 支給 ${qty}${unit}を登録',
			'log.failed' => ({required Object sym}) => '登録に失敗: ${sym}',
			'log.queueFailed' => ({required Object done, required Object total, required Object sym}) => '処理待ちの登録に失敗(${done}/${total}件): ${sym}',
			'queue.title' => '処理待ち',
			'queue.register' => ({required Object count}) => 'まとめて登録(${count}件)',
			'queue.remove' => '取り消す',
			'queue.item' => ({required Object sym, required Object qty, required Object unit, required Object shelf}) => '${sym} ${qty}${unit} → ${shelf}',
			'queue.issueItem' => ({required Object sym, required Object qty, required Object shelf}) => '${sym} 出庫 ${qty} ← ${shelf}',
			'queue.resultItem' => ({required Object sym, required Object pass, required Object fail}) => '${sym} 完了 合格 ${pass} / 不合格 ${fail}',
			'staff.label' => ({required Object name}) => '担当者: ${name}',
			'staff.change' => '担当者を替える',
			'staff.shelf' => ({required Object name}) => '入庫先: ${name}',
			'staff.changeShelf' => '入庫先を替える',
			'staff.topTitle' => '担当者のバーコードを読み取り',
			'recommend.title' => 'おすすめの入庫先',
			'recommend.pass' => '同じ品目が入っている棚',
			'recommend.fail' => '不良品棚',
			'recommend.sameItem' => ({required Object qty, required Object unit}) => '同じ品目が${qty}${unit}入っています',
			'recommend.rejectShelf' => '不良品棚です',
			'recommend.pick' => 'この棚へ入庫',
			'contents.title' => ({required Object name}) => '${name}の中身',
			'contents.empty' => '入っているものはありません。',
			'contents.item' => ({required Object item, required Object qty, required Object unit}) => '${item} ${qty}${unit}',
			'idle.warning' => ({required Object sec}) => '操作がないため、あと${sec}秒で処理待ちと担当者を消して最初に戻ります。',
			'request.back' => '戻る',
			'request.top' => 'トップに戻る',
			_ => null,
		};
	}
}
