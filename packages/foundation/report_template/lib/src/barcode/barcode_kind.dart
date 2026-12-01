import 'package:barcode/barcode.dart';

/// 帳票で選べる主なバーコード。
enum BarcodeKind {
  code128,
  code39,
  ean13,
  ean8,
  upcA,
  itf,
  qrCode,
  dataMatrix;

  /// 2 次元か(正方形の絵になる)。
  bool get is2D => this == qrCode || this == dataMatrix;

  /// 数字だけか。
  bool get numericOnly =>
      this == ean13 || this == ean8 || this == upcA || this == itf;

  /// 文字数が決まっているか(`ean13` = 13 桁、`ean8` = 8 桁、`upcA` = 12 桁。最後の 1 桁は、省くと自動で付く)。
  int? get fixedLength => switch (this) {
    ean13 => 13,
    ean8 => 8,
    upcA => 12,
    _ => null,
  };

  Barcode get engine => switch (this) {
    code128 => Barcode.code128(),
    code39 => Barcode.code39(),
    ean13 => Barcode.ean13(),
    ean8 => Barcode.ean8(),
    upcA => Barcode.upcA(),
    itf => Barcode.itf(),
    qrCode => Barcode.qrCode(),
    dataMatrix => Barcode.dataMatrix(),
  };

  /// 余白(クワイエットゾーン)の幅(モジュール数。左右・2 次元は上下も)。読み取りに必要なため、絵の大きさに含める。
  int get quietModules => is2D ? 4 : 10;

  /// 最大 [length] 文字で、いちばん幅を取るデータ(大きさの計算に使う)。
  String worstCase(int length) {
    final n = length < 1 ? 1 : length;
    return switch (this) {
      ean13 => '490123456789',
      ean8 => '4901234',
      upcA => '49012345678',
      itf => '0' * (n.isEven ? n : n + 1),
      code39 => 'A' * n,
      code128 => 'A' * n,
      qrCode || dataMatrix => 'a' * n,
    };
  }
}
