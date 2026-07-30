# BeastLocator for iOS: 野獣邸の方角を知る

このリポジトリは、Android版 `BeastLocator` をもとにした非公式のiOS移植版です。  
親プロジェクト: https://github.com/Link2011-Act2/BeastLocator

これを読んでいるならば、野獣邸、という言葉を絶対に一度は聞いたことがあると思います  
このアプリを使えば、その聖地への方角をすぐに知ることができるゾ<br><br>

**⚠️このアプリは、個人的に制作したファンメイドアプリです。コートコーポレーション本社周辺での迷惑行為を推奨、および助長するものではありません。**<br>

## 概要

>**「こ↑こ↓」**  
>**「はえ～、すっごい大きい…」**<br>
<br>
野獣邸の方角を知れる、ただそれだけのアプリです<br>
野獣邸は基本的に、聖地巡礼することはタブーとされており、実際野獣の日に来るなという公式の声明も出ています<br>
そんな野獣邸を身近に感じたかったので、このアプリをiOS 16.4以降向けにSwiftで移植しました

## 主な機能

- 野獣邸への方角・距離表示
- 野獣邸までの直線距離を表示するホーム画面ウィジェット（TrollStore向け）
- Live Activity による到達状況表示（TrollStore向け）
- 野獣邸到達時の通知
- 一定の距離に達した際の音声再生

## 対応環境

- iOS / iPadOS 16.4以降
- 日本語(ja)
- 英語(en)
- 簡体字中国語(zh-Hans)

## その他の機能

さすがに野獣邸に実際に行って動作確認するのはまずいので、デバッグメニューから目的地の座標を変更できるようにしています<br>
Stableビルドでは隠し機能とする予定ですが、Beta では設定画面からデバッグメニューを有効にできるようにしています

## ビルド方法

`build_ipa.sh`からXcodeの実機用SDKを呼び出し、IPAを生成します。

### Schemeの違い

- **TrollStore向け**（`TrollStore` Scheme）
	- App Groupあり
	- Widget拡張を同梱
	- Live Activityを有効化
	- `Config/App.entitlements`と`Config/BeastLocatorWidget.entitlements`を使用
- **非脱獄向け**（`NonJailbreak` Scheme）
	- App Group entitlementなし
	- Widget拡張なし
	- Live Activityを無効化
	- AltStore、SideStore、通常のApple Developer署名、LiveContainer等には原則としてこちらを使用

両Schemeとも、アプリのDeployment TargetはiOS/iPadOS 16.4です。iOS 26以降ではLiquid Glassを使用し、以前のOSでは従来の外観へフォールバックします。

### IPAのビルド

Xcode 26以降をインストールしたmacOSで、リポジトリのルートから実行します。

```sh
# 両方をビルド
sh build_ipa.sh

# TrollStore向けのみ
sh build_ipa.sh trollstore

# 非脱獄向けのみ
sh build_ipa.sh nonjailbreak
```

生成物:

- `build/ipa/BeastLocator-TrollStore.ipa`
- `build/ipa/BeastLocator-NonJailbreak.ipa`

スクリプトは`iphoneos/arm64`のRelease構成をXcodeでビルドし、アドホック署名してIPAへパッケージします。Apple Developerの証明書やProvisioning Profileによる配布署名は行いません。非脱獄向けIPAは、AltStore、SideStore等で利用環境に適した再署名が必要です。

### Entitlementと署名

Appleの通常の配布・サイドロードでは、entitlementをplistへ記述するだけでは利用できません。署名時に埋め込まれるentitlementが、App IDで有効化されたCapabilityおよびProvisioning Profileで許可されている必要があります。一致しない場合、インストールや起動に失敗することがあります。

このプロジェクトで特に影響する項目は次のとおりです。

- **App Groups**: App IDへのCapability追加、App Groupの登録・割り当て、および対応するProvisioning Profileが必要です。
- **Widget拡張**: ホストアプリとは別のBundle Identifierと署名設定が必要です。共有データにはApp Groupを使うため、ホストアプリとWidgetの双方のProfileで同じApp Groupが許可されている必要があります。
- **Live Activities**: 本アプリはローカル更新のみを使用します。TrollStore向けではWidget拡張とともに有効、非脱獄向けでは無効です。Pushで更新する場合は、別途Push NotificationsのCapabilityと`aps-environment` entitlementが必要です。

TrollStore向けはApp Group entitlementを許可する構成です。非脱獄向けは、通常のProvisioning Profileで許可されないentitlementによるインストール失敗を避けるため、App Group、Widget、Live Activityを含めません。

Apple公式資料:

- [Supported capabilities (iOS)](https://developer.apple.com/help/account/reference/supported-capabilities-ios)
- [Enable app capabilities](https://developer.apple.com/help/account/manage-capabilities/enable-app-capabilities/)
- [Technical Note TN2415: Entitlements Troubleshooting](https://developer.apple.com/library/archive/technotes/tn2415/_index.html)

## クレジット

- 親プロジェクト / オリジナルAndroid版: https://github.com/Link2011-Act2/BeastLocator
- iOS移植版: tqmane

## ライセンス

本ソフトウェアは [MIT License](LICENSE) で公開しています。

- オリジナルAndroid版の著作権: Copyright (c) 2026 Azul1nk
- iOS移植・追加実装の著作権: Copyright (c) 2026 tqmane

MIT Licenseに基づき、オリジナル作者の著作権表示と許諾表示を維持しています。画像・音声など、第三者に権利が帰属する素材について、MIT Licenseが別途その利用を許諾するものではありません。

## スクリーンショット

iOS版のスクリーンショットは準備中です
