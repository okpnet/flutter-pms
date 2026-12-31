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

part 'entity_edit_fields.dart';
part 'entity_edit_sections.dart';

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
  final Future<String?> Function(String entityKey, Map<String, String> filter)?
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

  /// 保存・削除の取得元を呼んでいる間(読み込み中を出し、ボタンを押せなくする)。確認のダイアログの間は含めない。
  bool _busy = false;

  /// 保存・削除の操作の実行中(確認・検査を含む。二重の実行を防ぐ)。
  bool _running = false;

  /// [action] を実行している間は、同じ操作をもう一度始めない。
  Future<void> _runBusy(Future<void> Function() action) async {
    if (_running) return;
    _running = true;
    try {
      await action();
    } finally {
      _running = false;
    }
  }

  /// 取得元を呼んでいる間だけ [_busy] にする。
  Future<T> _withBusy<T>(Future<T> Function() call) async {
    setState(() => _busy = true);
    try {
      return await call();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() => _runBusy(_saveNow);

  Future<void> _delete() => _runBusy(_deleteNow);

  Future<void> _saveNow() async {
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
      await _withBusy(
        () => repository.save(
          EntityRecord(
            id: widget.id ?? '',
            values: _currentValues(definition),
            parentId: definition.isTree
                ? (_treeParent == null || _treeParent!.isEmpty
                      ? null
                      : _treeParent)
                : (_original?.parentId ?? widget.parentId),
          ),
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

  Future<void> _deleteNow() async {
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
      await _withBusy(() => _scope.catalog.delete(widget.entityKey, id));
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
    final IEntityRepository? base = found is RowActionContributedRepository
        ? found.inner
        : found;
    if (base is! IEntityWarningSource) return const SizedBox.shrink();
    final source = base as IEntityWarningSource;
    final values = _currentValues(definition);
    final key = values.entries.map((e) => '${e.key}=${e.value}').join('&');
    if (key != _warnKey) {
      _warnKey = key;
      _warnFuture = source
          .warningsFor(values)
          .catchError((_) => <String, String>{});
    }
    return FutureBuilder<Map<String, String>>(
      future: _warnFuture,
      builder: (context, snapshot) {
        final lines = [
          for (final e in (snapshot.data ?? const <String, String>{}).entries)
            if (e.value.isNotEmpty)
              '${_scope.labels.field(widget.entityKey, e.key).replaceFirst(RegExp(r"^⚠\s*"), "")}: ${e.value}',
        ];
        if (lines.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final l in lines)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 18,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      l,
                      key: const ValueKey('entityWarning'),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontWeight: FontWeight.bold,
                      ),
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
                      // 保存・削除の実行中は、読み込み中を出し、ボタンを押せなくする(二重の保存を防ぐ)
                      if (_busy) const LoadingBar(),
                      if (!definition.viewOnly)
                        ActionButtons(
                          primaryLabel: strings.save,
                          onPrimary: _busy ? null : _save,
                          dangerLabel: _isNew || definition.fixedRows
                              ? null
                              : strings.delete,
                          onDanger: _busy ? null : _delete,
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
}
