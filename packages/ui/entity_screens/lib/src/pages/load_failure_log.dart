import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logger_provider/logger_provider.dart';

/// 画面が読み込みに失敗したとき、原因をログに残す(画面には「読み込めません」とだけ出すため)。
///
/// ロガーは Riverpod の [loggerProvider](アプリ全体で同じもの)から引く。[ProviderScope] が無い画面
/// (テストなど)では何もしない。同じエラーのオブジェクトは、再描画のたびに 1 度だけ残す。
/// ログの先頭は `[entity_screens]`(この部品の失敗と、アプリ・他の機能の失敗を見分けるため)。
void logLoadFailure(
  BuildContext context,
  String screen,
  Object? error, [
  StackTrace? trace,
]) {
  if (error == null) return;
  try {
    if (_logged[error] == true) return;
    _logged[error] = true;
    ProviderScope.containerOf(context, listen: false)
        .read(loggerProvider)
        .error(
          '[entity_screens] 読み込みに失敗しました: $screen',
          ex: error,
          trace: trace ?? StackTrace.current,
        );
  } catch (_) {
    // ロガーを引けない(ProviderScope が無い・Expando に載せられない値)ときは残さない。
  }
}

final Expando<bool> _logged = Expando<bool>('entity_screens.loadFailure');
