import 'package:loadux_lib/loadux_lib.dart';
import 'condition_editor.dart';
import 'package:app_shell/app_shell.dart';
import 'package:flgtable_lib/flgtable_lib.dart';
import 'package:flutter/material.dart';
import 'package:view_responsiveness/constants/media_break_point.dart';

import '../condition.dart';
import '../definition.dart';
import '../file_transfer.dart';
import '../i18n/strings.g.dart';
import '../record.dart';
import '../repository.dart';
import '../row_action_contributed_repository.dart';
import 'entity_scope.dart';
import 'load_failure_log.dart';

/// 実体の編集(編集構造)。[id] が null のときは新規登録。
///
/// 項目の種類ごとの入力部品、必須・形式の検証、ツリーの親の付け替え、
/// 所有する子の台帳(下に表示)、削除(使用中は不可)を持つ。
/// 子の編集への遷移は呼び出し側([onOpenChild])が行う。
class EntityEditPage extends StatefulWidget {
  const EntityEditPage({
    super.key,
    required this.entityKey,
    required this.scope,
    required this.onOpenChild,
    this.onPick,
    this.onOpenRelated,
    this.sectionBuilder,
    this.id,
    this.parentId,
    this.initialValues = const {},
  });

  final String entityKey;
  final EntityScope scope;

  /// 編集する1件の id。null は新規。
  final String? id;

  /// 子の台帳の新規登録のとき、所有する親の id。
  final String? parentId;

  /// 新規登録のときの初期値(項目のキー → 値)。台帳の絞り込みを引き継ぐ。
  final Map<String, String> initialValues;

  /// 参照先の台帳の画面を開いて1件を選び、その id を返す(取り消しは null)。
  /// [FieldDefinition.picker] の項目で使う。null のときは選択ボタンを無効にする。
  /// [filter] は、選ぶ台帳の項目の絞り込み([FieldDefinition.pickFilter] を、この画面の今の値で解いたもの)。
  final Future<String?> Function(
    String entityKey,
    Map<String, String> filter,
  )?
  onPick;

  /// 子の編集を開く。[id] が null なら新規(親は [ownerId])。
  final Future<void> Function(String childKey, String? id, String ownerId)
  onOpenChild;

  /// 関連する実体([ReverseList.editable])の編集を開く。[id] が null なら新規([initialValues] が初期値)。null のときは、関連する実体を開けない。
  final Future<void> Function(
    String entityKey,
    String? id,
    Map<String, String> initialValues,
  )?
  onOpenRelated;

  /// 編集画面の下(関連する一覧のあと)に出す、専用の部分。[id] はこの 1 件の id(新規のときは呼ばれない)。null を返すと何も出さない。
  final Widget? Function(BuildContext context, String entityKey, String id)?
  sectionBuilder;

  @override
  State<EntityEditPage> createState() => _EntityEditPageState();
}

class _EntityEditPageState extends State<EntityEditPage> {
  final Map<String, TextEditingController> _text = {};
  final Map<String, String> _chosen = {};

  // 警告の項目(取得元が [IEntityWarningSource] のとき)。入力の値が変わったときだけ引き直す
  String _warnKey = '';
  Future<Map<String, String>>? _warnFuture;
  String? _treeParent;

  /// 削除の確認などに出す表示名(名称を参照先から借りる実体は、参照先の表示を含む)。
  String _name = '';

  EntityDefinition? _definition;
  EntityRecord? _original;
  Map<String, List<EntityOption>> _options = {};

  /// 選択肢を絞る指定([FieldDefinition.optionFilters])がある参照の、絞った選択肢。
  final Map<String, List<EntityOption>> _filtered = {};

  /// 上限を参照先から取る数値([FieldDefinition.maxFrom])の、エラー表示用の上限。
  final Map<String, num> _limitShown = {};
  List<EntityOption> _parentOptions = [];

  bool _loading = true;
  bool _notFound = false;
  Object? _loadError;
  Map<String, EntityFieldError> _errors = {};
  String? _failure;

