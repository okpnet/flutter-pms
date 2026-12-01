import 'package:flutter/foundation.dart';

/// 画面の状態と操作を持つ ViewModel の基底(MVVM の VM)。画面(View)の部品を知らない。
///
/// 状態が変わったら [notifyListeners] を呼ぶ(View が作り直される)。破棄したあとの通知は無視する
/// (非同期の処理が終わったときに画面が無くても落ちない)。時間のかかる処理は [runBusy] で包む。
/// パターン: Observer(ChangeNotifier)/ Template Method([runBusy])。
abstract class ViewModel extends ChangeNotifier {
  bool _disposed = false;
  int _busy = 0;
  Object? _error;

  /// 破棄済みか。
  bool get isDisposed => _disposed;

  /// [runBusy] の処理中か。
  bool get isBusy => _busy > 0;

  /// 直近の [runBusy] で起きた失敗(なければ null)。文字にするのは View(多言語のため)。
  Object? get error => _error;

  void clearError() {
    if (_error == null) return;
    _error = null;
    notifyListeners();
  }

  /// [action] を処理中の状態で実行する。失敗は例外にせず [error] に入れて null を返す(画面が落ちない)。
  @protected
  Future<T?> runBusy<T>(Future<T> Function() action) async {
    _busy++;
    _error = null;
    notifyListeners();
    try {
      return await action();
    } on Object catch (e) {
      _error = e;
      return null;
    } finally {
      _busy--;
      notifyListeners();
    }
  }

  @override
  void notifyListeners() {
    if (_disposed) return;
    super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// ViewModel の操作(ボタンなどに結び付ける)。実行できるか・実行中かを持つ。
///
/// 実行中は重ねて実行しない。失敗は [lastError] に入れる(例外にしない)。
/// 実行できる条件([canRun])が変わったときは、[refresh] で View に知らせる。
/// パターン: Command(操作をオブジェクトにする)。
class ViewAction extends ChangeNotifier {
  // ignore: prefer_initializing_formals
  ViewAction(this._run, {bool Function()? canRun}) : _canRun = canRun;

  /// 同期の操作。
  factory ViewAction.sync(void Function() run, {bool Function()? canRun}) =>
      ViewAction(() async => run(), canRun: canRun);

  final Future<void> Function() _run;
  final bool Function()? _canRun;
  bool _running = false;
  bool _disposed = false;
  Object? _lastError;

  bool get isRunning => _running;
  Object? get lastError => _lastError;

  /// 今、実行できるか(実行中でなく、条件を満たす)。
  bool get canExecute => !_running && (_canRun?.call() ?? true);

  Future<void> execute() async {
    if (!canExecute) return;
    _running = true;
    _lastError = null;
    _notify();
    try {
      await _run();
    } on Object catch (e) {
      _lastError = e;
    } finally {
      _running = false;
      _notify();
    }
  }

  /// 条件([canRun])の元が変わったことを知らせる。
  void refresh() => _notify();

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
