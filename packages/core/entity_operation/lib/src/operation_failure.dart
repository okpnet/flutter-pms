import 'package:entity_screens/entity_screens.dart';
import 'package:graphql/client.dart';

/// 操作の DB の関数が失敗したときの例外。DB の errcode(`OPR00`〜`OPR03`・`VIS05` など)を持つ。
///
/// 画面は [errcode] で表示する文を選ぶ(DB のエラーの文は、そのまま画面に出さない)。
class OperationFailure implements Exception {
  const OperationFailure(this.errcode, this.message);

  final String errcode;
  final String message;

  Map<String, Object?> toJson() => {'errcode': errcode, 'message': message};

  @override
  String toString() => 'OperationFailure($errcode): $message';
}

/// GraphQL の失敗を、errcode つきの [OperationFailure] にして投げる。失敗が無いときは何もしない。
///
/// errcode は、PostGraphile の `--extended-errors errcode` が `extensions.exception.errcode` に付ける。
/// errcode が無い失敗は、接続の失敗(`NETWORK`)として扱う。
void checkOperation(OperationException? exception) {
  if (exception == null) return;
  for (final error in exception.graphqlErrors) {
    final extensions = error.extensions ?? const {};
    final inner = extensions['exception'];
    final code =
        extensions['errcode'] ?? (inner is Map ? inner['errcode'] : null);
    if (code != null) throw OperationFailure('$code', error.message);
  }
  final link = exception.linkException;
  throw OperationFailure(
    'NETWORK',
    link == null ? '$exception' : '${link.originalException ?? link}',
  );
}

/// [OperationFailure] を、画面が扱える例外に変える。変えられない errcode は、そのまま投げ直す(画面は「保存に失敗しました」)。
///
/// OPR02(数量・引数の誤り)は、[quantityKey] の項目があれば、その項目のエラーにする。
Never translateOperationFailure(
  OperationFailure e, {
  String? quantityKey,
}) {
  if (e.errcode == 'OPR02' && quantityKey != null) {
    throw EntityValidationException({
      quantityKey: EntityFieldError.aboveMaximum,
    });
  }
  final kind = switch (e.errcode) {
    'OPR01' => EntityFailureKind.notFound,
    'OPR02' => EntityFailureKind.invalidInput,
    // 担当者・マスタが無い / 今の状態では実行できない
    'OPR00' || 'OPR03' => EntityFailureKind.notAllowed,
    'VIS05' => EntityFailureKind.noLocation,
    'NETWORK' => EntityFailureKind.unavailable,
    _ => null,
  };
  if (kind == null) throw e;
  throw EntityFailureException(kind);
}
