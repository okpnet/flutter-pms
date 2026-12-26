import 'package:flgtable_lib/flgtable_lib.dart' show RowStyleRule;

import 'record.dart';

/// 項目の種類。入力の部品と検証が決まる。
enum FieldKind {
  /// 1行の文字。
  text,

  /// 複数行の文字。
  multiline,

  /// 数値(整数・小数)。
  number,

  /// 日付(yyyy-MM-dd)。
  date,

  /// 決められた選択肢から1つ(値は選択肢の文字列)。
  choice,

  /// ほかの実体の1件(値はその実体の id)。
  reference,

  /// JSON にできる条件(演算子 + 値。値は文字列の JSON)。入力は演算子をリストから選び、値は手で入力する。
  condition,

  /// 真偽値(チェックボックス・トグル)。値は [flagOn](オン)または空(オフ)。
  flag,

  /// ファイル(値は [EntityFile] の JSON)。台帳はファイル名を出し、押すとダウンロード、編集は選んでアップロードする。
  /// 実体は別の保存先にあり、DB には ID だけを持つ([IEntityFileTransfer] がアプリから差し込まれる)。
  file,
}

/// [FieldDefinition.isYesNoChoice] の、オン・オフの値。
const String yesNoOn = 'はい';
const String yesNoOff = 'いいえ';

/// [FieldKind.flag] がオンのときの値。
const String flagOn = '1';

/// 参照の選択肢を、同じ画面の別の参照で選んだ1件の値で絞る指定([FieldDefinition.optionFilters])。
///
/// 例: 引当元の在庫は、選んだ購買注文明細の品目と同じ品目の在庫だけ。
/// [source] の項目(参照)で選んだ1件の [sourceField] の値と、この参照先の各件の [targetField] が等しいものだけを出す。
class OptionFilter {
  const OptionFilter({
    required this.source,
    required this.sourceField,
    required this.targetField,
  });

  /// 同じ実体の、絞り込みの元になる参照の項目のキー。
  final String source;

  /// [source] で選んだ1件の中の、比べる値の項目のキー。
  /// 所有する親([EntityDefinition.owner])の項目は `parent.項目`(親の親は `parent.parent.項目`)で指す。
  final String sourceField;

  /// [sourceField] の、所有する親をたどる印。
  static const parentPrefix = 'parent.';

  /// この参照先の各件の中の、比べられる値の項目のキー。
  final String targetField;

  Map<String, Object?> toJson() => {
    'source': source,
    'sourceField': sourceField,
    'targetField': targetField,
  };
}

/// 数値の上限を、同じ画面の別の参照で選んだ1件の値から取る指定([FieldDefinition.maxFrom])。
/// 例: 引当数量は、選んだ在庫の出庫可能数まで。
class LimitSource {
  const LimitSource({required this.source, required this.field});

  /// 同じ実体の、上限の元になる参照の項目のキー。
  final String source;

  /// [source] で選んだ1件の中の、上限になる数値の項目のキー。
  final String field;

  Map<String, Object?> toJson() => {'source': source, 'field': field};
}

/// 項目の定義。表示名は含めず([EntityLabels]が言語ごとに返す)、キーと種類だけを持つ。
///
/// キーは model_providers の各モデルパッケージ のビュー(DB の列)に合わせる。
class FieldDefinition {
  const FieldDefinition({
    required this.key,
    this.kind = FieldKind.text,
    this.required = true,
    this.options = const [],
    this.optionLabels = const {},
    this.reference,
    this.picker = false,
    this.pickFilter = const {},
    this.readOnly = false,
    this.hidden = false,
    this.inEdit = true,
    this.inList = true,
    this.toggle = false,
    this.disables,
    this.ge,
    this.gt,
    this.le,
    this.lt,
    this.scale,
    this.notBefore,
    this.exclusiveWith,
    this.optionFilters = const [],
    this.maxFrom = const [],
    this.needUnless,
    this.lockedBy,
    this.total = false,
    this.money = false,
    this.currencyKey,
    this.provisionalKey,
  }) : assert(
         kind != FieldKind.reference || reference != null,
         'reference には参照先の実体キーが必要',
       );

