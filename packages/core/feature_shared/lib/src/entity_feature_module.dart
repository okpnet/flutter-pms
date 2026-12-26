import 'package:baton_lib/baton_lib.dart';
import 'package:entity_screens/entity_screens.dart';
import 'package:flutter/material.dart' show Icons, OutlinedButton;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:selection_result/selection_result.dart';

import 'column_layout_provider.dart';
import 'command_bus_provider.dart';
import 'feature_module.dart';
import 'inquiry.dart';
import 'entity_new_defaults_provider.dart';
import 'entity_report_request.dart';
import 'extra_field_labels.dart';
import 'locale_provider.dart';
import 'menu.dart';
import 'screen_feature_module.dart' show ScreenFeatureDestination;
import 'money_format_provider.dart';

/// 実体の台帳へ。[entityKey] は実体のキー(例: `unit`)。
///
/// [filter] は絞り込み(項目のキー → 値)。同じ実体を役割ごとの台帳として開くときに使う
/// (例: 利害関係者のうち `is_customer: はい` が顧客台帳)。新規登録の初期値にも引き継ぐ。
final class EntityListDestination extends PageDestination<void> {
  const EntityListDestination(this.entityKey, {this.filter = const {}});

  final String entityKey;
  final Map<String, String> filter;

  @override
  Map<String, Object?> toJson() => {
    ...super.toJson(),
    'entityKey': entityKey,
    'filter': filter,
  };
}

/// 実体の台帳を開いて 1 件を選び、選択の結果([Selection]: 実体のキー・id・表示名)を返す(取り消しは null)。
///
/// 別の機能の実体を選ぶとき(例: 設備が品目を選ぶ)に、機能同士がコンパイル時に依存せず、
/// 実体のキーだけで使う。選択の結果は CommandBus で受け取る。
/// [entityKey] は、実体のキーのほか、別名(例: `supplier`。[EntityFeatureModule.pickAliases])も使える。
final class EntityPickerDestination extends PageDestination<Selection?> {
  const EntityPickerDestination(this.entityKey, {this.filter = const {}});

  final String entityKey;

  /// 選ぶ台帳の絞り込み(項目のキー → 値)。別名の絞り込みに加わる(例: 支給のロットを、品目で絞る)。
  final Map<String, String> filter;

  @override
  Map<String, Object?> toJson() => {
    ...super.toJson(),
    'entityKey': entityKey,
    if (filter.isNotEmpty) 'filter': filter,
  };
}

/// 選択の別名。別名のキー(例: `supplier`)で選ぶと、[entityKey] の台帳を [filter] で絞って開く。
class PickAlias {
  const PickAlias(this.entityKey, {this.filter = const {}});

  final String entityKey;
  final Map<String, String> filter;
}

/// 実体の編集へ。[id] が null なら新規。子の台帳の新規は [parentId] に所有する親の id。
/// 新規のとき、[initialValues] が項目の初期値になる。
final class EntityEditDestination extends PageDestination<void> {
  const EntityEditDestination(
    this.entityKey, {
    this.id,
    this.parentId,
    this.initialValues = const {},
  });

  final String entityKey;
  final String? id;
  final String? parentId;
  final Map<String, String> initialValues;

  @override
  Map<String, Object?> toJson() => {
    ...super.toJson(),
    'entityKey': entityKey,
    'id': id,
    'parentId': parentId,
    'initialValues': initialValues,
  };
}

/// ファイルの項目(`FieldKind.file`)の出し入れ。実体はアプリが差し込む(PocketBase のファイル保存・OS のダイアログ)。
/// 差し込まれていないときは、使うと失敗の通知になる。
final entityFileTransferProvider = Provider<IEntityFileTransfer>(
  (ref) => const UnsupportedEntityFileTransfer(),
);

/// 実体の画面共通の文字列。言語は [localeProvider] に従う。
///
/// 基準言語以外は遅延読み込みのため、読み込みが終わるまでは基準言語(日本語)を返す。
final entityScreenStringsProvider =
    NotifierProvider<EntityScreenStringsNotifier, EntityScreenStrings>(
      EntityScreenStringsNotifier.new,
    );

