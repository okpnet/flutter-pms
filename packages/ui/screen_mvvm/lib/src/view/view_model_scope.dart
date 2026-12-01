import 'package:flutter/material.dart';

import '../design/screen_design.dart';
import '../view_model/view_model.dart';

/// ViewModel を作って(または受け取って)、下の画面へ渡す。作ったものは、画面が無くなるときに破棄する。
///
/// 画面は [of] で ViewModel を引く(`listen: true` なら、通知のたびに作り直される)。
/// パターン: Dependency Injection(ViewModel を外から渡す)/ Service Locator ではなく、木の上から渡す。
class ViewModelScope<VM extends ViewModel> extends StatefulWidget {
  /// ViewModel を作る(このスコープが破棄する)。
  const ViewModelScope({super.key, required VM Function() create, required this.child})
    // ignore: prefer_initializing_formals
    : create = create,
      value = null;

  /// 作ってある ViewModel を渡す(破棄は呼び出し側)。
  const ViewModelScope.value({super.key, required VM value, required this.child})
    // ignore: prefer_initializing_formals
    : value = value,
      create = null;

  final VM Function()? create;
  final VM? value;
  final Widget child;

  static VM of<VM extends ViewModel>(BuildContext context, {bool listen = true}) {
    final inherited = listen
        ? context.dependOnInheritedWidgetOfExactType<_ViewModelInherited<VM>>()
        : context.getInheritedWidgetOfExactType<_ViewModelInherited<VM>>();
    if (inherited == null) {
      throw FlutterError(
        'ViewModelScope<$VM> が上に見つかりません。画面を ViewModelScope(または ScreenBinder)で包んでください。',
      );
    }
    return inherited.notifier!;
  }

  @override
  State<ViewModelScope<VM>> createState() => _ViewModelScopeState<VM>();
}

class _ViewModelScopeState<VM extends ViewModel> extends State<ViewModelScope<VM>> {
  late VM _vm = widget.value ?? widget.create!();

  @override
  void didUpdateWidget(ViewModelScope<VM> old) {
    super.didUpdateWidget(old);
    if (widget.value != null && !identical(widget.value, _vm)) _vm = widget.value!;
  }

  @override
  void dispose() {
    if (widget.create != null) _vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _ViewModelInherited<VM>(notifier: _vm, child: widget.child);
}

class _ViewModelInherited<VM extends ViewModel> extends InheritedNotifier<VM> {
  const _ViewModelInherited({required VM super.notifier, required super.child});
}

/// 画面(View)の基底。ViewModel とデザインを受け取って組み立てるだけで、状態・処理は持たない。
///
/// 利用する側は、`ViewModelScope`(または [ScreenBinder])の下に置く。
abstract class ScreenView<VM extends ViewModel> extends StatelessWidget {
  const ScreenView({super.key});

  Widget buildView(BuildContext context, VM vm, ScreenDesign design);

  @override
  Widget build(BuildContext context) => buildView(
    context,
    ViewModelScope.of<VM>(context),
    ScreenDesign.of(context),
  );
}

/// ViewModel を作り、関数で書いた画面に結び付ける(クラスを作るほどでない画面用)。
class ScreenBinder<VM extends ViewModel> extends StatelessWidget {
  const ScreenBinder({super.key, required this.create, required this.builder});

  final VM Function() create;
  final Widget Function(BuildContext context, VM vm, ScreenDesign design) builder;

  @override
  Widget build(BuildContext context) => ViewModelScope<VM>(
    create: create,
    child: Builder(
      builder: (context) => builder(
        context,
        ViewModelScope.of<VM>(context),
        ScreenDesign.of(context),
      ),
    ),
  );
}