  final String key;
  final FieldKind kind;
  final bool required;

  /// [FieldKind.choice] の選択肢。
  final List<String> options;

  /// [options] の表示の文(言語ごと)。値 → (言語コード → 文)。値(保存する文字)は変えず、画面に出す文だけを言語に合わせる。
  /// 無い値・言語は、日本語の文、それも無ければ値そのまま([optionLabel])。
  final Map<String, Map<String, String>> optionLabels;

  /// [value] の選択肢を [languageCode] で表示する文。
  String optionLabel(String value, String languageCode) {
    final labels = optionLabels[value];
    if (labels == null || labels.isEmpty) return value;
    return labels[languageCode] ?? labels['ja'] ?? value;
  }

  /// 選択肢が「はい」「いいえ」の 2 つだけの選択(真偽を文字で持つ取得元)。台帳は中央の印(✓)、編集はチェックボックスで出す。値は取得元との約束のまま「はい」「いいえ」。
  bool get isYesNoChoice =>
      kind == FieldKind.choice &&
      options.length == 2 &&
      options[0] == yesNoOn &&
      options[1] == yesNoOff;

  /// [FieldKind.reference] の参照先の実体キー。
  final String? reference;

  /// [FieldKind.reference] を、参照先の台帳の画面で選んで戻る方式にする(リストの代わりに選択ボタン)。
  /// 参照先が多い・検索して選びたいときに使う。選択は呼び出し側([EntityEditPage.onPick])が行う。
  final bool picker;

  /// [picker] の選択画面を、この画面の別の項目の値で絞る。キーは選ぶ台帳の項目、値はこの画面の項目のキー。
  /// 値が空の項目は絞らない(例: 支給のロットを、同じ画面で決めた品目のロットだけにする `{'item': 'item'}`)。
  final Map<String, String> pickFilter;

  /// 読み取り専用(集計・計算された値。DB のビューの集計列など)。
  /// 編集画面では表示だけ、台帳では列(読み取り専用の列)にする。入力・検証・保存の対象にしない。
  final bool readOnly;

  /// 編集画面に出さない(値は初期値・読み込みのまま保持して保存に渡す。行の ID など、利用者に見せない値用)。
  final bool hidden;

  /// 編集画面に項目として出すか。false の項目は、台帳の列には出る(警告の行だけで見せる項目など。値は [IEntityWarningSource] が返す)。
  final bool inEdit;

  /// 台帳(一覧)に列として出すか。false の項目は、編集・検索の対象のまま、一覧の列にしない
  /// (列が多いと横にあふれて読みにくいため。住所の細かい項目など)。
  final bool inList;

  /// [FieldKind.flag] をトグル(スイッチ)で入力する。false はチェックボックス。
  final bool toggle;

  /// [FieldKind.flag] がオンのとき、無効にして値を空にする別の項目のキー(例: 言い値のとき単価)。
  final String? disables;

  /// 数値の下限。[ge] は「以上」、[gt] は「より大きい」。
  final num? ge;
  final num? gt;

  /// 数値の上限。[le] は「以下」、[lt] は「より小さい」(固定の値。進捗は 100 以下など)。
  final num? le;
  final num? lt;

  /// 数値の小数の桁数の上限(DB の列の scale)。これを超える入力は、保存時に丸められるため拒否する
  /// ([EntityFieldError.tooManyDecimals])。null は検査しない。
  final int? scale;

  /// [FieldKind.date] が、同じ実体の別の日付の項目(キー)以降でなければならない
  /// (例: 到着予定日は予定日以降)。どちらかが空のときは検証しない。
  final String? notBefore;

