# trade_return_example

返品 のビジュアルテスト(Windows 向け)。本番のアプリ(`apps/pms_app`)と同じ配線で、この機能と、操作を足す先の台帳の機能を起動して画面を確認する。

```powershell
cd packages/features/trade_return/example
flutter run -d windows
flutter test        # 起動と台帳の表示の確認
```
