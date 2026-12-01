import 'package:flutter/material.dart';

/// 入力を確定したとき(Enter・フォーカスが外れたとき)だけ値を渡す文字の入力欄。
///
/// 1 文字ごとに Undo の履歴が増えないようにするため。外から値が変わったとき(Undo など)は、入力中でなければ表示を合わせる。
class CommitTextField extends StatefulWidget {
  const CommitTextField({
    super.key,
    required this.value,
    required this.onCommit,
    this.label,
    this.hint,
    this.minLines = 1,
    this.maxLines = 1,
    this.error,
    this.numeric = false,
    this.dense = true,
    this.readOnly = false,
  });

  final String value;
  final ValueChanged<String> onCommit;
  final String? label;
  final String? hint;
  final int minLines;
  final int maxLines;
  final String? error;
  final bool numeric;
  final bool dense;

  /// 読み取り専用(編集できない項目。値は出す)。
  final bool readOnly;

  @override
  State<CommitTextField> createState() => _CommitTextFieldState();
}

class _CommitTextFieldState extends State<CommitTextField> {
  late final TextEditingController _controller = TextEditingController(text: widget.value);
  late final FocusNode _focus = FocusNode()..addListener(_onFocus);

  void _onFocus() {
    if (!_focus.hasFocus) _commit();
  }

  void _commit() {
    if (_controller.text != widget.value) widget.onCommit(_controller.text);
  }

  @override
  void didUpdateWidget(CommitTextField old) {
    super.didUpdateWidget(old);
    if (!_focus.hasFocus && _controller.text != widget.value) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _controller,
    focusNode: _focus,
    readOnly: widget.readOnly,
    minLines: widget.minLines,
    maxLines: widget.maxLines,
    keyboardType: widget.numeric
        ? const TextInputType.numberWithOptions(decimal: true, signed: true)
        : null,
    decoration: InputDecoration(
      labelText: widget.label,
      hintText: widget.hint,
      errorText: widget.error,
      isDense: widget.dense,
      border: const OutlineInputBorder(),
      filled: widget.readOnly,
      suffixIcon: widget.readOnly ? const Icon(Icons.lock_outline, size: 14) : null,
    ),
    onSubmitted: widget.maxLines == 1 ? (_) => _commit() : null,
  );
}

/// 数値の入力欄(確定のとき、数として読めたものだけ渡す)。
class NumberField extends StatelessWidget {
  const NumberField({
    super.key,
    required this.value,
    required this.onCommit,
    required this.label,
    this.readOnly = false,
  });

  final double value;
  final bool readOnly;
  final ValueChanged<double> onCommit;
  final String label;

  static String _text(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');

  @override
  Widget build(BuildContext context) => CommitTextField(
    value: _text(value),
    label: label,
    numeric: true,
    readOnly: readOnly,
    onCommit: (s) {
      final v = double.tryParse(s.trim());
      if (v != null) onCommit(v);
    },
  );
}