  /// [FieldKind.reference] が、別の参照の項目(キー)とどちらか一方だけを選ぶ(排他)。
  /// 片方を選ぶともう片方は空になり、選べなくなる。保存には、どちらかが必要(両方とも required: false で定義し、
  /// 相手の項目にも同じ指定を書く)。
  final String? exclusiveWith;

  /// [FieldKind.reference] の選択肢を絞る指定。選ばれている元が複数あるときは、いずれかに合うもの。
  /// 元がまだ選ばれていないときは、絞らない。
  final List<OptionFilter> optionFilters;

  /// 数値の上限を、選んだ参照先の値から取る指定。複数あるときは、いちばん小さい値までとする。
  /// 元がまだ選ばれていないときは、その元を数えない。
  final List<LimitSource> maxFrom;

  /// 別の [FieldKind.flag] 項目がオンでなければ必須にする(例: 言い値でなければ単価は必須)。
  final String? needUnless;

  /// [FieldKind.flag] を、この実体キーの子が存在する間は外せなくする
  /// (例: 品目の購入品は、仕入先が登録されている間は外せない)。子は、この実体が所有する子の台帳。
  final String? lockedBy;

  /// 台帳の下に、表示している行の合計を出す(数値の項目。DB のビューの値の総計。例: 在庫評価額)。
  final bool total;

  /// 金額の項目(数値)。台帳・編集・合計に、通貨の単位(`MoneyFormat`)を付けて出す。値は変えない(表示だけ。換算しない)。
  /// 数量の単位(`shared_unit`)とは別。
  final bool money;

  /// 金額の項目([money])の通貨の記号を持つ、同じ行の項目のキー(取引の通貨。例: `currency_symbol`)。値があるときは、その記号で出す(位置は設定の言語ごと)。
  /// 無いとき・空のときは、設定の通貨(`MoneyFormat`)。台帳の合計は、行の通貨がすべて同じときだけ記号を付ける。
  final String? currencyKey;

  /// 金額の項目([money])が、仮のレートで換算した値かを示す真偽の項目のキー(同じ行。例: `rate_provisional`)。
  /// オンの行は、値に「(仮)」を付ける(一部の行だけが仮のとき、その行だけ)。台帳の合計は、表示している行に 1 つでも仮の行があれば「(一部仮)」を付ける。
  final String? provisionalKey;

  Map<String, Object?> toJson() => {
    'key': key,
    'kind': kind.name,
    'required': required,
    'options': options,
    if (optionLabels.isNotEmpty) 'optionLabels': optionLabels,
    'reference': reference,
    'picker': picker,
    if (pickFilter.isNotEmpty) 'pickFilter': pickFilter,
    'readOnly': readOnly,
    'toggle': toggle,
    'disables': disables,
    'ge': ge,
    'gt': gt,
    'le': le,
    'lt': lt,
    if (scale != null) 'scale': scale,
    'notBefore': notBefore,
    'exclusiveWith': exclusiveWith,
    'optionFilters': [for (final o in optionFilters) o.toJson()],
    'maxFrom': [for (final m in maxFrom) m.toJson()],
    'needUnless': needUnless,
    'lockedBy': lockedBy,
    if (total) 'total': total,
    if (money) 'money': money,
    if (currencyKey != null) 'currencyKey': currencyKey,
    if (provisionalKey != null) 'provisionalKey': provisionalKey,
  };
}

/// 他の実体から、この実体の1件を参照している一覧(例: 力量を持つ作業者)。
/// 読み取り専用で、編集画面の下に出す。
class ReverseList {
  const ReverseList({
    required this.entity,
    required this.field,
    this.editable = false,
  });

  /// 参照している側の実体のキー。
  final String entity;

  /// [entity] の中で、この実体を参照している項目のキー。
  final String field;

  /// true のとき、行を開くと [entity] の編集へ進み、見出しの右の「追加」で、この1件を [field] の初期値にして新規登録を開く
  /// (所有する子ではない関連する実体を、親の画面から追加・編集するため。例: 監査標準の項目)。
  final bool editable;