  EntityScope get _scope => widget.scope;
  bool get _isNew => widget.id == null;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in _text.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final repository = _scope.catalog.repository(widget.entityKey);
      if (repository == null) throw StateError('未登録の実体: ${widget.entityKey}');
      final definition = repository.definition;
      final options = await loadReferenceOptions(_scope.catalog, definition);
      final record = widget.id == null
          ? null
          : await repository.findById(widget.id!);
      final name = record == null
          ? ''
          : await _scope.catalog.labelOf(definition, record);
      var parentOptions = <EntityOption>[];
      if (definition.isTree) {
        parentOptions = [
          for (final r in await repository.find(take: 100000))
            if (r.id != widget.id)
              EntityOption(r.id, await _scope.catalog.labelOf(definition, r)),
        ];
      }
      if (!mounted) return;
      setState(() {
        _definition = definition;
        _options = options;
        _parentOptions = parentOptions;
        _original = record;
        _name = record == null ? '' : name;
        _notFound = widget.id != null && record == null;
        for (final f in definition.fields) {
          final value =
              record?.valueOf(f.key) ?? widget.initialValues[f.key] ?? '';
          if (f.kind == FieldKind.choice ||
              f.kind == FieldKind.reference ||
              f.kind == FieldKind.flag ||
              f.kind == FieldKind.file) {
            _chosen[f.key] = value;
          } else {
            _text[f.key] = TextEditingController(text: value);
          }
        }
        _treeParent = record?.parentId;
        _loading = false;
      });
      await _refilter();
    } catch (e, st) {
      if (mounted) {
        logLoadFailure(context, widget.entityKey, e, st);
        setState(() {
          _loadError = e;
          _loading = false;
        });
      }
    }
  }

  /// 選んだ参照の値の変更後に呼ぶ。排他の相手を空にし、選択肢の絞り込みを更新する。
  Future<void> _onReferenceChanged(FieldDefinition f, String value) async {
    setState(() {
      _chosen[f.key] = value;
      _errors = {..._errors}..remove(f.key);
      final other = f.exclusiveWith;
      if (value.isNotEmpty && other != null) _chosen[other] = '';
    });
    await _refilter();
  }

  /// [FieldDefinition.optionFilters] に従って、選択肢を絞り直す。選べなくなった値は空にする。
  Future<void> _refilter() async {
    final definition = _definition;
    if (definition == null) return;
    final next = <String, List<EntityOption>>{};
    for (final f in definition.fields) {
      if (f.optionFilters.isEmpty) continue;
      var any = false;
      final seen = <String>{};
      final matched = <EntityOption>[];
      for (final filter in f.optionFilters) {
        final value = await _sourceValue(
          definition,
          filter.source,
          filter.sourceField,
        );
        if (value == null) continue;
        any = true;
        for (final o in await _scope.catalog.optionsMatching(
          f.reference!,
          filter.targetField,
          value,
        )) {
          if (seen.add(o.id)) matched.add(o);
        }
      }
      if (any) next[f.key] = matched;
    }
    if (!mounted) return;
    setState(() {
      _filtered
        ..clear()
        ..addAll(next);
      for (final entry in next.entries) {
        final current = _chosen[entry.key] ?? '';
        if (current.isNotEmpty && !entry.value.any((o) => o.id == current)) {
          _chosen[entry.key] = '';
        }
      }
    });
  }

  /// 同じ画面の参照 [source] で選んだ 1 件の [field] の値。選ばれていない・見つからないときは null。
  Future<String?> _sourceValue(
    EntityDefinition definition,
    String source,
    String field,
  ) async {
    final id = _chosen[source] ?? '';
    var entity = definition.field(source)?.reference;
    if (id.isEmpty || entity == null) return null;
    var record = await _scope.catalog.recordOf(entity, id);
    // `parent.項目`: 所有する親をたどる
    var name = field;
    while (record != null && name.startsWith(OptionFilter.parentPrefix)) {
      name = name.substring(OptionFilter.parentPrefix.length);
      final owner = _scope.catalog.definition(entity!)?.owner;
      final parentId = record.parentId;
      if (owner == null || parentId == null) return null;
      entity = owner;
      record = await _scope.catalog.recordOf(owner, parentId);
    }
    return record?.valueOf(name);
  }

  /// 画面だけでできる検査(排他の参照にどちらも無い・上限を参照先から取る数値)。誤りがあれば返す。
  Future<Map<String, EntityFieldError>> _relationErrors(
    EntityDefinition definition,
  ) async {
    final errors = <String, EntityFieldError>{};
    _limitShown.clear();
    for (final f in definition.fields) {
      final other = f.exclusiveWith;
      if (other != null) {
        final mine = (_chosen[f.key] ?? '').isNotEmpty;
        final theirs = (_chosen[other] ?? '').isNotEmpty;
        if (!mine && !theirs) errors[f.key] = EntityFieldError.required;
        if (mine && theirs) errors[f.key] = EntityFieldError.bothSelected;
      }
      if (f.maxFrom.isEmpty) continue;
      final n = num.tryParse(_text[f.key]?.text.trim() ?? '');
      if (n == null) continue;
      num? limit;
      for (final m in f.maxFrom) {
        final v = num.tryParse(
          await _sourceValue(definition, m.source, m.field) ?? '',
        );
        if (v != null && (limit == null || v < limit)) limit = v;
      }
      if (limit != null && n > limit) {
        errors[f.key] = EntityFieldError.aboveMaximum;
        _limitShown[f.key] = limit;
      }
    }
    return errors;
  }

  Map<String, String> _currentValues(EntityDefinition definition) => {
    for (final f in definition.fields)
      f.key:
          (f.kind == FieldKind.choice ||
              f.kind == FieldKind.reference ||
              f.kind == FieldKind.flag ||
              f.kind == FieldKind.file)
          ? (f.isYesNoChoice
                ? (_chosen[f.key] ?? '').isEmpty
                      ? yesNoOff // チェックなし = いいえ
                      : _chosen[f.key]!
                : (_chosen[f.key] ?? ''))
          : (_text[f.key]?.text ?? ''),
  };

  Future<void> _save() async {
    final definition = _definition!;
    final repository = _scope.catalog.repository(widget.entityKey)!;
    final locked = await _lockedFlags(definition);
    if (locked.isNotEmpty) {
      setState(() {
        _errors = locked;
        _failure = null;
      });
      return;
    }
    final relation = await _relationErrors(definition);
    if (relation.isNotEmpty) {
      if (!mounted) return;
      setState(() {
        _errors = relation;
        _failure = null;
      });
      return;
    }
    if (definition.confirmSave && !await _confirmSave()) return;
    try {
      await repository.save(
        EntityRecord(
          id: widget.id ?? '',
          values: _currentValues(definition),
          parentId: definition.isTree
              ? (_treeParent == null || _treeParent!.isEmpty
                    ? null
                    : _treeParent)
              : (_original?.parentId ?? widget.parentId),
        ),
      );
    } on EntityValidationException catch (e) {
      // 入力の誤りは画面に出すだけ(ログには残さない)
      setState(() {
        _errors = e.errors;
        _failure = null;
      });
      return;
    } on EntityFailureException catch (e) {
      final f = _scope.strings.failure;
      setState(() {
        _failure = switch (e.kind) {
          EntityFailureKind.notFound => f.notFound,
          EntityFailureKind.notAllowed => f.notAllowed,
          EntityFailureKind.invalidInput => f.invalidInput,
          EntityFailureKind.noLocation => f.noLocation,
          EntityFailureKind.unavailable => f.unavailable,
        };
      });
      return;
    } catch (_) {
      setState(() => _failure = _scope.strings.saveFailed);
      return;
    }
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    Navigator.of(context).pop();
    if (definition.confirmSave) {
      messenger?.showSnackBar(
        SnackBar(content: Text(_scope.strings.confirmSave.done)),
      );
    }
  }

  /// 実行の確認(取り消せない操作)。実行するときだけ true。
  Future<bool> _confirmSave() async {
    final strings = _scope.strings;
    return showConfirmDialog(
      context,
      title: strings.confirmSave.title,
      message: strings.confirmSave.message,
      confirmLabel: strings.confirmSave.ok,
      cancelLabel: strings.cancel,
    );
  }

  /// 子が存在する間は外せない真偽([FieldDefinition.lockedBy])を、外そうとしていないか確かめる。
  Future<Map<String, EntityFieldError>> _lockedFlags(
    EntityDefinition definition,
  ) async {
    final id = widget.id;
    final errors = <String, EntityFieldError>{};
    if (id == null) return errors;
    for (final f in definition.fields) {
      final child = f.lockedBy;
      if (f.kind != FieldKind.flag || child == null) continue;
      final wasOn = _original?.valueOf(f.key) == flagOn;
      if (!wasOn || _chosen[f.key] == flagOn) continue;
      final repository = _scope.catalog.repository(child);
      if (repository != null &&
          (await repository.findByParent(id)).isNotEmpty) {
        errors[f.key] = EntityFieldError.lockedByChildren;
      }
    }
    return errors;
  }

  Future<void> _delete() async {
    final id = widget.id;
    if (id == null) return;
    final strings = _scope.strings;
    final name = _displayName();
    final ok = await showConfirmDialog(
      context,
      title: strings.confirmDelete.title,
      message: strings.confirmDelete.message(name: name),
      confirmLabel: strings.delete,
      cancelLabel: strings.cancel,
      destructive: true,
    );
    if (!ok) return;
    try {
      await _scope.catalog.delete(widget.entityKey, id);
    } on EntityInUseException catch (e) {
      // 使用中は想定内の拒否なので、画面に出すだけ(ログには残さない)
      setState(() {
        _failure = switch (e.reason) {
          EntityBlockReason.hasChildren => strings.validation.hasChildren,
          EntityBlockReason.referenced => strings.validation.referenced,
        };
      });
      return;
    } catch (_) {
      setState(() => _failure = strings.deleteFailed);
      return;
    }
    if (mounted) Navigator.of(context).pop();
  }

  String _displayName() => _name;

  String _errorText(
    EntityScreenStrings s,
    EntityFieldError error, [
    FieldDefinition? f,
  ]) => switch (error) {
    EntityFieldError.belowMinimum => s.validation.belowMinimum(
      min: f?.ge ?? '',
    ),
    EntityFieldError.notAboveMinimum => s.validation.notAboveMinimum(
      min: f?.gt ?? '',
    ),
    EntityFieldError.bothSelected => s.validation.bothSelected,
    EntityFieldError.aboveMaximum => s.validation.aboveMaximum(
      max: _limitShown[f?.key] ?? f?.le ?? '',
    ),
    EntityFieldError.notBelowMaximum => s.validation.notBelowMaximum(
      max: f?.lt ?? '',
    ),
    EntityFieldError.tooManyDecimals => s.validation.tooManyDecimals(
      max: f?.scale ?? '',
    ),
    EntityFieldError.beforeOtherDate => s.validation.beforeOtherDate(
      other: _scope.labels.field(widget.entityKey, f?.notBefore ?? ''),
    ),
    EntityFieldError.lockedByChildren => s.validation.lockedByChildren(
      child: _scope.labels.entity(f?.lockedBy ?? ''),
    ),
    EntityFieldError.required => s.validation.required,
    EntityFieldError.invalidNumber => s.validation.invalidNumber,
    EntityFieldError.invalidDate => s.validation.invalidDate,
    EntityFieldError.invalidChoice => s.validation.invalidChoice,
    EntityFieldError.invalidCondition => s.validation.invalidCondition,
    EntityFieldError.uploadFailed => s.file.uploadFailed,
    EntityFieldError.parentCycle => s.validation.parentCycle,
    EntityFieldError.duplicate => s.validation.duplicate,
    EntityFieldError.periodLocked => s.validation.periodLocked,
  };

  /// 見出しに入れる名前。「○○情報の編集」の「情報」が重ならないよう、名前が「情報」で終わるときは除く。
  String _titleName(EntityScope scope) {
    final name = scope.labels.entity(widget.entityKey);
    return name.endsWith('情報') && name.length > 2
        ? name.substring(0, name.length - 2)
        : name;
  }

  @override
  Widget build(BuildContext context) {
    final scope = _scope;
    final strings = scope.strings;
    return ScreenScaffold(
      title: _isNew
          ? strings.newTitle(name: _titleName(scope))
          : strings.editTitle(name: _titleName(scope)),
      group: scope.groupLabel,
      breadcrumbs: [
        BreadcrumbItem(
          scope.labels.entity(widget.entityKey),
          onTap: () => Navigator.of(context).maybePop(),
        ),
        BreadcrumbItem(_isNew ? strings.create : strings.editMode),
      ],
      asOf: scope.asOfText,
      backLabel: strings.backToList,
      body: _loading
          ? const LoadingIndicator.centered()
          : _loadError != null
          ? Center(child: Text(strings.loadFailed))
          : _notFound
          ? Center(child: Text(strings.notFound))
          : _form(),
    );
  }

  /// 保存を止めない警告(取得元が警告の項目の値を返すとき)。
  Widget _warningLines(EntityDefinition definition) {
    final found = _scope.catalog.repository(widget.entityKey);
    final IEntityRepository? base = found is RowActionContributedRepository ? found.inner : found;
    if (base is! IEntityWarningSource) return const SizedBox.shrink();
    final source = base as IEntityWarningSource;
    final values = _currentValues(definition);
    final key = values.entries.map((e) => '${e.key}=${e.value}').join('&');
    if (key != _warnKey) {
      _warnKey = key;
      _warnFuture = source.warningsFor(values).catchError((_) => <String, String>{});
    }
    return FutureBuilder<Map<String, String>>(
      future: _warnFuture,
      builder: (context, snapshot) {
        final lines = [
          for (final e in (snapshot.data ?? const <String, String>{}).entries)
            if (e.value.isNotEmpty) '${_scope.labels.field(widget.entityKey, e.key).replaceFirst(RegExp(r"^⚠\s*"), "")}: ${e.value}',
        ];
        if (lines.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final l in lines)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.warning_amber_rounded, size: 18, color: Theme.of(context).colorScheme.error),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      l,
                      key: const ValueKey('entityWarning'),
                      style: TextStyle(color: Theme.of(context).colorScheme.error, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
          ],
        );
      },
    );
  }

  Widget _form() {
    final definition = _definition!;
    final scope = _scope;
    final strings = scope.strings;
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 16,
        children: [
          // 画面案: 幅を絞ったカードに、項目名を枠の上に置いて並べ、保存の行が最後
          Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              // 幅は内容の幅(ScreenScaffold)いっぱい。子の台帳の枠と幅をそろえる
              constraints: const BoxConstraints(),
              child: Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 20,
                    children: [
                      _fieldGrid(definition, strings),
                      _warningLines(definition),
                      if (_failure != null)
                        Text(
                          _failure!,
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                      // 画面案: 保存は右、削除は左(危険な操作を保存から離す)。新規の「追加」は、既存のテストと操作の文言を保つため、「保存」のまま
                      if (!definition.viewOnly)
                        ActionButtons(
                          primaryLabel: strings.save,
                          onPrimary: _save,
                          dangerLabel: _isNew || definition.fixedRows ? null : strings.delete,
                          onDanger: _delete,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (!_isNew)
            for (final reverse in definition.reverseLists)
              _ReverseSection(
                key: ValueKey('reverse:${reverse.entity}'),
                entityKey: widget.entityKey,
                reverse: reverse,
                targetId: widget.id!,
                scope: scope,
                onOpen: widget.onOpenChild,
                onOpenRelated: widget.onOpenRelated,
              ),
          if (!_isNew)
            ?widget.sectionBuilder?.call(context, widget.entityKey, widget.id!),
          if (!_isNew)
            for (final child in scope.catalog.childrenOf(widget.entityKey))
              if (child.inlineInOwner)
                _ChildSection(
                  key: ValueKey('child:${child.key}'),
                  definition: child,
                  ownerId: widget.id!,
                  scope: scope,
                  onOpen: widget.onOpenChild,
                ),
        ],
      ),
    );
  }

  /// 項目を並べる。広いときは 2 列(view_responsiveness の区分が mobile でないとき)で、複数行・ファイルは全幅。狭いときは 1 列。
  Widget _fieldGrid(EntityDefinition definition, EntityScreenStrings strings) {
    final items = <(Widget, bool)>[
      for (final f in definition.fields)
        if (!f.hidden && f.inEdit)
          (
            _labeled(f, _field(definition, f)),
            f.kind == FieldKind.multiline || f.kind == FieldKind.file,
          ),
      if (definition.isTree)
        (_labeledText(strings.parent, false, _parentField(definition)), false),
    ];
    return LayoutBuilder(
      builder: (context, c) {
        final twoColumns =
            MediaBreakPoint.of(c.maxWidth) != MediaBreakPoint.mobile;
        final colWidth = twoColumns ? (c.maxWidth - 24) / 2 : c.maxWidth;
        return Wrap(
          spacing: 24,
          runSpacing: 20,
          children: [
            for (final (w, full) in items)
              SizedBox(width: full ? c.maxWidth : colWidth, child: w),
          ],
        );
      },
    );
  }

  String _label(FieldDefinition f) =>
      _scope.labels.field(widget.entityKey, f.key);

  /// 項目名を枠の上に出し、必須は「必須」のチップを添える(真偽の項目は、チェックの横に名前があるため、そのまま)。
  Widget _labeled(FieldDefinition f, Widget field) =>
      (f.kind == FieldKind.flag || f.isYesNoChoice) && !f.readOnly
      ? field
      : _labeledText(_label(f), f.required && !f.readOnly, field);

  Widget _labeledText(String label, bool required, Widget field) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Row(
          spacing: 8,
          children: [
            Flexible(
              child: Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (required)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  _scope.strings.requiredMark,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
          ],
        ),
        field,
      ],
    );
  }

  /// 金額の項目の、この行の通貨の記号(`FieldDefinition.currencyKey` の項目の値。読み込んだ行の値。無いときは null = 設定の記号)。
  String? _currencyOf(FieldDefinition f) {
    final key = f.currencyKey;
    if (key == null) return null;
    final v = _original?.valueOf(key) ?? widget.initialValues[key] ?? '';
    return v.isEmpty ? null : v;
  }

  String? _error(String key) {
    final e = _errors[key];
    return e == null
        ? null
        : _errorText(_scope.strings, e, _definition?.field(key));
  }

  Widget _field(EntityDefinition definition, FieldDefinition f) {
    final strings = _scope.strings;
    if (f.readOnly) return _readOnlyField(f);
    final disabled = _isDisabled(f);
    switch (f.kind) {
      case FieldKind.text:
      case FieldKind.number:
      case FieldKind.multiline:
        return TextField(
          controller: _text[f.key],
          enabled: !disabled,
          maxLines: f.kind == FieldKind.multiline ? 3 : 1,
          keyboardType: f.kind == FieldKind.number
              ? const TextInputType.numberWithOptions(decimal: true)
              : null,
          decoration: InputDecoration(
            errorText: _error(f.key),
            // 金額は、通貨の記号を入力欄の前か後ろに付ける(値には含めない)
            prefixText: f.money
                ? _scope.money
                      .affixesOf(_scope.languageCode, symbol: _currencyOf(f))
                      .prefix
                : null,
            suffixText: f.money
                ? _scope.money
                      .affixesOf(_scope.languageCode, symbol: _currencyOf(f))
                      .suffix
                : null,
          ),
          textAlign: f.money ? TextAlign.end : TextAlign.start,
        );
      case FieldKind.date:
        return TextField(
          controller: _text[f.key],
          decoration: InputDecoration(
            hintText: 'yyyy-MM-dd',
            errorText: _error(f.key),
            suffixIcon: IconButton(
              icon: const Icon(Icons.calendar_today),
              onPressed: () => _pickDate(f.key),
            ),
          ),
        );
      case FieldKind.flag:
        return _flagField(f);
      case FieldKind.file:
        return _fileField(f, strings);
      case FieldKind.condition:
        return ConditionEditor(
          controller: _text[f.key]!,
          strings: strings,
          label: _label(f),
          errorText: _error(f.key),
        );
      case FieldKind.choice:
        if (f.isYesNoChoice) return _yesNoField(f);
        return _dropdown(f, [
          for (final o in f.options)
            EntityOption(o, f.optionLabel(o, _scope.languageCode)),
        ], strings);
      case FieldKind.reference:
        if (f.picker) return _pickerField(f, strings);
        return _dropdown(
          f,
          _filtered[f.key] ?? _options[f.key] ?? const [],
          strings,
          enabled: !disabled,
        );
    }
  }

  /// 別の真偽(トグル)がオンになって、無効になっている項目か([FieldDefinition.disables])。
  bool _isDisabled(FieldDefinition f) =>
      (f.exclusiveWith != null &&
          (_chosen[f.exclusiveWith] ?? '').isNotEmpty) ||
      (_definition?.fields.any(
            (o) =>
                o.kind == FieldKind.flag &&
                o.disables == f.key &&
                _chosen[o.key] == flagOn,
          ) ??
          false);

  /// 真偽の入力(チェックボックス・トグル)。理由のエラーは項目の下に出す。
  Widget _flagField(FieldDefinition f) {
    final on = _chosen[f.key] == flagOn;
    final error = _error(f.key);
    void change(bool? v) => setState(() {
      final value = v ?? false;
      _chosen[f.key] = value ? flagOn : '';
      _errors = {..._errors}..remove(f.key);
      final target = f.disables;
      if (value && target != null) {
        // 無効になる項目は、値を空にする
        _text[target]?.clear();
        if (_chosen.containsKey(target)) _chosen[target] = '';
      }
    });
    final title = Text(_label(f));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (f.toggle)
          SwitchListTile(
            key: ValueKey('flag:${f.key}'),
            contentPadding: EdgeInsets.zero,
            title: title,
            value: on,
            onChanged: change,
          )
        else
          CheckboxListTile(
            key: ValueKey('flag:${f.key}'),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: title,
            value: on,
            onChanged: change,
          ),
        if (error != null)
          Text(
            error,
            key: ValueKey('flagError:${f.key}'),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
      ],
    );
  }

  /// 「はい」「いいえ」の選択([FieldDefinition.isYesNoChoice])を、チェックボックスで入力する(値は「はい」「いいえ」のまま)。
  Widget _yesNoField(FieldDefinition f) {
    final error = _error(f.key);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CheckboxListTile(
          key: ValueKey('flag:${f.key}'),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: Text(_label(f)),
          value: _chosen[f.key] == yesNoOn,
          onChanged: (v) => setState(() {
            _chosen[f.key] = (v ?? false) ? yesNoOn : yesNoOff;
            _errors = {..._errors}..remove(f.key);
          }),
        ),
        if (error != null)
          Text(
            error,
            key: ValueKey('flagError:${f.key}'),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
      ],
    );
  }

  /// 読み取り専用の項目(集計・計算された値)。表示だけで、入力できない。
  Widget _readOnlyField(FieldDefinition f) {
    final raw =
        f.kind == FieldKind.choice ||
            f.kind == FieldKind.reference ||
            f.kind == FieldKind.flag ||
            f.kind == FieldKind.file
        ? (_chosen[f.key] ?? '')
        : (_text[f.key]?.text ?? '');
    final text = switch (f.kind) {
      FieldKind.reference =>
        (_options[f.key] ?? const <EntityOption>[])
                .where((o) => o.id == raw)
                .firstOrNull
                ?.label ??
            raw,
      FieldKind.condition => raw.isEmpty ? raw : ConditionValue.displayOf(raw),
      FieldKind.choice => f.optionLabel(raw, _scope.languageCode),
      FieldKind.flag => raw == flagOn ? _scope.strings.yes : _scope.strings.no,
      FieldKind.file => EntityFile.tryParse(raw)?.label ?? '',
      FieldKind.number when f.money => _scope.money.format(
        raw,
        languageCode: _scope.languageCode,
        symbol: _currencyOf(f),
      ),
      _ => raw,
    };
    return InputDecorator(
      decoration: const InputDecoration(enabled: false),
      child: Text(
        text.isEmpty ? '-' : text,
        key: ValueKey('readonly:${f.key}'),
        textAlign: f.kind == FieldKind.number ? TextAlign.end : TextAlign.start,
      ),
    );
  }

  /// ファイルの入力。ファイル名(押すとダウンロード)と、選ぶ(差し替え)ボタン。
  /// 選んだだけでは保存先へ上げない(保存のとき、取得元が DB の行を作って、その ID で上げる)。
  Widget _fileField(FieldDefinition f, EntityScreenStrings strings) {
    final file = EntityFile.tryParse(_chosen[f.key] ?? '');
    Future<void> upload() async {
      try {
        final uploaded = await _scope.fileTransfer.pick();
        if (uploaded == null || !mounted) return;
        setState(() {
          _chosen[f.key] = uploaded.toValue();
          _errors = {..._errors}..remove(f.key);
        });
      } catch (_) {
        if (!mounted) return;
        setState(
          () => _errors = {..._errors, f.key: EntityFieldError.uploadFailed},
        );
      }
    }

    return InputDecorator(
      decoration: InputDecoration(errorText: _error(f.key)),
      child: Row(
        children: [
          Expanded(
            child: file == null
                ? Text(strings.file.none)
                : TextButton(
                    key: ValueKey('fileName:${f.key}'),
                    style: TextButton.styleFrom(
                      alignment: Alignment.centerLeft,
                      padding: EdgeInsets.zero,
                    ),
                    onPressed: () => _scope.downloadFile(context, file),
                    child: Text(file.label, overflow: TextOverflow.ellipsis),
                  ),
          ),
          TextButton.icon(
            key: ValueKey('fileUpload:${f.key}'),
            icon: const Icon(Icons.upload_file),
            onPressed: upload,
            label: Text(
              file == null ? strings.file.upload : strings.file.replace,
            ),
          ),
        ],
      ),
    );
  }

  /// 参照先の画面で選ぶ項目。選んだ 1 件の表示名と、選択・解除のボタン。
  /// 選択画面の絞り込み。この画面の別の項目の今の値で解く(空の項目は絞らない)。
  Map<String, String> _pickFilterOf(FieldDefinition f) => {
    for (final e in f.pickFilter.entries)
      if ((_chosen[e.value] ?? _text[e.value]?.text ?? '').isNotEmpty)
        e.key: _chosen[e.value] ?? _text[e.value]!.text,
  };

  Widget _pickerField(FieldDefinition f, EntityScreenStrings strings) {
    final value = _chosen[f.key] ?? '';
    final options = _options[f.key] ?? const <EntityOption>[];
    final label = value.isEmpty
        ? strings.unselected
        : options.where((o) => o.id == value).firstOrNull?.label ?? value;
    return InputDecorator(
      decoration: InputDecoration(errorText: _error(f.key)),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          TextButton(
            onPressed: widget.onPick == null
                ? null
                : () async {
                    final id = await widget.onPick!(f.reference!, _pickFilterOf(f));
                    if (id == null || !mounted) return;
                    // 選んだ 1 件の表示名を引けるように、選択肢を読み直す
                    final fresh = await _scope.catalog.options(f.reference!);
                    if (!mounted) return;
                    setState(() {
                      _options[f.key] = fresh;
                      _chosen[f.key] = id;
                    });
                  },
            child: Text(strings.pick),
          ),
          if (!f.required && value.isNotEmpty)
            IconButton(
              tooltip: strings.clear,
              icon: const Icon(Icons.clear),
              onPressed: () => setState(() => _chosen[f.key] = ''),
            ),
        ],
      ),
    );
  }

  Widget _dropdown(
    FieldDefinition f,
    List<EntityOption> options,
    EntityScreenStrings strings, {
    bool enabled = true,
  }) {
    final value = _chosen[f.key] ?? '';
    final items = [
      if (!f.required || value.isEmpty)
        DropdownMenuItem(value: '', child: Text(strings.unselected)),
      for (final o in options)
        DropdownMenuItem(value: o.id, child: Text(o.label)),
      // 参照先が見つからない値は、そのまま表示して消えないようにする
      if (value.isNotEmpty && !options.any((o) => o.id == value))
        DropdownMenuItem(value: value, child: Text(value)),
    ];
    return DropdownButtonFormField<String>(
      key: ValueKey('${f.key}:${options.length}'),
      initialValue: value,
      items: items,
      decoration: InputDecoration(errorText: _error(f.key)),
      onChanged: enabled ? (v) => _onReferenceChanged(f, v ?? '') : null,
    );
  }

  Widget _parentField(EntityDefinition definition) {
    final strings = _scope.strings;
    final value = _treeParent ?? '';
    return DropdownButtonFormField<String>(
      key: ValueKey('parent:${_parentOptions.length}'),
      initialValue: value,
      items: [
        DropdownMenuItem(value: '', child: Text(strings.noParent)),
        for (final o in _parentOptions)
          DropdownMenuItem(value: o.id, child: Text(o.label)),
      ],
      decoration: InputDecoration(
        errorText: _error(EntityValidationException.parentKey),
      ),
      onChanged: (v) => setState(() => _treeParent = v),
    );
  }

  Future<void> _pickDate(String key) async {
    final controller = _text[key]!;
    final current = DateTime.tryParse(controller.text) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),
    );
    if (picked == null) return;
    controller.text =
        '${picked.year.toString().padLeft(4, '0')}-'
        '${picked.month.toString().padLeft(2, '0')}-'
        '${picked.day.toString().padLeft(2, '0')}';
  }
}

