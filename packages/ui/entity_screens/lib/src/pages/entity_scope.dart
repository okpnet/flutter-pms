import 'package:flutter/material.dart';
import '../condition.dart';
import 'package:flgtable_lib/flgtable_lib.dart';

import '../catalog.dart';
import '../column_layout_store.dart';
import '../definition.dart';
import '../file_transfer.dart';
import '../i18n/strings.g.dart';
import '../money_format.dart';
import '../record.dart';
import '../updater.dart';

/// 実体の画面が共通で使うもの(登録簿・表示名・共通の文字列)。
class EntityScope {
  const EntityScope({
    required this.catalog,
    required this.labels,
    required this.strings,
    this.fileTransfer = const UnsupportedEntityFileTransfer(),
    this.groupLabel = '',
    this.money = MoneyFormat.standard,
    this.languageCode = 'ja',
    this.columnLayouts,
  });

  final EntityCatalog catalog;
  final EntityLabels labels;
  final EntityScreenStrings strings;

  /// ファイルの項目([FieldKind.file])の出し入れ。
  final IEntityFileTransfer fileTransfer;

  /// 画面の見出しの上に出す、メニューのグループの名前(例: 会社情報)。空のときは出さない。
  final String groupLabel;

  /// 金額(`FieldDefinition.money`)の通貨の表示と、表示の言語。
  final MoneyFormat money;
  final String languageCode;

  /// 台帳の列の幅・非表示の保存先。null のときは、利用者が列を変えられない。
  final IColumnLayoutStore? columnLayouts;

  /// 見出しの右の「○ 時点」(今日の日付)。
  String get asOfText {
    final n = DateTime.now();
    String two(int v) => v.toString().padLeft(2, '0');
    return strings.asOf(date: '${n.year}-${two(n.month)}-${two(n.day)}');
  }

  /// [file] をダウンロードして保存する。成功・失敗は画面下の通知で知らせる(例外は外へ出さない)。
  Future<void> downloadFile(BuildContext context, EntityFile file) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      final saved = await fileTransfer.download(file);
      if (saved) {
        messenger?.showSnackBar(
          SnackBar(content: Text(strings.file.downloaded)),
        );
      }
    } catch (_) {
      messenger?.showSnackBar(
        SnackBar(content: Text(strings.file.downloadFailed)),
      );
    }
  }
}

/// 参照項目の id → 表示名。項目のキーごとに持つ。
typedef ReferenceNames = Map<String, Map<String, String>>;

/// 定義の参照項目について、参照先の選択肢を読み込む。
Future<Map<String, List<EntityOption>>> loadReferenceOptions(
  EntityCatalog catalog,
  EntityDefinition definition,
) async => {
  for (final f in definition.fields)
    if (f.kind == FieldKind.reference)
      f.key: await catalog.options(f.reference!),
};

ReferenceNames namesOf(Map<String, List<EntityOption>> options) => {
  for (final e in options.entries)
    e.key: {for (final o in e.value) o.id: o.label},
};

/// 選択肢に無い参照の id(参照先の取得元が全件を返さない実体。例: 親ごとにしか読めない作業指示)の表示名を、
/// 参照先の 1 件([EntityCatalog.recordOf])から足す。引けない id は足さない(画面は値のまま出す)。
Future<ReferenceNames> namesWithMissing(
  EntityCatalog catalog,
  EntityDefinition definition,
  Map<String, List<EntityOption>> options,
  Iterable<EntityRecord> rows,
) async {
  final names = namesOf(options);
  for (final f in definition.fields) {
    if (f.kind != FieldKind.reference) continue;
    final known = names[f.key] ??= {};
    final target = catalog.definition(f.reference!);
    if (target == null) continue;
    final ids = {
      for (final r in rows)
        if (r.valueOf(f.key).isNotEmpty && !known.containsKey(r.valueOf(f.key)))
          r.valueOf(f.key),
    };
    for (final id in ids) {
      final record = await catalog.recordOf(f.reference!, id);
      if (record == null) continue;
      known[id] = await catalog.labelOf(target, record);
    }
  }
  return names;
}

