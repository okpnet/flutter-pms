/// 用紙の大きさ(縦置きの幅 × 高さ。mm)。
enum PaperSize {
  a3(297, 420),
  a4(210, 297),
  a5(148, 210),
  b4(257, 364),
  b5(182, 257),
  letter(215.9, 279.4);

  const PaperSize(this.widthMm, this.heightMm);

  final double widthMm;
  final double heightMm;
}

/// 用紙の設定(用紙・向き・余白)。値オブジェクト(Value Object)。
///
/// 要素の位置は、用紙の左上を原点とする mm。余白は、印刷できる範囲の目安(デザイナーの枠線と検査に使い、描画は切らない)。
class PageSetup {
  const PageSetup({
    this.paper = PaperSize.a4,
    this.landscape = false,
    this.marginMm = 10,
  });

  factory PageSetup.fromJson(Map<String, Object?> json) => PageSetup(
    paper: PaperSize.values.firstWhere(
      (p) => p.name == json['paper'],
      orElse: () => PaperSize.a4,
    ),
    landscape: json['landscape'] == true,
    marginMm: (json['marginMm'] as num?)?.toDouble() ?? 10,
  );

  final PaperSize paper;
  final bool landscape;
  final double marginMm;

  /// 向きを反映した幅(mm)。
  double get widthMm => landscape ? paper.heightMm : paper.widthMm;

  /// 向きを反映した高さ(mm)。
  double get heightMm => landscape ? paper.widthMm : paper.heightMm;

  PageSetup copyWith({PaperSize? paper, bool? landscape, double? marginMm}) =>
      PageSetup(
        paper: paper ?? this.paper,
        landscape: landscape ?? this.landscape,
        marginMm: marginMm ?? this.marginMm,
      );

  Map<String, Object?> toJson() => {
    'paper': paper.name,
    'landscape': landscape,
    'marginMm': marginMm,
  };

  @override
  bool operator ==(Object other) =>
      other is PageSetup &&
      other.paper == paper &&
      other.landscape == landscape &&
      other.marginMm == marginMm;

  @override
  int get hashCode => Object.hash(paper, landscape, marginMm);
}
