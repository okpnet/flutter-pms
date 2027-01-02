// ignore_for_file: invalid_use_of_protected_member
part of 'entity_edit_page.dart';

// 編集画面の項目の入力部品(entity_edit_page.dart の一部)。状態(_text・_chosen など)は画面の状態が持ち、
// ここは項目の種類ごとの見た目の組み立てだけを分ける(State の拡張。setState は画面の状態のもの)。

extension _EntityEditFields on _EntityEditPageState {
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
                    final id = await widget.onPick!(
                      f.reference!,
                      _pickFilterOf(f),
                    );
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
      // 選択肢の名称が長くても、項目の幅に収める(はみ出さない)
      isExpanded: true,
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
      isExpanded: true,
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
    final first = DateTime(1900);
    final last = DateTime(2200);
    var current = DateTime.tryParse(controller.text) ?? DateTime.now();
    // 範囲の外(古い値・打ち間違い)でも開けるように、範囲に収める(収めないとカレンダーが開かない)
    if (current.isBefore(first)) current = first;
    if (current.isAfter(last)) current = last;
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: first,
      lastDate: last,
    );
    if (picked == null) return;
    controller.text =
        '${picked.year.toString().padLeft(4, '0')}-'
        '${picked.month.toString().padLeft(2, '0')}-'
        '${picked.day.toString().padLeft(2, '0')}';
  }
}
