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
- 野獣邸までの直線距離を表示するホーム画面ウィジェット
- Live Activity による到達状況表示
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

Xcode を使わず、`xtool` で IPA を生成します

```sh
xtool dev build --ipa
```

生成物は `xtool/BeastLocator.ipa` に出力されます

ウィジェット / Live Activity を有効にしたまま通常署名で配布する場合は、メイン app と `PlugIns/BeastLocatorWidget.appex` の両方を同じチームで再署名し、`Config/App.entitlements` / `Config/BeastLocatorWidget.entitlements` と各 Info.plist の `BeastLocatorAppGroupID` を同じ App Group に揃えてください

## クレジット

- 親プロジェクト / オリジナルAndroid版: https://github.com/Link2011-Act2/BeastLocator
- iOS移植版: tqmane

## ライセンス

とりあえずMIT Licenseにしています  
なので、基本的に自由にいじくってもらってOKです

## スクリーンショット

iOS版のスクリーンショットは準備中です
