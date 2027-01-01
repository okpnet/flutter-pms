import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pms_app/services/services.dart' show rootRouterProvider;

import 'screen_eval.dart';

/// 画面の評価パネル(右端のサイドスライド。開閉は右端のタブか Ctrl+Shift+E)。
///
/// いまの画面のパスに合う画面のファイル(`evaluation/screens/<id>.json`)を出し、モデルのプロパティのツリー
/// (画面に定義されているか・画面に必要か)を見ながら、テスト項目ごとに C / NC(NC 区分・コメント・画面の画像)を
/// 履歴へ**追記**する。保存ボタンで利用者が決めたときだけ記録する。アプリの画面・ルーターには手を入れない。
/// パターン: Observer(ルーターの変化を見て、いまの画面のパスを更新する)。
class EvaluationPanel extends ConsumerStatefulWidget {
  const EvaluationPanel({
    super.key,
    required this.store,
    required this.captureKey,
  });

  /// 保存先。null のとき(`evaluation/screens` が見つからない)は、保存できない旨を出す。
  final ScreensStore? store;

  /// 画面の画像を撮る対象(アプリ本体を包んだ `RepaintBoundary` のキー)。
  final GlobalKey captureKey;

  @override
  ConsumerState<EvaluationPanel> createState() => _EvaluationPanelState();
}

class _EvaluationPanelState extends ConsumerState<EvaluationPanel> {
  bool _open = false;
  String _location = '';
  Listenable? _delegate;
  Timer? _wait;
  List<Map<String, dynamic>> _screens = [];
  List<Map<String, dynamic>> _all = [];
  String? _screenId;
  String? _test;
  String _grade = gradeC;
  final Set<String> _nc = {};
  final _comment = TextEditingController();
  Uint8List? _shot;
  String? _message;

