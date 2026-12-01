import 'package:flutter/material.dart';
import 'package:localized_values/localized_values.dart';
import 'package:screen_mvvm/screen_mvvm.dart';
import 'package:theme_lib/theme_lib.dart' show ThemeBuilder, openDesignTheme;

import '../view/designer_screen.dart';
import '../view_model/designer_view_model.dart';

/// 帳票のデザイナーを、アプリの中の 1 画面として組み込む部品(MaterialApp を持たない)。
///
/// 組み込み側が [viewModel] で ViewModel を作って渡す(ファイルの窓口 `ReportFiles`・フォントを決めるのは組み込み側)。
/// 画面の固定ラベルは、このデザイナーの言語の選択(ViewModel の `uiLanguage`)に従い、[labels] を渡せば差し替えられる。
/// 組み込み側のアプリの枠(`Material`・`Theme`)の中に置く。
class ReportDesignerHost extends StatelessWidget {
  const ReportDesignerHost({super.key, required this.labels, required this.viewModel});

  final LabelCatalog labels;
  final DesignerViewModel Function() viewModel;

  @override
  Widget build(BuildContext context) => ViewModelScope<DesignerViewModel>(
    create: viewModel,
    child: Builder(
      builder: (context) {
        final vm = ViewModelScope.of<DesignerViewModel>(context, listen: false);
        return ListenableBuilder(
          listenable: vm,
          builder: (context, _) => LabelScope(
            catalog: labels,
            language: vm.uiLanguage,
            child: const Material(type: MaterialType.transparency, child: DesignerScreen()),
          ),
        );
      },
    ),
  );
}

/// 帳票のデザイナーの単体のアプリ(`tools/report_designer` が起動する)。
class ReportDesignerApp extends StatelessWidget {
  const ReportDesignerApp({super.key, required this.labels, required this.viewModel});

  final LabelCatalog labels;
  final DesignerViewModel Function() viewModel;

  @override
  Widget build(BuildContext context) => ViewModelScope<DesignerViewModel>(
    create: viewModel,
    child: Builder(
      builder: (context) {
        final vm = ViewModelScope.of<DesignerViewModel>(context, listen: false);
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: labels.resolve('app.title', 'ja'),
          theme: ThemeBuilder.build(openDesignTheme, Brightness.light),
          darkTheme: ThemeBuilder.build(openDesignTheme, Brightness.dark),
          builder: (context, child) => ListenableBuilder(
            listenable: vm,
            builder: (context, _) => LabelScope(
              catalog: labels,
              language: vm.uiLanguage,
              child: child ?? const SizedBox.shrink(),
            ),
          ),
          home: const Scaffold(body: DesignerScreen()),
        );
      },
    ),
  );
}