/// 親の編集画面の下に出す、所有する子の台帳。
class _ChildSection extends StatefulWidget {
  const _ChildSection({
    super.key,
    required this.definition,
    required this.ownerId,
    required this.scope,
    required this.onOpen,
  });

  final EntityDefinition definition;
  final String ownerId;
  final EntityScope scope;
  final Future<void> Function(String childKey, String? id, String ownerId)
  onOpen;

  @override
  State<_ChildSection> createState() => _ChildSectionState();
}

class _ChildSectionState extends State<_ChildSection> {
  late Future<_ChildData> _future = _load();
  int _generation = 0;

  Future<_ChildData> _load() async {
    final repository = widget.scope.catalog.repository(widget.definition.key)!;
    final options = await loadReferenceOptions(
      widget.scope.catalog,
      widget.definition,
    );
    final records = await repository.findByParent(widget.ownerId);
    return _ChildData(records, namesOf(options));
  }

  Future<void> _open(String? id) async {
    await widget.onOpen(widget.definition.key, id, widget.ownerId);
    if (mounted) {
      setState(() {
        _generation++;
        _future = _load();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = widget.scope;
    final theme = Theme.of(context);
    // 画面案: 枠(カード)に、見出し・右に「追加」・一覧。空のときは、空の表を出さず、短い文だけ
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    scope.labels.entity(widget.definition.key),
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => _open(null),
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(scope.strings.add),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FutureBuilder<_ChildData>(
              future: _future,
              builder: (context, snapshot) {
                final data = snapshot.data;
                if (snapshot.hasError) {
                  logLoadFailure(context, '子の台帳', snapshot.error, snapshot.stackTrace);
                  return Center(child: Text(scope.strings.loadFailed));
                }
                if (data == null) {
                  return const SizedBox(
                    height: 80,
                    child: LoadingIndicator.centered(),
                  );
                }
                if (data.records.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      scope.strings.noData,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  );
                }
                return SizedBox(
                  height: (data.records.length * 40.0 + 48).clamp(120, 320),
                  child: FlgTable<EntityRecord>(
                    key: ValueKey('${widget.definition.key}:$_generation'),
                    columns: columnsOf(
                      widget.definition,
                      scope.labels,
                      data.names,
                      onDownload: (file) => scope.downloadFile(context, file),
                      money: scope.money,
                      languageCode: scope.languageCode,
                      provisionalMark: scope.strings.provisionalMark,
                      updateAtLabel: scope.strings.updateAtLabel,
                      updaterLabel: scope.strings.updaterLabel,
                    ),
                    items: data.records,
                    rowKey: (r) => r.id,
                    config: const TableConfig(sortEnabled: true),
                    events: TableEvents<EntityRecord>(
                      onRowActivated: (r) => _open(r.id),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ChildData {
  const _ChildData(this.records, this.names);

  final List<EntityRecord> records;
  final ReferenceNames names;
}

/// この実体を参照している一覧(例: 力量を持つ作業者)。読み取り専用で、
/// 行を開くと参照している側の編集へ進む。
class _ReverseSection extends StatefulWidget {
  const _ReverseSection({
    super.key,
    required this.entityKey,
    required this.reverse,
    required this.targetId,
    required this.scope,
    required this.onOpen,
    this.onOpenRelated,
  });

  final Future<void> Function(
    String entityKey,
    String? id,
    Map<String, String> initialValues,
  )?
  onOpenRelated;
  final String entityKey;
  final ReverseList reverse;
  final String targetId;
  final EntityScope scope;
  final Future<void> Function(String childKey, String? id, String ownerId)
  onOpen;

  @override
  State<_ReverseSection> createState() => _ReverseSectionState();
}

class _ReverseSectionState extends State<_ReverseSection> {
  late Future<_ReverseData> _future = _load();
  int _generation = 0;

  static const _ownerKey = '_owner';

  Future<_ReverseData> _load() async {
    final catalog = widget.scope.catalog;
    final repository = catalog.repository(widget.reverse.entity);
    if (repository == null) return const _ReverseData(null, [], {}, {});
    final definition = repository.definition;
    final options = await loadReferenceOptions(catalog, definition);
    final all = await repository.find(take: 100000);
    final records = [
      for (final r in all)
        if (r.valueOf(widget.reverse.field) == widget.targetId) r,
    ];
    // 所有する親(例: 作業者)の表示名
    final owners = <String, String>{};
    final ownerKey = definition.owner;
    if (ownerKey != null) {
      for (final o in await catalog.options(ownerKey)) {
        owners[o.id] = o.label;
      }
    }
    return _ReverseData(definition, records, namesOf(options), owners);
  }

  bool get _related => widget.reverse.editable && widget.onOpenRelated != null;

  void _reload() {
    if (mounted) {
      setState(() {
        _generation++;
        _future = _load();
      });
    }
  }

  Future<void> _add() async {
    await widget.onOpenRelated!(widget.reverse.entity, null, {
      widget.reverse.field: widget.targetId,
    });
    _reload();
  }

  Future<void> _open(EntityRecord record) async {
    if (_related) {
      await widget.onOpenRelated!(widget.reverse.entity, record.id, const {});
      _reload();
      return;
    }
    final ownerId = record.parentId;
    if (ownerId == null) return;
    await widget.onOpen(widget.reverse.entity, record.id, ownerId);
    if (mounted) {
      setState(() {
        _generation++;
        _future = _load();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = widget.scope;
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    scope.labels.reverse(
                      widget.entityKey,
                      widget.reverse.entity,
                    ),
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (_related)
                  OutlinedButton.icon(
                    key: ValueKey('reverse-add-' + widget.reverse.entity),
                    onPressed: _add,
                    icon: const Icon(Icons.add, size: 18),
                    label: Text(scope.strings.add),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            FutureBuilder<_ReverseData>(
              future: _future,
              builder: (context, snapshot) {
                final data = snapshot.data;
                if (snapshot.hasError) {
                  logLoadFailure(context, '${widget.entityKey}(関連の一覧)', snapshot.error, snapshot.stackTrace);
                  return Center(child: Text(scope.strings.loadFailed));
                }
                if (data == null) {
                  return const SizedBox(
                    height: 80,
                    child: LoadingIndicator.centered(),
                  );
                }
                final definition = data.definition;
                if (definition == null || data.records.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      scope.strings.noData,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  );
                }
                final columns = [
                  if (definition.owner != null)
                    ColumnDefinition<EntityRecord>(
                      key: _ownerKey,
                      label: scope.labels.entity(definition.owner!),
                      getter: (r) => data.owners[r.parentId] ?? '',
                    ),
                  ...columnsOf(
                    definition,
                    scope.labels,
                    data.names,
                    onDownload: (file) => scope.downloadFile(context, file),
                    money: scope.money,
                    languageCode: scope.languageCode,
                    provisionalMark: scope.strings.provisionalMark,
                    updateAtLabel: scope.strings.updateAtLabel,
                    updaterLabel: scope.strings.updaterLabel,
                  ),
                ];
                return SizedBox(
                  height: (data.records.length * 40.0 + 48).clamp(120, 320),
                  child: FlgTable<EntityRecord>(
                    key: ValueKey('${widget.reverse.entity}:$_generation'),
                    columns: columns,
                    items: data.records,
                    rowKey: (r) => r.id,
                    config: const TableConfig(sortEnabled: true),
                    events: TableEvents<EntityRecord>(onRowActivated: _open),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ReverseData {
  const _ReverseData(this.definition, this.records, this.names, this.owners);

  final EntityDefinition? definition;
  final List<EntityRecord> records;
  final ReferenceNames names;
  final Map<String, String> owners;
}