class EntityScreenStringsNotifier extends Notifier<EntityScreenStrings> {
  @override
  EntityScreenStrings build() {
    final languageCode = ref.watch(localeProvider).languageCode;
    final locale =
        EntityScreenLocale.values
            .where((l) => l.languageCode == languageCode)
            .firstOrNull ??
        EntityScreenLocale.ja;
    if (locale != EntityScreenLocale.ja) {
      locale.build().then((strings) {
        if (ref.mounted) state = strings;
      });
    }
    return EntityScreenLocale.ja.buildSync();
  }
}

/// 実体の定義から台帳・編集の画面を提供する機能の土台。
///
/// 継承する側(各機能のモジュール)は、実体の定義([definitions])、サンプル([seeds])、
/// 表示名([labelsOf])を渡すだけで、ルート・遷移先の変換・登録簿への登録が済む。
/// 取得元を GraphQL 版にするときは [repositories] を差し替える。
///
/// パス: 台帳 `/e/<キー>`、新規 `/e/<キー>/new`、編集 `/e/<キー>/<id>`
/// (子の台帳の新規は `?parent=<親のid>`。子の台帳に一覧のパスは無い)。
///
/// パターン: Template Method(画面の流れは土台、実体の中身は継承側が差し込む)
/// 実体の定義を持つモジュール。束ねるモジュール(例: 共有マスタ)も、中の定義を返せる(評価・検査が読む)。
abstract interface class EntityDefinitionSource {
  List<EntityDefinition> get definitions;
}

