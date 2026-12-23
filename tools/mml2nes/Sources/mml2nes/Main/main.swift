//
//  main.swift
//  mml2nes
//
//  Created by MASAYUKI ISE on 2025/09/13.
//

import Foundation

let args = CommandLine.arguments
let text: String
let lines: [String]


// パーズ
var parms = CommandParameters(args)

// エラー
if parms.isError {
    lilcaMeessage(.error, #function, "\(parms.message)")
    exit(-1)
}

// MMLファイル読み込み
do {
    text = try String(contentsOf: parms.inputURL!, encoding: .utf8)
    if text.count == 0 {
        lilcaMeessage(.error, #function, "読み込み失敗: 0バイト or ファイルがありません")
        exit(-1)
    }
    print("読み込み成功！")
} catch {
    lilcaMeessage(.error, #function, "File is not exist. \(parms.inputURL?.absoluteString ?? "入力MMLファイル名がパスとして不正")")
    exit(-1)
}

//-------------------------------------------------------------------------------
// 入力内容表示
//-------------------------------------------------------------------------------
print("- MMLスクリプト\n")
print("\(text)\n")
print("- eof -\n")

//-------------------------------------------------------------------------------
// パーズ(構文解析)
//-------------------------------------------------------------------------------
let parser = MMLParser(text: text)
let parsed = parser.parse()
print("- 解析終了 -")
if parms.isDisplayParsed {
    // 構文解析(parse)結果を出力
    parsed.debugPrint()
    print("- eof -\n")
}

//-------------------------------------------------------------------------------
// 適用(省略適用と長さ変換)
//-------------------------------------------------------------------------------
for idx in 0..<parsed.statement_macro.count {
    let st = parsed.statement_macro[idx]
    parsed.statement_macro[idx].stream = st.stream.apply(owner: parsed)
}
let applied = MMLData(
    parsed.square1.apply(owner: parsed),
    parsed.square2.apply(owner: parsed),
    parsed.triangle.apply(owner: parsed),
    parsed.noise.apply(owner: parsed),
    parsed.dpcm.apply(owner: parsed),
    parsed.meta,
    parsed.volume_macro,
    parsed.timbre_macro,
    parsed.arpeggio_macro,
    parsed.pitch_macro,
    parsed.vibrato_macro,
    parsed.dpcm_macro,
    parsed.statement_macro)
print("- 適用完了 -\n")
if parms.isDisplayApplied {
    applied.debugPrint()
    print("- eof -\n")
}

//-------------------------------------------------------------------------------
// マクロ展開
//-------------------------------------------------------------------------------
let expanded = MMLData(
    applied.square1.expand(owner: applied),
    applied.square2.expand(owner: applied),
    applied.triangle.expand(owner: applied),
    applied.noise.expand(owner: applied),
    applied.dpcm.expand(owner: applied),
    applied.meta,
    applied.volume_macro,
    applied.timbre_macro,
    applied.arpeggio_macro,
    applied.pitch_macro,
    applied.vibrato_macro,
    applied.dpcm_macro,
    applied.statement_macro)
print("- マクロ展開完了 -\n")
if parms.isDisplayApplied {
    expanded.debugPrint()
    print("- eof -\n")
}


//-------------------------------------------------------------------------------
// オプティマイズ(最適化)
//-------------------------------------------------------------------------------

let optimizer = MMLOptimizer(target: expanded)
let optimized = optimizer.optimize()
print("- 最適化完了 -\n")
if parms.isDisplayOptimized {
    optimized.debugPrint()
    print("- eof -\n")
}


//-------------------------------------------------------------------------------
// バイナリコード(モニタ バイナリ)
//-------------------------------------------------------------------------------
let res = toInc(optimized)
var asmString = res.stream

// ファイル出力
let outputURL = parms.inputURL!.deletingPathExtension().appendingPathExtension("inc")
do {
    try asmString.write(to: outputURL, atomically: true, encoding: .utf8)
    print("incファイル出力成功")
} catch {
    print("incファイル出力失敗")
}
 
print("- インクルードファイル完成 -\n")
if parms.isDisplayOutput {
    print(asmString)
}

var asmSize = res.size
let total = asmSize.reduce(0) { partial, value in
    partial + value
}
print("- データサイズ -\n")
print("Square 1: \(asmSize[MMLChannel.square1.rawValue])\n")
print("Square 2: \(asmSize[MMLChannel.square2.rawValue])\n")
print("Triangle: \(asmSize[MMLChannel.triangle.rawValue])\n")
print("Noise   : \(asmSize[MMLChannel.noise.rawValue])\n")
print("DPCM    : \(asmSize[MMLChannel.dpcm.rawValue])\n")
print("----------------------------------------\n")
print("Sum     : \(total)\n")
// 正常終了
print("OK")
exit(0)
