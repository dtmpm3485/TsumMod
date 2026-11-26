# AUTOCAT JP — TsumMod UI Preview

Objective-C++ / UIKit の独立したローカルUIテストアプリです。既存の [modmenu](https://github.com/dtmpm3485/modmenu/blob/main/modmenu.mm)（blob `dfcf4946ac8dd73ceed26664178b4a3eb7a2bc0a`）の配色、340ptパネル、角丸、ぼかし、ドラッグ可能なランチャー、設定保存の構成を参考にしています。

- コイン指定：0〜100,000,000の整数。ONのときだけローカルのサンプルリザルトに適用します。OFFは100。
- 機能保持：ONで保存、OFFで保存済み設定を削除します。次回起動は初期値（保持ON、コイン指定OFF、5コイン）です。
- ログアウト：無効のプレースホルダー。
- 画面収録時の保護：収録検知中、またはアプリが非アクティブな間にカバーを表示します。通常のスクリーンショットを禁止する機能ではありません。非公開UIKit APIは使いません。

実際のゲームのバイナリ、通信、アカウント、通貨には接続しません。IPAおよび署名情報は含めません。

## ビルド（macOS、Xcode、iOS Simulator SDK）

```sh
bash build.sh
open -a Simulator
xcrun simctl install booted build/TsumMenuPreview.app
xcrun simctl launch booted local.autocat.tsumpreview
```

## C++テスト

```sh
c++ -std=c++17 -Wall -Wextra -Werror tests/test_coin.cpp -o /tmp/tsum-test
/tmp/tsum-test
```

UIKitビルドとSimulatorの動作は未検証です。
