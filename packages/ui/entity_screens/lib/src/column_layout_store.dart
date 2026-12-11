import 'package:flgtable_lib/flgtable_lib.dart' show ColumnLayout;

/// 台帳の列の幅・非表示を、実体のキーごとに保存・復元する窓口。
///
/// 保存先は知らない(アプリの設定の保存先を使う実装は `feature_shared`)。
/// GoFパターン: Strategy(保存先の差し替え)。
abstract interface class IColumnLayoutStore {
  /// 保存してあるものを返す。無い・読めないときは空の [ColumnLayout]。
  Future<ColumnLayout> load(String entityKey);

  /// 保存する(失敗は例外にしない)。
  Future<void> save(String entityKey, ColumnLayout layout);
}

/// メモリだけに持つ実装(テスト・保存先が無いとき)。
class InMemoryColumnLayoutStore implements IColumnLayoutStore {
  final Map<String, ColumnLayout> _layouts = {};

  @override
  Future<ColumnLayout> load(String entityKey) async =>
      _layouts[entityKey] ?? const ColumnLayout();

  @override
  Future<void> save(String entityKey, ColumnLayout layout) async =>
      _layouts[entityKey] = layout;
}