  Map<String, Object?> toJson() => {
    'entity': entity,
    'field': field,
    if (editable) 'editable': true,
  };
}

/// 所有する子の台帳を、親の表の各行に子の表を入れた「表の中の表」で出す指定。
///
/// 子の実体の定義([EntityDefinition.nest])に持たせる。親の一覧は [where](項目のキー → 値)で絞る
/// (例: 購入品にチェックの入った品目)。
class NestedList {
  const NestedList({
    required this.parent,
    this.where = const {},
    this.menuGroup,
    this.replacesParent = false,
  });

  /// トップメニューのグループの識別子(例: 購買)。省略すると、機能のグループ。
  final String? menuGroup;

  /// 親の実体のキー(子の [EntityDefinition.owner])。
  final String parent;

  /// 親の行の絞り込み(項目のキー → 値)。
  final Map<String, String> where;

  /// 親の台帳(`/e/<親>`)を、この「表の中の表」にする(親の表の各行に子の表を入れる)。子の台帳はメニューに出さない。
  /// 親の新規登録・編集は、この画面から親の編集画面へ進む。
  final bool replacesParent;

  Map<String, Object?> toJson() => {
    'parent': parent,
    'where': where,
    'menuGroup': menuGroup,
    if (replacesParent) 'replacesParent': true,
  };
}

/// 台帳の各行に出すボタンの指定([EntityDefinition.rowActions])。
///
/// 押すと、別の実体 [target] の新規登録を、行の値を初期値にして開く(例: 在庫の行の「引当予約」で、
/// その在庫を引当元にした引当予約の登録)。ボタンの名称は [EntityLabels.field] に [key] で問い合わせる。
/// 開く処理は、台帳を出す側が行う([EntityListPage.onAction])。
class RowAction {
  const RowAction({
    required this.key,
    required this.target,
    this.initialValues = const {},
    this.whenAny = const [],
    this.whenNone = const [],
    this.labels = const {},
  });

  /// ボタンの識別子(名称を引くキー。実体の項目のキーと重ならない名前にする)。
  final String key;

  /// 新規登録を開く実体のキー。空のときは、実体の画面を開かず、機能が処理する
  /// (`EntityFeatureModule.handleRowAction`。例: 別の機能の画面へ進む)。
  final String target;

  /// [target] の項目のキー → 初期値にする、この行の項目のキー(`id` はこの行の id)。
  final Map<String, String> initialValues;

  /// ボタンを出す条件(この行の真偽の項目のキー)。どれかがオン([flagOn])の行にだけボタンを出す。空のときは全行に出す。
  /// 行の種類を真偽の列(チェック)で見分ける台帳で、種類ごとに使える操作だけを出すため(コード値で分岐しない)。
  final List<String> whenAny;

  /// ボタンを出さない条件(この行の真偽の項目のキー)。どれもオンでない([flagOn] でない)行にだけボタンを出す。空のときは条件なし。
  /// 「停止中でないときだけ停止」のように、状態を真偽の列で判定して、使えない操作を出さないため([whenAny] と併用できる。両方を満たす行に出す)。
  final List<String> whenNone;

  /// ボタンの名称(言語コード → 名称)。別の機能が足した操作([EntityCatalog.contributeRowActions])は、相手の機能の言語ファイルに名称が無いため、自分で持つ。
  /// 空のときは、台帳の機能の名称([EntityLabels.field])を使う。
  final Map<String, String> labels;

  /// [languageCode] のボタンの名称。[labels] が空なら null。無い言語は日本語、それも無ければ最初の名称。
  String? labelFor(String languageCode) => labels.isEmpty
      ? null
      : labels[languageCode] ?? labels['ja'] ?? labels.values.first;

  /// この行にボタンを出すか。
  bool visibleFor(EntityRecord record) =>
      (whenAny.isEmpty || whenAny.any((k) => record.valueOf(k) == flagOn)) &&
      whenNone.every((k) => record.valueOf(k) != flagOn);

