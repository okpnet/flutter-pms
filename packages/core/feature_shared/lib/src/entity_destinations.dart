import 'package:baton_lib/baton_lib.dart';
import 'package:entity_screens/entity_screens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:selection_result/selection_result.dart';
import 'locale_provider.dart';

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
