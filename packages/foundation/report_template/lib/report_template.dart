/// 帳票の定義(用紙・要素・固定ラベルの多言語・表)と、データを差し込んだ PDF の出力(画面を持たない純 Dart)。
///
/// 定義は JSON([ReportTemplate])。文字は [ReportResolver] が決め、PDF は [ReportPdfRenderer] が作る。
/// 使い方は `doc/contents/usage.md`。
library;

export 'src/barcode/barcode_kind.dart';
export 'src/barcode/barcode_layout.dart';
export 'src/data/data_path.dart';
export 'src/data/report_input.dart';
export 'src/data/value_format.dart';
export 'src/model/data_key.dart';
export 'src/model/paper.dart';
export 'src/model/report_element.dart';
export 'src/model/report_template.dart';
export 'src/render/report_pdf_renderer.dart';
export 'src/render/report_resolver.dart';
export 'src/sample/sample_templates.dart';
export 'src/validation/report_validator.dart';
