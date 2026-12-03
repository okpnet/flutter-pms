import 'package:flutter/material.dart' show Brightness;
import 'package:flutter_test/flutter_test.dart';
import 'package:graph_provider/graph_provider.dart';
import 'package:theme_lib/theme_lib.dart';

// すべてのテーマに、グラフ(graph_provider)の見た目が入る。色は配色(ColorScheme)から作る。

void main() {
  test('組み込みのテーマ(ライト・ダーク)に GraphTheme が入り、色は配色に従う', () {
    for (final def in builtInThemes) {
      for (final mode in [Brightness.light, Brightness.dark]) {
        final theme = ThemeBuilder.build(def, mode);
        final graph = theme.extension<GraphTheme>();
        expect(graph, isNotNull, reason: '${def.id} $mode');
        expect(graph!.palette.first, theme.colorScheme.primary);
        expect(graph.gridColor, theme.colorScheme.outlineVariant);
        expect(theme.extension<AppColors>(), isNotNull);
      }
    }
  });
}