/// 台帳の列。参照は表示名、それ以外は値のまま。
List<ColumnDefinition<EntityRecord>> columnsOf(
  EntityDefinition definition,
  EntityLabels labels,
  ReferenceNames names, {
  String yes = 'はい',
  String no = 'いいえ',
  Future<void> Function(EntityFile file)? onDownload,
  MoneyFormat money = MoneyFormat.standard,
  String languageCode = 'ja',
  String provisionalMark = '(仮)',
  String? updateAtLabel,
  String? updaterLabel,
}) => [
  for (final f in definition.fields)
    if (f.inList)
      ColumnDefinition<EntityRecord>(
        key: f.key,
        label: labels.field(definition.key, f.key),
        readOnly: f.readOnly,
        textAlign: f.kind == FieldKind.flag || f.isYesNoChoice
            ? TextAlign.center
            : null,
        type: switch (f.kind) {
          FieldKind.number => ColumnType.number,
          FieldKind.date => ColumnType.time,
          _ => ColumnType.string,
        },
        // ファイルの列は、ファイル名を押すとダウンロードする(並べ替え・絞り込みはファイル名)
        // 金額の列は、並べ替え・絞り込みは数値のまま、表示だけ通貨の単位つき(右揃え)
        renderer: f.money && f.kind == FieldKind.number
            ? BuilderCellRenderer<EntityRecord>(
                (context, cell) => Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    '${money.format(cell.item.valueOf(f.key), languageCode: languageCode, symbol: f.currencyKey == null ? null : cell.item.valueOf(f.currencyKey!))}'
                    '${f.provisionalKey != null && cell.item.valueOf(f.provisionalKey!) == flagOn ? provisionalMark : ''}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
            : f.kind == FieldKind.file && onDownload != null
            ? BuilderCellRenderer<EntityRecord>((context, cell) {
                final file = EntityFile.tryParse(cell.item.valueOf(f.key));
                if (file == null) return const SizedBox.shrink();
                return TextButton(
                  key: ValueKey('file:${f.key}:${cell.item.id}'),
                  onPressed: () => onDownload(file),
                  child: Text(file.label, overflow: TextOverflow.ellipsis),
                );
              })
            : null,
        getter: (r) {
          final value = r.valueOf(f.key);
          if (f.kind == FieldKind.file) {
            return EntityFile.tryParse(value)?.label ?? '';
          }
          // 別の真偽(トグル)がオンで無効になっている項目は、定義した文言(f_<キー>__off)を出す
          final off = definition.fields.any(
            (o) =>
                o.kind == FieldKind.flag &&
                o.disables == f.key &&
                r.valueOf(o.key) == flagOn,
          );
          if (off) {
            final text = labels.field(definition.key, '${f.key}__off');
            if (text != '${f.key}__off') return text;
          }
          if (f.kind == FieldKind.reference) {
            return names[f.key]?[value] ?? value;
          }
          // 真偽は、言語に依らない印(オン = ✓、オフ = 空)を中央に出す
          if (f.kind == FieldKind.flag) return value == flagOn ? '✓' : '';
          if (f.isYesNoChoice) return value == yesNoOn ? '✓' : '';
          if (f.kind == FieldKind.condition && value.isNotEmpty) {
            return ConditionValue.displayOf(value);
          }
          return value;
        },
      ),
  // 更新日時・更新者(取得元が値を入れた行に出る。編集・保存の対象ではない)
  if (updateAtLabel != null)
    ColumnDefinition<EntityRecord>(
      key: entityUpdateAtKey,
      label: updateAtLabel,
      readOnly: true,
      type: ColumnType.time,
      getter: (r) => r.valueOf(entityUpdateAtKey),
    ),
  if (updaterLabel != null)
    ColumnDefinition<EntityRecord>(
      key: entityUpdaterKey,
      label: updaterLabel,
      readOnly: true,
      getter: (r) => r.valueOf(entityUpdaterKey),
    ),
];
