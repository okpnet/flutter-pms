import 'package:barcode/barcode.dart';

import '../model/report_element.dart';
import 'barcode_kind.dart';

/// バーコードの黒い 1 本(要素の左上からの位置と大きさ。mm)。
class BarRect {
  const BarRect(this.left, this.top, this.width, this.height);

  final double left;
  final double top;
  final double width;
  final double height;
}

/// バーコードの描画結果(画面と PDF が同じ値で描く)。
class BarcodeDrawing {
  const BarcodeDrawing({
    required this.bars,
    required this.text,
    required this.textTopMm,
    required this.textHeightMm,
    required this.valid,
    required this.shrunk,
  });

  /// 黒い部分の一覧(要素の左上からの mm)。データが書き込めないときは空。
  final List<BarRect> bars;

  /// 人が読める文字(データそのもの)。出さないときは空。
  final String text;
  final double textTopMm;
  final double textHeightMm;

  /// データがこのバーコードで書き込めるか。
  final bool valid;

  /// 固定の大きさ(最大文字数)に収まらず、縮めて描いたか。
  final bool shrunk;
}

/// バーコードの大きさと描画の計算(画面と PDF で共通)。
///
/// 大きさの決め方は 2 つ([ReportElement.barcodeFit]):
/// - **最大文字数で固定**(既定): 最大文字数([ReportElement.maxLength])と 1 モジュールの幅([ReportElement.moduleWidthMm])から、
///   絵の大きさが決まる([naturalSize])。1 次元は幅が、2 次元(QR・DataMatrix)は縦横が変わる。実際のデータが短くても大きさは変わらない
///   (空きは [ReportElement.align] の位置に寄せる)。長すぎるときは、箱に収まるよう縮めて描く(検査が知らせる)。
/// - **箱に合わせる**: 要素の幅・高さの箱いっぱいに、バーコード側を拡縮する(2 次元は正方形を保つ)。
class BarcodeLayout {
  const BarcodeLayout._();

  /// 人が読める文字の高さ(mm)。文字の大きさ(pt)から決める。
  static double textHeightMm(ReportElement e) =>
      e.showText ? e.fontSize * 0.3528 * 1.3 : 0;

  /// [data] を書き込めるか。
  static bool isValid(BarcodeKind kind, String data) =>
      data.isNotEmpty && kind.engine.isValid(data);

  /// [data] のモジュール数(余白を含まない)。書き込めないときは 0。
  static int modulesOf(BarcodeKind kind, String data) {
    if (!isValid(kind, data)) return 0;
    const w = 10000.0;
    final bars = kind.engine
        .make(data, width: w, height: kind.is2D ? w : 100)
        .whereType<BarcodeBar>()
        .where((b) => b.black);
    var unit = double.infinity;
    for (final b in bars) {
      if (b.width > 0 && b.width < unit) unit = b.width;
      if (kind.is2D && b.height > 0 && b.height < unit) unit = b.height;
    }
    return unit.isInfinite ? 0 : (w / unit).round();
  }

  /// 最大 [length] 文字のときのモジュール数(余白を含まない)。
  static int modulesForLength(BarcodeKind kind, int length) =>
      modulesOf(kind, kind.worstCase(length));

  /// 最大文字数で固定したときの、箱の大きさ(mm)。1 次元は、幅だけが変わる(高さは [ReportElement.h])。
  static ({double w, double h}) naturalSize(ReportElement e) {
    final kind = e.barcodeKind;
    final total = modulesForLength(kind, e.maxLength) + 2 * kind.quietModules;
    final w = total * e.moduleWidthMm;
    return kind.is2D ? (w: w, h: w + textHeightMm(e)) : (w: w, h: e.h);
  }

  /// 最大文字数で固定のバーコードは、箱の大きさを [naturalSize] にそろえた要素を返す(それ以外の要素・箱に合わせるバーコードは、そのまま)。
  /// 幅は常に、2 次元は高さも計算で決まる。
  static ReportElement normalize(ReportElement e) {
    if (e.kind != ElementKind.barcode || e.barcodeFit) return e;
    final size = naturalSize(e);
    double round(double v) => (v * 100).roundToDouble() / 100;
    return e.copyWith(w: round(size.w), h: round(size.h));
  }

  /// 要素の箱([ReportElement.w] × [ReportElement.h])の中での、[data] の描画。
  static BarcodeDrawing layout(ReportElement e, String data) {
    final kind = e.barcodeKind;
    final textH = textHeightMm(e);
    final text = e.showText ? data : '';
    if (!isValid(kind, data)) {
      return BarcodeDrawing(
        bars: const [],
        text: text,
        textTopMm: 0,
        textHeightMm: textH,
        valid: false,
        shrunk: false,
      );
    }
    final quiet = kind.quietModules;
    final modules = modulesOf(kind, data);
    final totalModules = modules + 2 * quiet;
    final areaW = e.w;
    final areaH = (e.h - textH).clamp(0.5, double.infinity).toDouble();
    final side = areaW < areaH ? areaW : areaH;

    // 1 モジュールの幅(mm)
    final fitUnit = (kind.is2D ? side : areaW) / totalModules;
    final fixedTotal =
        modulesForLength(kind, e.maxLength) + 2 * quiet; // 固定のときの余白を含むモジュール数
    final wanted = e.barcodeFit ? fitUnit : e.moduleWidthMm;
    // 固定でも、箱に収まらない(データが長い・箱が小さい)ときは縮める
    final unit = wanted < fitUnit ? wanted : fitUnit;
    final shrunk = !e.barcodeFit && wanted > fitUnit + 1e-9;

    final drawnW = unit * modules; // 余白を除く絵の幅
    final boxW = e.barcodeFit ? areaW : (kind.is2D ? side : areaW);
    // 絵(余白を含む幅 = unit * totalModules)を、固定の幅(fixedTotal)の中で、align の位置に寄せる
    final frameW = e.barcodeFit
        ? (kind.is2D ? side : areaW)
        : (unit * fixedTotal < boxW ? unit * fixedTotal : boxW);
    final free = (frameW - unit * totalModules).clamp(0, double.infinity);
    final shift = switch (e.align) {
      TextAlignment.left => 0.0,
      TextAlignment.center => free / 2,
      TextAlignment.right => free.toDouble(),
    };
    final originX =
        (kind.is2D ? (areaW - frameW) / 2 : 0) + shift + quiet * unit;
    final barH = kind.is2D ? drawnW : areaH;
    final originY = kind.is2D ? (areaH - drawnW) / 2 : 0.0;

    final bars = <BarRect>[];
    for (final b in kind.engine
        .make(data, width: drawnW, height: barH)
        .whereType<BarcodeBar>()) {
      if (!b.black) continue;
      bars.add(BarRect(originX + b.left, originY + b.top, b.width, b.height));
    }
    return BarcodeDrawing(
      bars: bars,
      text: text,
      textTopMm: areaH,
      textHeightMm: textH,
      valid: true,
      shrunk: shrunk,
    );
  }
}
