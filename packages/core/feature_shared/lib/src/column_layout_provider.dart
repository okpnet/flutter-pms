import 'package:entity_screens/entity_screens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:settings_keeper/settings_keeper.dart';

/// 台帳の列の幅・非表示の保存先。アプリの設定の保存先(`settingsStorageProvider`)を使う。
final columnLayoutStoreProvider = Provider<IColumnLayoutStore>(
  (ref) => SettingsColumnLayoutStore(ref.watch(settingsKeeperProvider)),
);

/// [IColumnLayoutStore] を [SettingsKeeper](Memento)で実装する(Adapter)。
class SettingsColumnLayoutStore implements IColumnLayoutStore {
  SettingsColumnLayoutStore(this._keeper);

  final SettingsKeeper _keeper;

  @override
  Future<ColumnLayout> load(String entityKey) async {
    final o = _Layout(entityKey);
    await _keeper.restore(o);
    return o.layout;
  }

  @override
  Future<void> save(String entityKey, ColumnLayout layout) async {
    final o = _Layout(entityKey)..layout = layout;
    await _keeper.save(o);
  }
}

class _Layout implements SettingsOriginator {
  _Layout(this.entityKey);

  final String entityKey;
  ColumnLayout layout = const ColumnLayout();

  @override
  String get settingsKey =>
      'column_layout.${entityKey.toLowerCase().replaceAll(RegExp(r'[^a-z0-9_.-]'), '_')}';

  @override
  SettingsMemento createMemento() => SettingsMemento(
    key: settingsKey,
    values: Map<String, Object?>.from(layout.toJson()),
  );

  @override
  void restoreFrom(SettingsMemento memento) =>
      layout = ColumnLayout.fromJson(memento.values);
}
