import 'package:app_shell/app_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

AppMenu _menu(List<String> selected) => AppMenu(
  topItems: [
    AppMenuItem(
      id: 'home',
      label: 'ダッシュボード',
      icon: Icons.home,
      onSelected: () => selected.add('home'),
    ),
  ],
  groups: [
    AppMenuGroup(
      id: 'system',
      label: 'システム',
      icon: Icons.storage,
      items: [
        AppMenuItem(
          id: 'unit',
          label: '単位',
          selected: true,
          onSelected: () => selected.add('unit'),
        ),
      ],
    ),
  ],
);

Widget _frame({
  required List<String> selected,
  AppUser? user = const AppUser(name: '鈴木 一郎', role: '生産管理部'),
  bool iconOnly = false,
  List<UserMenuAction> actions = const [],
}) => MaterialApp(
  home: MultiMainFrame(
    title: '生産管理',
    menu: _menu(selected),
    user: user,
    userActions: actions,
    sidebarIconOnly: iconOnly,
    body: const Center(child: Text('本文')),
  ),
);

Future<void> _size(WidgetTester tester, double width) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('PC: 通常のサイドバー(項目名つき)とユーザーを表示する', (tester) async {
    await _size(tester, 1400);
    final selected = <String>[];
    await tester.pumpWidget(_frame(selected: selected));
    expect(find.text('生産管理'), findsOneWidget);
    expect(find.text('ダッシュボード'), findsOneWidget);
    expect(find.text('システム'), findsOneWidget);
    // 選択中の項目があるグループは開いている
    expect(find.text('単位'), findsOneWidget);
    expect(find.text('鈴木 一郎'), findsOneWidget);
    expect(find.text('生産管理部'), findsOneWidget);
    expect(find.byIcon(Icons.menu), findsNothing);

    await tester.tap(find.text('単位'));
    expect(selected, ['unit']);
  });

  testWidgets('タブレット: アイコンだけのサイドバー', (tester) async {
    await _size(tester, 900);
    await tester.pumpWidget(_frame(selected: []));
    expect(find.text('ダッシュボード'), findsNothing);
    expect(find.byIcon(Icons.home), findsOneWidget);
    expect(find.byIcon(Icons.storage), findsOneWidget);
    expect(find.byIcon(Icons.menu), findsNothing);
  });

  testWidgets('設定でアイコンだけにできる(PC)', (tester) async {
    await _size(tester, 1400);
    await tester.pumpWidget(_frame(selected: [], iconOnly: true));
    expect(find.text('ダッシュボード'), findsNothing);
    expect(find.byIcon(Icons.home), findsOneWidget);
  });

  testWidgets('モバイル: サイドバーを隠し、ハンバーガーで同じメニューを開く', (tester) async {
    await _size(tester, 400);
    final selected = <String>[];
    await tester.pumpWidget(_frame(selected: selected));
    expect(find.text('ダッシュボード'), findsNothing);
    expect(find.byIcon(Icons.menu), findsOneWidget);
    // モバイルではユーザー名を隠し、顔写真(頭文字)だけを表示する
    expect(find.text('鈴木 一郎'), findsNothing);

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    expect(find.text('ダッシュボード'), findsOneWidget);
    await tester.tap(find.text('ダッシュボード'));
    await tester.pumpAndSettle();
    expect(selected, ['home']);
    // 項目を選ぶと閉じる
    expect(find.text('ダッシュボード'), findsNothing);
  });

  testWidgets('ログインしていない(ユーザーが無い)ときは、メニューもユーザーも出さない', (tester) async {
    await _size(tester, 1400);
    await tester.pumpWidget(_frame(selected: [], user: null));
    expect(find.text('生産管理'), findsOneWidget);
    expect(find.text('ダッシュボード'), findsNothing);
    expect(find.text('鈴木 一郎'), findsNothing);
    expect(find.text('本文'), findsOneWidget);
  });

  testWidgets('ユーザーメニューから設定などを選べる', (tester) async {
    await _size(tester, 1400);
    final done = <String>[];
    await tester.pumpWidget(
      _frame(
        selected: [],
        actions: [
          UserMenuAction(
            label: '設定',
            icon: Icons.settings,
            onSelected: () => done.add('settings'),
          ),
        ],
      ),
    );
    await tester.tap(find.text('鈴木 一郎'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('設定'));
    await tester.pumpAndSettle();
    expect(done, ['settings']);
  });

  testWidgets('ユーザーメニューのアイコンは、タイトルバーの白ではなく、テーマの色になる', (tester) async {
    await _size(tester, 1400);
    await tester.pumpWidget(
      _frame(selected: [], actions: [UserMenuAction(label: '設定', icon: Icons.settings, onSelected: () {})]),
    );
    await tester.tap(find.text('鈴木 一郎'));
    await tester.pumpAndSettle();
    final icon = tester.widget<Icon>(find.widgetWithIcon(Row, Icons.settings).evaluate().isEmpty
        ? find.byIcon(Icons.settings).last
        : find.byIcon(Icons.settings).last);
    final scheme = Theme.of(tester.element(find.text('設定').last)).colorScheme;
    expect(icon.color, scheme.onSurface);
    expect(icon.color, isNot(scheme.onPrimary));
  });

  testWidgets('シングルメインフレームはサイドバーを持たない', (tester) async {
    await _size(tester, 1400);
    await tester.pumpWidget(
      const MaterialApp(
        home: SingleMainFrame(title: '生産管理', body: Text('ログイン')),
      ),
    );
    expect(find.text('ログイン'), findsOneWidget);
    expect(find.byType(SideBar), findsNothing);
  });

  group('UserContainer', () {
    const user = AppUser(name: '鈴木 一郎', role: '課長', heading: '生産管理部');
    final actions = [UserMenuAction(label: '設定', onSelected: () {})];
    Widget host(Widget child) => MaterialApp(
      home: Scaffold(body: Center(child: child)),
    );
    double radius(WidgetTester t) =>
        t.widget<CircleAvatar>(find.byType(CircleAvatar)).radius!;

    testWidgets('small: 顔写真のみ。▼を出さず、タップでメニュー', (tester) async {
      await tester.pumpWidget(
        host(
          UserContainer(
            user: user,
            size: UserContainerSize.small,
            actions: actions,
          ),
        ),
      );
      expect(find.text('鈴木 一郎'), findsNothing);
      expect(find.byIcon(Icons.arrow_drop_down), findsNothing);
      await tester.tap(find.byType(CircleAvatar));
      await tester.pumpAndSettle();
      expect(find.text('設定'), findsOneWidget);
    });

    testWidgets('medium: 見出し・タイトル・サブタイトル。空は出さない。メニューがあるときだけ▼', (tester) async {
      await tester.pumpWidget(
        host(UserContainer(user: user, actions: actions)),
      );
      expect(find.text('生産管理部'), findsOneWidget);
      expect(find.text('鈴木 一郎'), findsOneWidget);
      expect(find.text('課長'), findsOneWidget);
      expect(find.byIcon(Icons.arrow_drop_down), findsOneWidget);

      await tester.pumpWidget(
        host(const UserContainer(user: AppUser(name: '鈴木 一郎'))),
      );
      expect(find.text('鈴木 一郎'), findsOneWidget);
      expect(find.text('課長'), findsNothing);
      expect(find.text('生産管理部'), findsNothing);

      await tester.pumpWidget(host(const UserContainer(user: user)));
      expect(find.byIcon(Icons.arrow_drop_down), findsNothing);
      expect(find.byType(PopupMenuButton<UserMenuAction>), findsNothing);
    });

    testWidgets('large: 大きな顔写真と詳細。操作はメニューではなくボタン', (tester) async {
      await tester.pumpWidget(host(const UserContainer(user: user)));
      final medium = radius(tester);
      await tester.pumpWidget(
        host(
          UserContainer(
            user: user,
            size: UserContainerSize.large,
            actions: actions,
            detail: (context, u) => Text('詳細:${u.name}'),
          ),
        ),
      );
      expect(radius(tester), greaterThan(medium));
      expect(find.text('詳細:鈴木 一郎'), findsOneWidget);
      expect(find.text('生産管理部'), findsOneWidget);
      expect(find.byType(PopupMenuButton<UserMenuAction>), findsNothing);
      expect(find.byIcon(Icons.arrow_drop_down), findsNothing);
      expect(find.widgetWithText(OutlinedButton, '設定'), findsOneWidget);
    });

    Widget large(double width, {AlignmentGeometry? align, AppUser u = user}) =>
        host(
          SizedBox(
            width: width,
            child: UserContainer(
              user: u,
              size: UserContainerSize.large,
              actions: actions,
              detail: (context, _) => const Text('詳細'),
              detailAlignment: align ?? Alignment.center,
            ),
          ),
        );

    testWidgets('large: 広いときは左に顔写真・右にラベル群', (tester) async {
      await tester.pumpWidget(large(400));
      final avatar = tester.getRect(find.byType(CircleAvatar));
      final name = tester.getRect(find.text('鈴木 一郎'));
      expect(name.left, greaterThan(avatar.right));
    });

    testWidgets('large: 狭いときは顔写真の下へ回り込み、顔写真は縮まない', (tester) async {
      await tester.pumpWidget(large(400));
      final wide = tester.getSize(find.byType(CircleAvatar));
      await tester.pumpWidget(large(200));
      final avatar = tester.getRect(find.byType(CircleAvatar));
      expect(avatar.size, wide);
      expect(
        tester.getRect(find.text('鈴木 一郎')).top,
        greaterThanOrEqualTo(avatar.bottom),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('large: 長いラベルは省略し、あふれない', (tester) async {
      await tester.pumpWidget(
        large(
          260,
          u: AppUser(name: '長い名前' * 30, role: '課長', heading: '部' * 80),
        ),
      );
      expect(tester.takeException(), isNull);
      final text = tester.widget<Text>(find.textContaining('長い名前').first);
      expect(text.overflow, TextOverflow.ellipsis);
      expect(text.maxLines, 1);
    });

    testWidgets('large: 詳細の寄せを指定できる(左・右)', (tester) async {
      await tester.pumpWidget(large(400, align: Alignment.centerLeft));
      final left = tester.getRect(find.text('詳細')).left;
      await tester.pumpWidget(large(400, align: Alignment.centerRight));
      final right = tester.getRect(find.text('詳細')).left;
      expect(right, greaterThan(left));
    });

    testWidgets('タイトルバーの表示パターンは提供者(userSize)が決められる', (tester) async {
      Widget bar(UserContainerSize? s) => MaterialApp(
        home: Scaffold(
          appBar: AppTitleBar(title: 't', user: user, userSize: s),
        ),
      );
      await tester.pumpWidget(bar(null));
      expect(find.text('鈴木 一郎'), findsOneWidget); // 既定は medium
      await tester.pumpWidget(bar(UserContainerSize.small));
      expect(find.text('鈴木 一郎'), findsNothing);
    });

    test('顔写真の大きさの順: small < medium < large', () {
      double r(UserContainerSize s) => UserContainer.avatarRadius(s);
      expect(r(UserContainerSize.small), lessThan(r(UserContainerSize.medium)));
      expect(r(UserContainerSize.medium), lessThan(r(UserContainerSize.large)));
    });
  });
}