  /// この行から、[target] の初期値を作る。
  Map<String, String> initialValuesOf(EntityRecord record) => {
    for (final e in initialValues.entries)
      e.key: e.value == idSource ? record.id : record.valueOf(e.value),
  };

  /// [initialValues] で、行の id を指す値。
  static const idSource = 'id';

  Map<String, Object?> toJson() => {
    'key': key,
    'target': target,
    'initialValues': initialValues,
    if (whenAny.isNotEmpty) 'whenAny': whenAny,
    if (whenNone.isNotEmpty) 'whenNone': whenNone,
    if (labels.isNotEmpty) 'labels': labels,
  };
}

/// 実体(台帳の1種類)の定義。
class EntityDefinition {
  const EntityDefinition({
    required this.key,
    required this.fields,
    this.owner,
    this.isTree = false,
    this.treeTitle = const [],
    this.treeTags,
    this.inlineInOwner = true,
    this.uniqueKeys = const [],
    this.reverseLists = const [],
    this.nest,
    this.viewOnly = false,
    this.fixedRows = false,
    this.rowActions = const [],
    this.inMenu = true,
    this.compactFlags = false,
    this.confirmSave = false,
    this.dimWhen = const [],
  }) : assert(!(isTree && owner != null), 'ツリーと所有は同時に持てない');

  /// 実体のキー(全体で一意。画面のパスにも使う)。
  final String key;
  final List<FieldDefinition> fields;

  /// 所有する親の実体キー。あれば、親の編集画面の下に表示する子の台帳になる。
  final String? owner;

  /// 同じ実体の中で親子(ツリー)を持つか。
  final bool isTree;

  /// 木の台帳の行の見出し(項目のキーの並び。値を空白でつなぎ、太字で出す。例: 組織コード + 組織名称)。
  /// 空のときは、項目を列として並べる(表の形)。あれば、1 列の木(見出し + タグ + 配下の件数)で出す。
  final List<String> treeTitle;

  /// 木の行の右端にタグで出す、子の台帳の実体のキー(例: 部署区分の割当)。
  /// タグの文字は、その子の台帳の最初の参照の項目の表示名。
  final String? treeTags;

  /// 子の台帳を、親の編集画面の下に並べるか(既定は並べる)。false の子は、独立したページ
  /// (台帳 `/e/<キー>`・編集 `/e/<キー>/<id>`)として開く(親の編集のバランスを保つため。例: 会社の提供・役職)。
  final bool inlineInOwner;

  /// 重複を認めない項目の組(DB の一意制約・画面案の「重複不可」)。
  /// 範囲は、所有される実体なら同じ親の中、それ以外は全体。空の値は対象にしない。
  final List<List<String>> uniqueKeys;

  /// この実体を参照している一覧(編集画面の下に読み取り専用で出す)。
  final List<ReverseList> reverseLists;

  /// 子の台帳を、親の表の各行に子の表を入れた「表の中の表」で出す指定(台帳は `/e/<キー>`)。
  final NestedList? nest;

  /// 読み取り専用の実体(DB のビューなど)。台帳に「新規」を出さず、編集画面に保存・削除を出さない。
  final bool viewOnly;

  /// 行の追加・削除をしない実体(既存の行の値だけを直す。例: 部品表の所要量)。台帳に「新規」を、編集画面に削除を出さない。
  final bool fixedRows;

  /// メニューに出すか。行のボタンからだけ開く操作の実体(例: 未処置の処置)は false にする。
  final bool inMenu;

  /// 台帳の真偽の列を、オンのときだけ印(✓)を出し、オフは空にするか(false は はい/いいえ)。真偽の列が多い台帳で、どれがオンかを見分けやすくする。
  final bool compactFlags;

  /// 保存の前に、実行の確認(取り消せない旨)を出し、成功したら完了を通知するか。追記だけの操作の実体用。
  final bool confirmSave;