  Map<String, dynamic>? get _screen =>
      _screens.where((d) => d['id'] == _screenId).firstOrNull;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
    _attach();
    // アプリが起動を終えて、ルーターができてから追従する(その前に読むと、起動の途中でルーターを作ってしまう)
    _wait = Timer.periodic(const Duration(milliseconds: 500), (_) => _attach());
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _wait?.cancel();
    _delegate?.removeListener(_onRoute);
    _comment.dispose();
    super.dispose();
  }

  bool _onKey(KeyEvent e) {
    if (e is KeyDownEvent &&
        e.logicalKey == LogicalKeyboardKey.keyE &&
        HardwareKeyboard.instance.isControlPressed &&
        HardwareKeyboard.instance.isShiftPressed) {
      setState(() => _open = !_open);
      return true;
    }
    return false;
  }

  void _attach() {
    if (_delegate != null) return;
    if (!ref.exists(rootRouterProvider)) return;
    try {
      final d = ref.read(rootRouterProvider).routerDelegate;
      _delegate = d..addListener(_onRoute);
      _wait?.cancel();
      _onRoute();
    } on Object {
      // まだ使えない(次の周期で再び試す)
    }
  }

  void _onRoute() {
    final String loc;
    try {
      loc = ref.read(rootRouterProvider).state.uri.toString();
    } on Object {
      return;
    }
    if (loc == _location) return;
    _location = loc;
    _reload(keepSelection: false);
  }

  void _reload({bool keepSelection = true}) {
    final store = widget.store;
    final all = store?.list() ?? const <Map<String, dynamic>>[];
    final matched =
        store?.forLocation(_location) ?? const <Map<String, dynamic>>[];
    String? id = keepSelection ? _screenId : null;
    if (id != null && !matched.any((d) => d['id'] == id)) id = null;
    id ??= matched.firstOrNull?['id'] as String?;
    if (!mounted) return;
    setState(() {
      _all = all;
      _screens = matched;
      if (id != _screenId || !keepSelection) _test = null;
      _screenId = id;
    });
  }

  Future<void> _capture() async {
    final b = widget.captureKey.currentContext?.findRenderObject();
    if (b is! RenderRepaintBoundary) return;
    final image = await b.toImage(pixelRatio: 1);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) return;
    setState(() {
      _shot = data.buffer.asUint8List();
      _message = '画面を撮りました(保存で添付されます)';
    });
  }

  void _save() {
    final store = widget.store;
    final id = _screenId;
    final test = _test;
    if (store == null) return;
    if (id == null || test == null) {
      setState(() => _message = '画面とテスト項目を選んでください');
      return;
    }
    if (_grade == gradeNc && (_nc.isEmpty || _comment.text.trim().isEmpty)) {
      setState(() => _message = 'NC は、NC 区分(1 つ以上)とコメントが要ります');
      return;
    }
    try {
      store.append(
        id,
        test,
        grade: _grade,
        nc: _nc.toList()
          ..sort((a, b) => ncKinds.indexOf(a).compareTo(ncKinds.indexOf(b))),
        comment: _comment.text,
        location: _location,
        screenshot: _shot,
      );
      _comment.clear();
      _nc.clear();
      _shot = null;
      _message = '$test に $_grade を記録しました';
      _reload();
    } on Object catch (e) {
      setState(() => _message = '保存できませんでした: $e');
    }
  }

  void _setNeeded(String path, bool v) {
    final id = _screenId;
    if (id == null) return;
    try {
      widget.store!.setNeeded(id, path, v);
      _reload();
    } on Object catch (e) {
      setState(() => _message = '変更できませんでした: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    // アプリのテーマとは別の見た目にする(評価の対象に混ぜない)
    // 閉じているときは、タブの大きさだけ(下のアプリの操作をふさがない)
    return Align(
      alignment: Alignment.centerRight,
      child: SizedBox(
        width: _open ? 420 : 28,
        height: _open ? double.infinity : 64,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
          home: _open ? _panel(context) : _tab(),
        ),
      ),
    );
  }

  Widget _tab() => Material(
    color: Colors.indigo,
    borderRadius: const BorderRadius.horizontal(left: Radius.circular(8)),
    child: InkWell(
      onTap: () => setState(() => _open = true),
      borderRadius: const BorderRadius.horizontal(left: Radius.circular(8)),
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 6, vertical: 14),
        child: Text('評価', style: TextStyle(color: Colors.white, fontSize: 12)),
      ),
    ),
  );

  /// プロパティのテスト項目の、最新の結果(未実施 = ・、C = ○、NC = ×)。
  String _mark(String path) {
    final d = _screen;
    final t = (d?['tests'] as List?)
        ?.cast<Map<String, dynamic>>()
        .where((t) => t['name'] == 'プロパティ/$path')
        .firstOrNull;
    if (t == null) return ' ';
    final h = (t['history'] as List);
    if (h.isEmpty) return '・';
    return (h.last as Map)['grade'] == gradeC ? '○' : '×';
  }

  Widget _treeNode(Map<String, dynamic> n, String parent, int depth) {
    final path = parent.isEmpty
        ? n['property'] as String
        : '$parent.${n['property']}';
    final kids = ((n['children'] as List?) ?? const [])
        .cast<Map<String, dynamic>>();
    final logical = (n['logical'] as String).isEmpty
        ? ''
        : ' / ${n['logical']}';
    final selected = _test == 'プロパティ/$path';
    final label = InkWell(
      onTap: () => setState(() => _test = 'プロパティ/$path'),
      child: Container(
        color: selected ? Colors.indigo.withValues(alpha: 0.12) : null,
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 16,
              child: Text(_mark(path), style: const TextStyle(fontSize: 12)),
            ),
            Expanded(
              child: Text(
                '${n['property']}$logical${n['common'] == true ? '  (共通列)' : ''}',
                style: TextStyle(
                  fontSize: 12,
                  color: n['onScreen'] == true ? null : Colors.grey.shade700,
                ),
                softWrap: true,
              ),
            ),
            _CopyButton(text: path, tooltip: 'プロパティ名をコピー($path)'),
          ],
        ),
      ),
    );
    final flags = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Tooltip(
          message: '画面に定義されている',
          child: Icon(
            n['onScreen'] == true
                ? Icons.check_box_outlined
                : Icons.check_box_outline_blank,
            size: 16,
            color: Colors.grey,
          ),
        ),
        Tooltip(
          message: '画面に必要(押して切り替え)',
          child: SizedBox(
            width: 28,
            height: 24,
            child: Checkbox(
              visualDensity: VisualDensity.compact,
              value: n['needed'] == true,
              onChanged: (v) => _setNeeded(path, v ?? false),
            ),
          ),
        ),
      ],
    );
    if (kids.isEmpty) {
      return Padding(
        padding: EdgeInsets.only(left: 12.0 * depth),
        child: Row(
          children: [
            Expanded(child: label),
            flags,
          ],
        ),
      );
    }
    return Padding(
      padding: EdgeInsets.only(left: 12.0 * depth),
      child: ExpansionTile(
        dense: true,
        tilePadding: EdgeInsets.zero,
        childrenPadding: EdgeInsets.zero,
        title: Row(
          children: [
            Expanded(child: label),
            flags,
          ],
        ),
        children: [for (final c in kids) _treeNode(c, path, 1)],
      ),
    );
  }

  Widget _screenInfo(ThemeData theme, Map<String, dynamic> d) {
    final model = d['model'] as Map<String, dynamic>?;
    final common = model?['common'] as Map<String, dynamic>?;
    final sf = d['screenFields'] as Map<String, dynamic>;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '画面のコード: ${d['screenCode']}   パス: ${d['path']}',
          style: theme.textTheme.bodySmall,
        ),
        if (common != null) ...[
          Text(
            '共通列 モレ: ${(common['missing'] as List).join(', ')}',
            style: theme.textTheme.bodySmall,
          ),
          Text(
            '共通列 ダブリ: ${(common['duplicated'] as List).join(', ')}',
            style: theme.textTheme.bodySmall,
          ),
        ],
        if ((sf['unbound'] as List).isNotEmpty)
          Text(
            '画面の項目でモデルに無い(モレ): ${(sf['unbound'] as List).join(', ')}',
            style: theme.textTheme.bodySmall,
          ),
        if ((sf['boundTwice'] as List).isNotEmpty)
          Text(
            '画面の項目の重複(ダブリ): ${(sf['boundTwice'] as List).join(', ')}',
            style: theme.textTheme.bodySmall,
          ),
        const SizedBox(height: 8),
        Text('モデルクラスとプロパティのチェック項目付ツリー', style: theme.textTheme.titleSmall),
        Text(
          '○ = C / × = NC / ・ = 未実施。行を押すとテスト項目になる。右の印: 画面に定義 / 画面に必要(押して切り替え)',
          style: theme.textTheme.bodySmall,
        ),
        if (model != null)
          for (final q in model['queries'] as List) ...[
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                children: [
                  Expanded(
                    child: SelectableText(
                      'モデルクラス: ${(q as Map)['rowType'] ?? model['rowType']}(${(q['file'] as String).split('/').last})',
                      style: theme.textTheme.labelMedium,
                    ),
                  ),
                  _CopyButton(
                    text: '${q['rowType'] ?? model['rowType']}',
                    tooltip: 'モデルクラス名をコピー(${q['rowType'] ?? model['rowType']})',
                  ),
                ],
              ),
            ),
            for (final n in (q['tree'] as List).cast<Map<String, dynamic>>())
              _treeNode(n, (q['prefix'] as String?) ?? '', 0),
          ]
        else
          for (final c in (d['classes'] as List))
            Text('対応するクラス(モデルなし): $c', style: theme.textTheme.bodySmall),
      ],
    );
  }

  /// 機械の検査の結果(参考)。見切れ(3 つの大きさ)と、項目の過不足(台帳の列・編集の項目のモレ)。
  /// C / NC は利用者が決める。ここからは記録しない。
  Widget _autoResult(ThemeData theme, String id) {
    final a = widget.store?.loadAuto(id);
    if (a == null) return const SizedBox.shrink();
    final lines = <String>[];
    final sizes = (a['sizes'] as Map?)?.cast<String, dynamic>() ?? const {};
    for (final e in sizes.entries) {
      final f = ((e.value as Map)['findings'] as Map).cast<String, dynamic>();
      lines.add(
        f.isEmpty
            ? '見切れ ${e.key}: なし'
            : '見切れ ${e.key}: ${f.entries.map((x) => '${x.key} ${x.value}').join(' / ')}',
      );
    }
    final fields = (a['fields'] as Map?)?.cast<String, dynamic>() ?? const {};
    for (final e in fields.entries) {
      final m = ((e.value as Map)['missing'] as List).cast<String>();
      final n = (e.value as Map)['checked'];
      final x =
          ((e.value as Map)['extra'] as List?)?.cast<String>() ??
          const <String>[];
      lines.add(
        '項目 ${e.key == 'list' ? '台帳' : '編集'}: ${m.isEmpty ? 'モレなし($n 件を突き合わせ)' : 'モレ ${m.join('・')}'}${x.isEmpty ? '' : ' / 不要 ${x.join('・')}'}',
      );
    }
    final loading = (a['loading'] as Map?)?.cast<String, dynamic>() ?? const {};
    for (final e in loading.entries) {
      final f = (e.value as Map).cast<String, dynamic>();
      final bad = [
        for (final x in f.entries)
          if ((x.value as List).isNotEmpty)
            '${x.key == 'list' ? '台帳' : '新規'}: ${(x.value as List).join('・')}',
      ];
      lines.add('読み込み中 ${e.key}: ${bad.isEmpty ? '問題なし' : bad.join(' / ')}');
    }
    final open =
        (a['loadingOpen'] as Map?)?.cast<String, dynamic>() ?? const {};
    for (final e in open.entries) {
      final v = (e.value as Map).cast<String, dynamic>();
      final p = (v['problems'] as List).cast<String>();
      lines.add(
        '読み込み中(開いた直後) ${e.key}: ${p.isEmpty ? (v['seenLoading'] == true ? '問題なし' : '読み込み中は出なかった') : p.join('・')}',
      );
    }
    final saving = (a['saving'] as Map?)?.cast<String, dynamic>();
    if (saving != null && saving['reached'] == true) {
      final p = (saving['problems'] as List).cast<String>();
      lines.add('保存の実行中: ${p.isEmpty ? '問題なし' : p.join('・')}');
    }
    final dialogs = (a['dialogs'] as Map?)?.cast<String, dynamic>() ?? const {};
    for (final e in dialogs.entries) {
      final f = (e.value as Map).cast<String, dynamic>();
      if (f.isEmpty) continue;
      final bad = [
        for (final x in f.entries)
          if ((x.value as List).isNotEmpty)
            '${x.key == 'delete' ? '削除の確認' : '実行の確認'}: ${(x.value as List).join('・')}',
      ];
      lines.add('ダイアログ ${e.key}: ${bad.isEmpty ? '問題なし' : bad.join(' / ')}');
    }
    final dOpen =
        (a['dialogsOpen'] as Map?)?.cast<String, dynamic>() ?? const {};
    for (final e in dOpen.entries) {
      final v = (e.value as Map).cast<String, dynamic>();
      final p = (v['problems'] as List).cast<String>();
      if (v['dialogs'] == 0 && p.isEmpty) continue;
      lines.add(
        '画面内のダイアログ ${e.key}: ${p.isEmpty ? '問題なし(${v['dialogs']} 件)' : p.join('・')}',
      );
    }
    if (lines.isEmpty) return const SizedBox.shrink();
    return ExpansionTile(
      key: ValueKey('auto:$id'),
      tilePadding: EdgeInsets.zero,
      title: Text('機械の検査(参考)', style: theme.textTheme.bodyMedium),
      children: [
        for (final l in lines)
          Align(
            alignment: Alignment.centerLeft,
            child: Text(l, style: theme.textTheme.bodySmall),
          ),
      ],
    );
  }

  Widget _testHistory(ThemeData theme, Map<String, dynamic> d) {
    final t = (d['tests'] as List)
        .cast<Map<String, dynamic>>()
        .where((t) => t['name'] == _test)
        .firstOrNull;
    if (t == null) return const SizedBox.shrink();
    final hist = (t['history'] as List).cast<Map<String, dynamic>>();
    if (hist.isEmpty)
      return Text('履歴: まだありません', style: theme.textTheme.bodySmall);
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text('履歴(${hist.length} 件。最新: ${hist.last['grade']})'),
      children: [
        for (final r in hist.reversed)
          Align(
            alignment: Alignment.centerLeft,
            child: SelectableText(
              '${r['at']} ${r['grade']}'
              '${((r['nc'] as List).isEmpty) ? '' : ' [${(r['nc'] as List).join('・')}]'}'
              '${(r['comment'] as String).isEmpty ? '' : '\n  ${r['comment']}'}',
              style: theme.textTheme.bodySmall,
            ),
          ),
      ],
    );
  }

  Widget _panel(BuildContext context) {
    final theme = Theme.of(context);
    final d = _screen;
    final tests = [
      for (final t in (d?['tests'] as List?) ?? const [])
        (t as Map<String, dynamic>)['name'] as String,
    ];
    return Material(
      elevation: 8,
      color: theme.colorScheme.surface,
      child: SizedBox.expand(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('画面の評価', style: theme.textTheme.titleMedium),
                  ),
                  IconButton(
                    tooltip: '閉じる(Ctrl+Shift+E)',
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(() => _open = false),
                  ),
                ],
              ),
              if (widget.store == null)
                Text(
                  '保存先(evaluation/screens)が見つかりません。--dart-define=EVAL_DIR=… で指定してください。',
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              SelectableText(
                'いまの画面: $_location',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_screens.isEmpty) ...[
                        Text(
                          'この画面の評価ファイルは、まだありません。',
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '評価ファイルがある画面(押すと開く):',
                          style: theme.textTheme.bodySmall,
                        ),
                        for (final s in _all)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton(
                              onPressed: () => ref
                                  .read(rootRouterProvider)
                                  .go(s['path'] as String),
                              child: Text('${s['name']}  ${s['path']}'),
                            ),
                          ),
                      ] else if (_screens.length == 1)
                        Text(
                          '${_screens.first['name']}',
                          style: theme.textTheme.titleSmall,
                        )
                      else
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue:
                              _screens.any((s) => s['id'] == _screenId)
                              ? _screenId
                              : null,
                          decoration: const InputDecoration(
                            labelText: '画面',
                            isDense: true,
                          ),
                          items: [
                            for (final s in _screens)
                              DropdownMenuItem(
                                value: s['id'] as String,
                                child: Text(
                                  '${s['name']}  ${s['path']}',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (v) => setState(() {
                            _screenId = v;
                            _test = null;
                          }),
                        ),
                      if (d != null) _screenInfo(theme, d),
                      if (d != null) _autoResult(theme, d['id'] as String),
                      const Divider(),
                      if (d != null)
                        DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: tests.contains(_test) ? _test : null,
                          decoration: const InputDecoration(
                            labelText: 'テスト項目(名前)',
                            isDense: true,
                          ),
                          items: [
                            for (final t in tests)
                              DropdownMenuItem(
                                value: t,
                                child: Text(t, overflow: TextOverflow.ellipsis),
                              ),
                          ],
                          onChanged: (v) => setState(() => _test = v),
                        ),
                      if (d != null && _test != null) _testHistory(theme, d),
                      const SizedBox(height: 8),
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(value: gradeC, label: Text('C 問題なし')),
                          ButtonSegment(value: gradeNc, label: Text('NC 問題あり')),
                        ],
                        selected: {_grade},
                        onSelectionChanged: (s) =>
                            setState(() => _grade = s.first),
                      ),
                      if (_grade == gradeNc) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          children: [
                            for (final k in ncKinds)
                              FilterChip(
                                label: Text(k),
                                selected: _nc.contains(k),
                                onSelected: (v) => setState(
                                  () => v ? _nc.add(k) : _nc.remove(k),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _comment,
                          minLines: 4,
                          maxLines: 10,
                          decoration: const InputDecoration(
                            labelText: 'NC コメント(具体的な状態)',
                            alignLabelWithHint: true,
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          OutlinedButton.icon(
                            onPressed: _capture,
                            icon: const Icon(
                              Icons.photo_camera_outlined,
                              size: 18,
                            ),
                            label: Text(_shot == null ? '画面を撮る' : '撮り直す'),
                          ),
                          if (_shot != null)
                            TextButton(
                              onPressed: () => setState(() => _shot = null),
                              child: const Text('添付しない'),
                            ),
                        ],
                      ),
                      if (_shot != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Image.memory(
                            _shot!,
                            height: 90,
                            fit: BoxFit.contain,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (_message != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(_message!, style: theme.textTheme.bodySmall),
                ),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: widget.store == null ? null : _save,
                  child: const Text('保存(履歴に追記)'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// クリップボードへコピーする小さなボタン(NC のコメントに、モデルクラス名・プロパティ名を貼るため)。
/// 押すと 1.5 秒だけ印が変わる。
class _CopyButton extends StatefulWidget {
  const _CopyButton({required this.text, required this.tooltip});

  final String text;
  final String tooltip;

  @override
  State<_CopyButton> createState() => _CopyButtonState();
}

class _CopyButtonState extends State<_CopyButton> {
  bool _done = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.text));
    if (!mounted) return;
    setState(() => _done = true);
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _done = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: widget.tooltip,
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 24, height: 24),
      iconSize: 14,
      icon: Icon(_done ? Icons.check : Icons.copy),
      onPressed: _copy,
    );
  }
}
