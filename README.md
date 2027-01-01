# AUTOCAT JP — TsumMod

## バージョン情報

| 項目 | 内容 |
| --- | --- |
| 対象バージョン | 13.1.0 |
| 管理ブランチ | `main` |
| ネイティブ版の移行元 | `build/native-12.11.0` |
| 最終確認済みビルド履歴 | 2027-01-01 |

2026年12月28日のコミット `34ada10` で対象バージョンを13.1.0へ移行しました（2026年11月28日のコミット `8efa580` で12.12.0へ移行済み）。旧ブランチ名の12.11.0は履歴上の名称です。2027年1月1日のコミット `e5a93ce` で、ペアツム（3連続IDのグループID）ではマイツム上書きをせず元の抽選IDを使うよう `MyTsumTrampoline` を更新しました。

### ソース管理状況

`main` にはネイティブ版と独立したUIプレビューの両方が含まれます。試合スキップ削除版IPAとの完全一致および実機動作は未検証です。対象バージョンの表記はゲームの対応対象を示し、Framework自身のバージョン番号とは区別します。

## 独立したUIプレビュー

Objective-C++ / UIKit の独立したローカルUIテストアプリです。既存の [modmenu](https://github.com/dtmpm3485/modmenu/blob/main/modmenu.mm)（blob `dfcf4946ac8dd73ceed26664178b4a3eb7a2bc0a`）の配色、340ptパネル、角丸、ぼかし、ドラッグ可能なランチャー、設定保存の構成を参考にしています。

- コイン指定：0〜100,000,000の整数。ONのときだけローカルのサンプルリザルトに適用します。OFFは100。
- 機能保持：ONで保存、OFFで保存済み設定を削除します。次回起動は初期値（保持ON、コイン指定OFF、5コイン）です。
- ログアウト：無効のプレースホルダー。
- 画面収録時の保護：収録検知中、またはアプリが非アクティブな間にカバーを表示します。通常のスクリーンショットを禁止する機能ではありません。非公開UIKit APIは使いません。

実際のゲームのバイナリ、通信、アカウント、通貨には接続しません。IPAおよび署名情報は含めません。

### UIプレビューのビルド（macOS、Xcode、iOS Simulator SDK）

```sh
bash build.sh
open -a Simulator
xcrun simctl install booted build/TsumMenuPreview.app
xcrun simctl launch booted local.autocat.tsumpreview
```

### UIプレビューのC++テスト

```sh
c++ -std=c++17 -Wall -Wextra -Werror tests/test_coin.cpp -o /tmp/tsum-test
/tmp/tsum-test
```

UIKitビルドとSimulatorの動作は未検証です。
