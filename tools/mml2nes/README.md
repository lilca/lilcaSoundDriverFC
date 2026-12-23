# mml2nes（Swift Package 版）

Xcode プロジェクトの `mml2nes/` のソースを、そのまま Swift Package Manager の形にしたもの。ソースは無改変。

## ビルドと実行（macOS / Linux / Windows 共通）

```
cd tools/mml2nes
swift build -c release
.build/release/mml2nes 曲.mml        # 同じフォルダに 曲.inc を出力
.build/release/mml2nes -h            # ヘルプ
```

Mac では Xcode 本体がなくても Command Line Tools（`xcode-select --install`）だけでビルドできる。
`Package.swift` を Xcode で開けば、今まで通り Xcode でも編集・実行できる。