abstract class EntityFeatureModule
    implements FeatureModule, MenuContributor, EntityDefinitionSource {
  const EntityFeatureModule();

  /// この機能の全実体の定義(子の台帳を含む)。
  @override
  List<EntityDefinition> get definitions;

  /// 実体キー → サンプルの行。
  Map<String, List<EntityRecord>> get seeds => const {};

  /// 表示名。言語ごとの文字列は [ref] から読む。
  EntityLabels labelsOf(WidgetRef ref);

  /// 台帳の見出し。絞り込み([filter])ごとに変えたいときに差し替える。null は実体の名称。
  String? listTitle(
    WidgetRef ref,
    String entityKey,
    Map<String, String> filter,
  ) => null;

  /// 台帳の列に出さない項目(絞り込み([filter])で意味が一定になる項目など)。編集画面には出る。
  Set<String> listHiddenFields(
    WidgetRef ref,
    String entityKey,
    Map<String, String> filter,
  ) => const {};

  /// 選択の別名(別名のキー → 台帳と絞り込み)。同じ実体を役割ごとの選択画面として開くときに使う
  /// (例: 利害関係者のうち `is_supplier: はい` を `supplier` の選択とする)。
  Map<String, PickAlias> get pickAliases => const {};

  /// 編集画面の下に出す、専用の部分(例: 承認パターンの承認の段)。null は何も出さない。
  Widget? editSection(BuildContext context, WidgetRef ref, String entityKey, String id) => null;

  /// 選択画面の見出し。[key] は選択に使ったキー(別名を含む)。null は「<実体の名称>の選択」。
  String? pickTitle(WidgetRef ref, String key) => null;

  /// ツリーの台帳の親の付け替え(ドラッグ&ドロップ)を受けるハンドラ。null なら付け替えを有効にしない。
  /// 更新と検証(循環・権限)は、継承する側が実装する。
  Future<void> Function(EntityRecord item, EntityRecord? newParent)?
  reparentHandler(WidgetRef ref, String entityKey) => null;

  /// 台帳の「新規」で開く先。null は、実体の編集画面(新規)。専用の登録の画面があるとき(例: 監査の計画 = 監査計画の登録)に差し替える。
  /// 機能同士は、遷移先の型(契約)だけで結ぶ。
  PageDestination<Object?>? createDestination(WidgetRef ref, String entityKey, Map<String, String> filter) => null;

  /// 台帳(`/e/<キー>`)の画面を、専用の画面に差し替える(絞り込みの無いときだけ)。null は、実体の定義から作る台帳。
  /// 例: 会社情報(`company`)は、表ではなく、概要の画面を出す。画面の中で [entityScope] を使える。
  Widget? customListPage(WidgetRef ref, String key) => null;

  /// 台帳を編集できるか(既定は編集できる)。false のときは閲覧だけ(編集の切り替えを出さない)。例: 為替レートは管理者だけ。
  bool listCanEdit(WidgetRef ref, String key) => true;

  /// 台帳の見出しの右に出す専用の操作(例: 為替レートの「自動取得」)。既定は無し。[reload] で台帳を読み込み直す。
  List<Widget> listHeaderActions(WidgetRef ref, String key, BuildContext context, VoidCallback reload) => const [];

  /// 実体の画面が使う共通のもの(登録簿・表示名・文字列)。専用の画面([customListPage])が使う。
  EntityScope entityScope(WidgetRef ref) => _scope(ref);

  /// トップメニューのグループの識別子。空のときはメニューに出さない。
  String get menuGroupId => '';

  /// トップメニューのグループの表示名(言語ごと)。
  String menuGroupLabel(WidgetRef ref) => '';

  @override
  List<MenuEntry> menuEntries(WidgetRef ref) {
    if (menuGroupId.isEmpty) return const [];
    final labels = labelsOf(ref);
    final group = menuGroupLabel(ref);
    return [
      for (final key in entityKeys)
        MenuEntry(
          groupId: _menuGroupOf(key),
          groupLabel: _menuGroupOf(key) == menuGroupId
              ? group
              : menuGroupLabelFor(ref, _menuGroupOf(key)),
          label: labels.entity(key),
          destination: EntityListDestination(key),
        ),
    ];
  }

  String _menuGroupOf(String key) =>
      definitions.where((d) => d.key == key).firstOrNull?.nest?.menuGroup ??
      menuGroupId;

  /// 別のグループ(表の中の表の [NestedList.menuGroup])の表示名。機能が言語ごとの文字列で返す。
  String menuGroupLabelFor(WidgetRef ref, String groupId) => groupId;

  /// 独立した台帳のページを持つ子の台帳のキー(メニューには出さない。親の概要などから開く)。
  List<String> get standaloneChildKeys => [
    for (final d in definitions)
      if (d.isChild && !d.inlineInOwner) d.key,
  ];

  /// 台帳から開ける実体のキー(子の台帳を除く。表の中の表で出す子の台帳は含む)。
  List<String> get entityKeys => [
    for (final d in definitions)
      if (d.inMenu &&
          (!d.isChild || d.nest != null) &&
          !(d.nest?.replacesParent ?? false))
        d.key,
  ];

  /// 取得元。既定はサンプルのメモリ実装。
  List<IEntityRepository> repositories() => [
    for (final d in definitions) InMemoryEntityRepository(d, seeds[d.key]),
  ];

  /// 登録簿へ、この機能の実体を登録した後に行う追加の登録(参照先の選択肢など)。
  void registerLookups(EntityCatalog catalog, Ref ref) {}

  /// 他の機能の実体の台帳に足す行の操作(実体のキー → 操作)。この機能がアプリに入っているときだけ、相手の台帳に操作が出る
  /// (例: 返品の機能が、受注明細の「返品」を足す。相手の機能は、この機能を知らない)。
  Map<String, List<RowAction>> get rowActionContributions => const {};

  static const _filterPrefix = 'f.';
  static const _initialPrefix = 'd.';

  static String listPath(
    String entityKey, {
    Map<String, String> filter = const {},
  }) => Uri(
    path: '/e/$entityKey',
    queryParameters: filter.isEmpty
        ? null
        : {for (final e in filter.entries) '$_filterPrefix${e.key}': e.value},
  ).toString();
  static String newPath(
    String entityKey, {
    String? parentId,
    Map<String, String> initialValues = const {},
  }) {
    final query = {
      'parent': ?parentId,
      for (final e in initialValues.entries) '$_initialPrefix${e.key}': e.value,
    };
    return Uri(
      path: '/e/$entityKey/new',
      queryParameters: query.isEmpty ? null : query,
    ).toString();
  }

  static Map<String, String> _withPrefix(Uri uri, String prefix) => {
    for (final e in uri.queryParameters.entries)
      if (e.key.startsWith(prefix)) e.key.substring(prefix.length): e.value,
  };
  static String editPath(String entityKey, String id) => '/e/$entityKey/$id';
  static String pickPath(
    String entityKey, {
    Map<String, String> filter = const {},
    String? alias,
  }) {
    final query = {
      for (final e in filter.entries) '$_filterPrefix${e.key}': e.value,
      'as': ?alias,
    };
    return Uri(
      path: '/e/$entityKey/pick',
      queryParameters: query.isEmpty ? null : query,
    ).toString();
  }

  @override
  List<RouteBase> get routes => [
    for (final d in definitions)
      // 親の編集の下に並べない子の台帳(inlineInOwner が false)は、独立した台帳のページを持つ
      if (!d.isChild || !d.inlineInOwner)
        GoRoute(
          path: listPath(d.key),
          builder: (context, state) {
            final filter = _withPrefix(state.uri, _filterPrefix);
            final nested = _nestedReplacing(d.key, filter);
            return nested != null
                ? Consumer(
                    builder: (context, ref, _) => _nested(
                      nested,
                      parentKey: d.key,
                      parentHidden: listHiddenFields(ref, d.key, filter),
                    ),
                  )
                : _list(d.key, filter);
          },
          routes: [
            // ':id' より先に置く('new'・'pick' が id として解釈されないように)
            GoRoute(
              path: 'pick',
              builder: (context, state) => _pick(
                d.key,
                _withPrefix(state.uri, _filterPrefix),
                state.uri.queryParameters['as'],
              ),
            ),
            GoRoute(
              path: 'new',
              builder: (context, state) => _edit(
                d.key,
                null,
                state.uri.queryParameters['parent'],
                _withPrefix(state.uri, _initialPrefix),
              ),
            ),
            GoRoute(
              path: ':id',
              builder: (context, state) =>
                  _edit(d.key, state.pathParameters['id'], null),
            ),
          ],
        )
      else ...[
        if (d.nest != null)
          GoRoute(
            path: listPath(d.key),
            builder: (context, state) => _nested(d.key),
          ),
        GoRoute(
          path: newPath(d.key),
          builder: (context, state) =>
              _edit(d.key, null, state.uri.queryParameters['parent']),
        ),
        GoRoute(
          path: '/e/${d.key}/:id',
          builder: (context, state) =>
              _edit(d.key, state.pathParameters['id'], null),
        ),
      ],
  ];

  @override
  String? locationOf(PageDestination<Object?> destination) =>
      switch (destination) {
        EntityListDestination(:final entityKey, :final filter)
            when entityKeys.contains(entityKey) ||
                standaloneChildKeys.contains(entityKey) =>
          listPath(entityKey, filter: filter),
        EntityPickerDestination(:final entityKey, :final filter)
            when pickAliases.containsKey(entityKey) =>
          pickPath(
            pickAliases[entityKey]!.entityKey,
            filter: {...pickAliases[entityKey]!.filter, ...filter},
            alias: entityKey,
          ),
        EntityPickerDestination(:final entityKey, :final filter)
            when definitions.any((d) => d.key == entityKey && (!d.isChild || !d.inlineInOwner)) =>
          pickPath(entityKey, filter: filter),
        EntityEditDestination(
          :final entityKey,
          :final id,
          :final parentId,
          :final initialValues,
        )
            when definitions.any((d) => d.key == entityKey) =>
          id == null
              ? newPath(
                  entityKey,
                  parentId: parentId,
                  initialValues: initialValues,
                )
              : editPath(entityKey, id),
        _ => null,
      };

  @override
  void registerHandlers(CommandHandlerRegistry registry, Ref ref) {
    final catalog = ref.read(entityCatalogProvider);
    for (final repository in repositories()) {
      catalog.register(repository);
    }
    // アプリが差し替えた取得元(GraphQL 版)。この機能の実体だけを、サンプルの代わりに登録する
    final keys = {for (final d in definitions) d.key};
    for (final override in ref.read(entityRepositoryOverridesProvider)) {
      if (keys.contains(override.definition.key)) catalog.register(override);
    }
    registerLookups(catalog, ref);
    for (final e in rowActionContributions.entries) {
      catalog.contributeRowActions(e.key, e.value);
    }
    // 照会のタブ(閲覧のみの台帳を、メニューのグループごとにまとめた画面)の中身の元
    final sources = ref.read(inquiryTabSourcesProvider);
    for (final d in definitions) {
      if (d.isChild && d.inlineInOwner) continue;
      sources[d.key] = InquiryTabSource(
        build: () => _list(d.key, const {}),
        label: (ref) => labelsOf(ref).entity(d.key),
      );
    }
  }

  Widget _list(String key, Map<String, String> filter) => Consumer(
    builder: (context, ref, _) {
      final bus = ref.read(commandBusProvider);
      final custom = filter.isEmpty ? customListPage(ref, key) : null;
      if (custom != null) return custom;
      return EntityListPage(
        // 絞り込みが変わったら(顧客台帳 ↔ 外部供給者台帳)画面を作り直す
        key: ValueKey('$key?$filter'),
        entityKey: key,
        scope: _scope(ref),
        filter: filter,
        title: listTitle(ref, key, filter),
        hiddenFields: listHiddenFields(ref, key, filter),
        showCreate: !definitions.any((d) => d.key == key && (d.viewOnly || d.fixedRows)),
        twoModes: true,
        onReparent: reparentHandler(ref, key),
        headerActions: (context, reload) => [
          ...listHeaderActions(ref, key, context, reload),
          if (ref.read(entityReportEnabledProvider)) ...[
            _reportButton(ref, key, filter),
            _printButton(ref, key, filter),
          ],
        ],
        canEdit: listCanEdit(ref, key),
        onOpen: (r) => bus.execute(EntityEditDestination(key, id: r.id)),
        onCreate: () async {
          final custom = createDestination(ref, key, filter);
          if (custom != null) {
            await bus.execute(custom);
            return;
          }
          // 親の編集画面の外から開く子の台帳(親が 1 件だけ。例: 会社の提供・役職)は、親を自動で入れる
          final owner = definitions
              .where((d) => d.key == key)
              .firstOrNull
              ?.owner;
          String? parentId;
          if (owner != null) {
            final owners = await _scope(
              ref,
            ).catalog.repository(owner)?.find(take: 2);
            if (owners != null && owners.length == 1) {
              parentId = owners.first.id;
            }
          }
          await bus.execute(
            EntityEditDestination(
              key,
              parentId: parentId,
              initialValues: filter,
            ),
          );
        },
        // 行への操作(台帳の上部のメニューで、選んだ行に対して選ぶ): 別の実体の新規登録を、行の値を初期値にして開く
        // (開く先は別の機能でもよい)。機能が処理する操作([handleRowAction])は、そちらを使う
        onAction: (action, r) async {
          // 行の操作「レコード帳票」は、どの台帳でも同じ(選んだ 1 件 + 子)
          if (action.key == recordReportActionKey) {
            await openRecordReport(ref, key, r);
            return;
          }
          if (await handleRowAction(ref, action, r)) return;
          await bus.execute(
            EntityEditDestination(
              action.target,
              initialValues: action.initialValuesOf(r),
            ),
          );
        },
      );
    },
  );

  /// 行への操作を、機能が処理する(処理したら true)。既定は処理しない(実体の新規登録の画面を開く)。
  ///
  /// 実体の画面ではなく、別の機能の画面などへ進む操作(`RowAction.target` が空)で、上書きする。
  /// 機能同士は、契約(`xxx_api.dart`)の遷移先を CommandBus で開く。
  Future<bool> handleRowAction(
    WidgetRef ref,
    RowAction action,
    EntityRecord record,
  ) async => false;

  /// 親 [parentKey] の台帳を「表の中の表」にする子の実体のキー(無ければ null)。
  /// 親の台帳の絞り込み [filter] が、子の親の絞り込み([NestedList.where])を満たすものだけ。
  /// 絞り込みを持つ子(顧客台帳・外部供給者台帳の担当者など)は、その絞り込みで開いたときだけ選ばれる。
  String? _nestedReplacing(String parentKey, [Map<String, String> filter = const {}]) => definitions
      .where(
        (d) =>
            d.nest != null &&
            d.nest!.replacesParent &&
            d.nest!.parent == parentKey &&
            d.nest!.where.entries.every((e) => filter[e.key] == e.value),
      )
      .firstOrNull
      ?.key;

  /// 表の中の表の画面(親の表の各行に、子の表を入れる)。[parentKey] を渡すと、親の台帳として開く。
  Widget _nested(String key, {String? parentKey, Set<String> parentHidden = const {}}) => Consumer(
    builder: (context, ref, _) {
      final bus = ref.read(commandBusProvider);
      final scope = _scope(ref);
      return EntityNestedPage(
        entityKey: key,
        scope: scope,
        parentHiddenFields: parentHidden,
        title: parentKey == null ? null : scope.labels.entity(parentKey),
        onNewParent: parentKey == null
            ? null
            : () => bus.execute(EntityEditDestination(parentKey)),
        onEditParent: parentKey == null
            ? null
            : (p) => bus.execute(EntityEditDestination(parentKey, id: p.id)),
        onAdd: (parentId) =>
            bus.execute(EntityEditDestination(key, parentId: parentId)),
        // 子の行への操作(編集モードで子の行を選び、上部の「操作」から選ぶ。台帳の行の操作と同じ処理)
        onAction: (action, child) async {
          if (action.key == recordReportActionKey) {
            await openRecordReport(ref, key, child);
            return;
          }
          if (await handleRowAction(ref, action, child)) return;
          await bus.execute(
            EntityEditDestination(
              action.target,
              initialValues: action.initialValuesOf(child),
            ),
          );
        },
        onEdit: (child) => bus.execute(
          EntityEditDestination(key, id: child.id, parentId: child.parentId),
        ),
      );
    },
  );

  /// 選択画面。台帳の行を選ぶと、その id を返して閉じる。
  Widget _pick(String key, Map<String, String> filter, String? alias) =>
      Consumer(
        builder: (context, ref, _) {
          final scope = _scope(ref);
          final asKey = alias ?? key;
          return EntityListPage(
            key: ValueKey('pick:$key?$filter'),
            entityKey: key,
            scope: scope,
            filter: filter,
            title:
                pickTitle(ref, asKey) ??
                scope.strings.pickTitle(name: scope.labels.entity(asKey)),
            showCreate: false,
            onOpen: (r) async {
              final repository = scope.catalog.repository(key);
              final label = repository == null
                  ? r.id
                  : await scope.catalog.labelOf(repository.definition, r);
              Navigator.of(
                context,
              ).pop(Selection(entityKey: asKey, id: r.id, label: label));
            },
            onCreate: () async {},
          );
        },
      );

  Widget _edit(
    String key,
    String? id,
    String? parentId, [
    Map<String, String> initialValues = const {},
  ]) => Consumer(
    builder: (context, ref, _) {
      final bus = ref.read(commandBusProvider);
      // 新規のときは、アプリが決める初期値(標準の通貨など)を下敷きにする。遷移先が渡した値が優先
      var initial = initialValues;
      if (id == null) {
        final defaults = ref.watch(entityNewDefaultsProvider(key));
        if (defaults.isLoading) return const SizedBox.shrink();
        initial = {...?defaults.value, ...initialValues};
      }
      return EntityEditPage(
        entityKey: key,
        id: id,
        parentId: parentId,
        initialValues: initial,
        onPick: (entityKey, filter) async => (await bus.execute(
          EntityPickerDestination(entityKey, filter: filter),
        ))?.id,
        scope: _scope(ref),
        onOpenChild: (childKey, childId, ownerId) => bus.execute(
          EntityEditDestination(childKey, id: childId, parentId: ownerId),
        ),
        sectionBuilder: (context, entityKey, id) => editSection(context, ref, entityKey, id),
        onOpenRelated: (entityKey, id, initialValues) => bus.execute(
          EntityEditDestination(entityKey, id: id, initialValues: initialValues),
        ),
      );
    },
  );

  /// 台帳の見出しの「帳票」ボタン。いま見ている台帳(列・表示名・絞り込み)を帳票の要求にして、帳票の出力の画面へ進む。
  /// 帳票の出力の機能は、アクセスパス(`/e/<実体のキー>`)のレポートマスタ(標準 + 使えるレポート)を使う。
  Widget _reportButton(WidgetRef ref, String key, Map<String, String> filter) {
    final ja = ref.watch(localeProvider).languageCode == 'ja';
    return OutlinedButton.icon(
      key: const ValueKey('entityReport'),
      icon: const Icon(Icons.description_outlined, size: 18),
      label: Text(ja ? 'プレビュー' : 'Preview'),
      onPressed: () async {
        final request = _reportRequest(ref, key, filter);
        if (request == null) return;
        ref.read(entityReportRequestsProvider.notifier).put(request);
        await ref.read(commandBusProvider).execute(
          ScreenFeatureDestination('report', query: {'path': request.accessPath}),
        );
      },
    );
  }

  /// 台帳の見出しの「印刷」ボタン。いま見ている台帳の標準の帳票を、画面を開いてすぐ印刷ダイアログで出す
  /// (プレビューで中身を確かめたいときは「帳票」ボタン)。
  Widget _printButton(WidgetRef ref, String key, Map<String, String> filter) {
    final ja = ref.watch(localeProvider).languageCode == 'ja';
    return OutlinedButton.icon(
      key: const ValueKey('entityPrint'),
      icon: const Icon(Icons.print_outlined, size: 18),
      label: Text(ja ? '印刷' : 'Print'),
      onPressed: () async {
        final request = _reportRequest(ref, key, filter);
        if (request == null) return;
        ref.read(entityReportRequestsProvider.notifier).put(request);
        await ref.read(commandBusProvider).execute(
          ScreenFeatureDestination('report', query: {'path': request.accessPath, 'action': 'print'}),
        );
      },
    );
  }

  /// 帳票の表に出す項目(複数行・ファイル・条件は、リストの表に向かないため出さない。レコードレポートの見出しは複数行も出す)。
  static List<FieldDefinition> _reportFields(EntityDefinition definition, {required bool record}) => [
    for (final f in definition.fields)
      if (f.kind != FieldKind.file && f.kind != FieldKind.condition && (record || f.kind != FieldKind.multiline)) f,
  ];

  /// 台帳の行を、帳票の表示値の行にする(参照は参照先の表示名・真偽は はい/いいえ)。
  static Future<List<Map<String, Object?>>> _reportRows(
    EntityCatalog catalog,
    List<FieldDefinition> fields,
    List<EntityRecord> records,
  ) async {
    final options = <String, Map<String, String>>{};
    for (final f in fields) {
      if (f.kind != FieldKind.reference || f.reference == null) continue;
      options[f.key] = {for (final o in await catalog.options(f.reference!)) o.id: o.label};
    }
    return [
      for (final r in records)
        {
          for (final f in fields)
            f.key: switch (f.kind) {
              FieldKind.reference => options[f.key]?[r.valueOf(f.key)] ?? r.valueOf(f.key),
              FieldKind.flag => r.valueOf(f.key) == flagOn ? 'はい' : 'いいえ',
              _ => r.valueOf(f.key),
            },
        },
    ];
  }

  static List<EntityReportColumn> _reportColumns(EntityLabels labels, String key, List<FieldDefinition> fields) => [
    for (final f in fields) EntityReportColumn(key: f.key, label: labels.field(key, f.key), numeric: f.kind == FieldKind.number),
  ];

  /// 台帳の一覧(リストレポート)の要求。
  EntityReportRequest? _reportRequest(WidgetRef ref, String key, Map<String, String> filter) {
    // 取得元(GraphQL 版)の定義を優先する(取得元だけが足した読み取り専用の項目。例: スキップの警告)
    final catalog = ref.read(entityCatalogProvider);
    final definition = catalog.repository(key)?.definition ?? definitions.where((d) => d.key == key).firstOrNull;
    if (definition == null) return null;
    final labels = labelsOf(ref);
    final fields = _reportFields(definition, record: false);
    return EntityReportRequest(
      accessPath: '/e/$key',
      title: labels.entity(key),
      columns: _reportColumns(labels, key, fields),
      loadRows: () async {
        final repository = catalog.repository(key);
        if (repository == null) return const [];
        final records = await repository.find(take: 100000);
        return _reportRows(catalog, fields, [
          for (final r in records)
            if (filter.entries.every((e) => r.valueOf(e.key) == e.value)) r,
        ]);
      },
    );
  }

  /// 選んだ 1 件(レコードレポート。所有する子の台帳・明細を含む)の要求。
  EntityReportRequest? _recordReportRequest(WidgetRef ref, String key, EntityRecord record) {
    // 取得元(GraphQL 版)の定義を優先する(取得元だけが足した読み取り専用の項目。例: スキップの警告)
    final catalog = ref.read(entityCatalogProvider);
    final definition = catalog.repository(key)?.definition ?? definitions.where((d) => d.key == key).firstOrNull;
    if (definition == null) return null;
    final labels = labelsOf(ref);
    final fields = _reportFields(definition, record: true);
    final children = <EntityReportChild>[];
    for (final child in catalog.childrenOf(key)) {
      final childFields = _reportFields(child, record: false);
      children.add(
        EntityReportChild(
          key: child.key,
          title: labels.entity(child.key),
          columns: _reportColumns(labels, child.key, childFields),
          loadRows: () async {
            final repository = catalog.repository(child.key);
            if (repository == null) return const [];
            return _reportRows(catalog, childFields, await repository.findByParent(record.id));
          },
        ),
      );
    }
    return EntityReportRequest(
      accessPath: '/e/$key',
      title: labels.entity(key),
      record: true,
      columns: _reportColumns(labels, key, fields),
      loadRows: () => _reportRows(catalog, fields, [record]),
      children: children,
    );
  }

  /// 選んだ 1 件のレコードレポートを開く(行の操作から呼ぶ)。見出しは 1 件の項目、表は所有する子の台帳・明細。
  /// アクセスパスは台帳と同じ(`/e/<実体のキー>`)。レポートマスタは、このアクセスパスの、レコードレポートの標準 >
  /// 同梱の標準を使う。
  Future<void> openRecordReport(WidgetRef ref, String key, EntityRecord record) async {
    final request = _recordReportRequest(ref, key, record);
    if (request == null) return;
    ref.read(entityReportRequestsProvider.notifier).put(request);
    await ref.read(commandBusProvider).execute(
      ScreenFeatureDestination('report', query: {'path': request.accessPath, 'kind': 'record'}),
    );
  }

  EntityScope _scope(WidgetRef ref) => EntityScope(
    catalog: ref.watch(entityCatalogProvider),
    labels: _RecordReportLabels(labelsOf(ref), ref.watch(localeProvider).languageCode == 'ja' ? 'レコード帳票' : 'Record report'),
    strings: ref.watch(entityScreenStringsProvider),
    fileTransfer: ref.watch(entityFileTransferProvider),
    groupLabel: menuGroupLabel(ref),
    money: ref.watch(moneyFormatProvider),
    languageCode: ref.watch(localeProvider).languageCode,
    columnLayouts: ref.watch(columnLayoutStoreProvider),
  );
}

/// 行の操作「レコード帳票」([recordReportActionKey])の名前を足す(Decorator)。機能ごとの表示名には持たせない。
class _RecordReportLabels implements EntityLabels {
  const _RecordReportLabels(this.base, this.recordReport);

  final EntityLabels base;
  final String recordReport;

  @override
  String entity(String entityKey) => base.entity(entityKey);

  @override
  String field(String entityKey, String fieldKey) =>
      fieldKey == recordReportActionKey ? recordReport : base.field(entityKey, fieldKey);

  @override
  String reverse(String entityKey, String reverseEntityKey) => base.reverse(entityKey, reverseEntityKey);
}
