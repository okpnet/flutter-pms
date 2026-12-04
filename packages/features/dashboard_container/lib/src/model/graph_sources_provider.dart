import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'graph_source.dart';

/// グラフの元の一覧。機能・アプリが提供して差し込む。既定は空。
final graphSourcesProvider = Provider<List<IGraphSource>>((ref) => const []);