  /// 台帳の行をグレーアウトする条件(この実体の真偽の項目のキー)。どれかがオン(`flagOn` または はい)の行を薄く出す(例: キャンセル済み・停止中)。
  /// 台帳・表の中の表の両方に使い、行の書式の規則(`flgtable_lib` の `RowStyleRule`)で当てる。
  final List<String> dimWhen;

  /// 台帳の各行に出すボタン(別の実体の新規登録を開く)。
  final List<RowAction> rowActions;

  /// 行の操作を足した定義を返す(同じキーの操作は足さない)。別の機能が、自分の操作を、他の機能の実体へ足すときに使う。
  EntityDefinition withExtraRowActions(List<RowAction> extra) {
    final known = {for (final a in rowActions) a.key};
    return EntityDefinition(
      key: key,
      fields: fields,
      owner: owner,
      isTree: isTree,
      treeTitle: treeTitle,
      treeTags: treeTags,
      inlineInOwner: inlineInOwner,
      uniqueKeys: uniqueKeys,
      reverseLists: reverseLists,
      nest: nest,
      viewOnly: viewOnly,
      fixedRows: fixedRows,
      rowActions: [
        ...rowActions,
        for (final a in extra)
          if (known.add(a.key)) a,
      ],
      inMenu: inMenu,
      compactFlags: compactFlags,
      confirmSave: confirmSave,
      dimWhen: dimWhen,
    );
  }

  /// 親の編集画面の下に表示する子の台帳か。
  bool get isChild => owner != null;

  /// [dimWhen] に基づく行の書式の規則(無ければ空)。
  List<RowStyleRule<EntityRecord>> get rowStyles => dimWhen.isEmpty
      ? const []
      : [
          RowStyleRule<EntityRecord>(
            when: (r) => dimWhen.any((k) {
              final v = r.valueOf(k);
              return v == flagOn || v == 'はい';
            }),
          ),
        ];

  FieldDefinition? field(String key) {
    for (final f in fields) {
      if (f.key == key) return f;
    }
    return null;
  }

  /// 名称(`name`)を持たず、選択方式の参照([FieldDefinition.picker])で名称を借りている項目
  /// (例: 設備の名称は、品目の名称)。無ければ null。
  FieldDefinition? get nameReference {
    if (field('name') != null) return null;
    for (final f in fields) {
      if (f.kind == FieldKind.reference && f.picker) return f;
    }
    return null;
  }

  /// 他の実体から選ぶときの表示に使う項目。
  /// 「コード(code・no)+ 名称(name)」があればそれ、なければ先頭から文字・数値の最大2つ。
  List<FieldDefinition> get displayFields {
    final texts = [
      for (final f in fields)
        if (f.kind == FieldKind.text || f.kind == FieldKind.number) f,
    ];
    final name = texts.where((f) => f.key == 'name').firstOrNull;
    if (name != null) {
      final code = texts
          .where((f) => f.key == 'code' || f.key == 'no')
          .firstOrNull;
      return [?code, name];
    }
    return texts.take(2).toList();
  }

  Map<String, Object?> toJson() => {
    'key': key,
    'owner': owner,
    'isTree': isTree,
    'uniqueKeys': uniqueKeys,
    'reverseLists': [for (final r in reverseLists) r.toJson()],
    'nest': nest?.toJson(),
    'viewOnly': viewOnly,
    if (fixedRows) 'fixedRows': fixedRows,
    if (dimWhen.isNotEmpty) 'dimWhen': dimWhen,
    'rowActions': [for (final a in rowActions) a.toJson()],
    'fields': [for (final f in fields) f.toJson()],
  };
}

/// 表示名を言語ごとに返す。多言語(slang)で作った文字列を橋渡しする。
abstract interface class EntityLabels {
  /// 実体の名称。
  String entity(String entityKey);

  /// 項目の名称。
  String field(String entityKey, String fieldKey);

  /// 参照している一覧([ReverseList])の見出し(例: 力量の「保持者」)。
  String reverse(String entityKey, String reverseEntityKey);
}
