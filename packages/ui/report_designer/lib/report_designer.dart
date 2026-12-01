/// 帳票のデザイナー(GUI)。単体のアプリ(`ReportDesignerApp`)にも、アプリの中の 1 画面(`ReportDesignerHost`)にも使う。
///
/// 画面(`DesignerScreen`)と処理(`DesignerViewModel`)は分かれ、ファイルの出し入れは窓口(`ReportFiles`)の後ろにある。
library;

export 'src/app/designer_labels.dart' show designerLabels;
export 'src/app/report_designer_app.dart';
export 'src/io/report_files.dart';
export 'src/view/designer_screen.dart' show DesignerScreen;
export 'src/view_model/designer_view_model.dart';
