//
//  toInc.swift
//  mml2nes
//
//  Created by MASAYUKI ISE on 2025/10/22.
//

func bytesToAssemblyString(_ bytes: [UInt8], _ label: String) -> String {
    let chunkSize = 8   // 8バイトずつ分割
    var idx = 0         // インデックス
    var result: [String] = []   // 出力結果
    var line: [String] = []     // 1行分
    // 通常改行出力
    func flushLine() {
        if !line.isEmpty {
            result.append("\t.byte " + line.joined(separator: ", "))
            line.removeAll()
        }
    }
    //
    let C0Value = lilcaMMLOrder.call.rawValue
    while idx < bytes.count {
        let cur = bytes[idx]    // カレントデータ
        //
        if cur == C0Value {
            line.append(String(format: "$%02X",(C0Value)))    // 現在の行に追加
            flushLine()             // 行を出力
            // ラベル作成
            let low = bytes[idx+1]
            let high = bytes[idx+2]
            let num = UInt16(low) | (UInt16(high) << 8)
            result.append("\t.word \(label)_ST_MACRO_\(num)")
            idx += 3    // 3バイト進める
            continue
        }
        // 通常
        let count = getLength(cur);
        for _ in 0..<count {
          line.append(String(format: "$%02X", bytes[idx]))
          if line.count == chunkSize {
              flushLine()
          }
          idx += 1    // 1バイト進める
        }
    }
    // 最後っぺ
    flushLine()
    return result.joined(separator: "\n")
}

// 命令長取得
func getLength(_ order: UInt8) -> Int {
  switch order {
    case lilcaMMLOrder.note.rawValue:
      return 3; // 命令, 音程, 長さ
    case lilcaMMLOrder.rest.rawValue,         // 命令, 長さ
         lilcaMMLOrder.rest_nop.rawValue,     // 命令, 長さ
         lilcaMMLOrder.pitch_shift.rawValue:  // 命令, ピッチ
      return 2;
    default:
      return 1; // 命令のみ
  }
}

func toInc(_ data: MMLData) -> (stream: String, size: [Int]) {
    //
    // 結果 (incファイル)
    //
    var asmString = ""
    //
    //  各チャンネルの出力バイト数
    //
    var size = Array(repeating: 0, count: MMLChannel.allCases.count)
    var mSize: [String: Int] = [:]
    //
    // 最大ネスト数
    //
    //var nestings = 0
    // メタ情報
    let meta = data.meta
    let labelString = data.labelString
    asmString = "; --------------------------------------------------\n"
    asmString += data.meta.toCommentString()
    asmString += "; --------------------------------------------------\n"

    // セマンティックデータ
    asmString += "; --------------------------------------------------\n"
    asmString += "; セマンティックデータ\n"
    asmString += "; --------------------------------------------------\n"
    asmString += meta.toSemanticString()

    // チャンネルデータ
    asmString += "; --------------------------------------------------\n"
    asmString += "; ポインタテーブル\n"
    asmString += "; --------------------------------------------------\n"
    asmString += "\(labelString):\n"
    asmString += "\t.word \(labelString)_SQ1\n"
    asmString += "\t.word \(labelString)_SQ2\n"
    asmString += "\t.word \(labelString)_TRI\n"
    asmString += "\t.word \(labelString)_NOZ\n"
    asmString += "\t.word \(labelString)_DPM\n"
    asmString += "\n"

    // ステートメントマクロ
    var stList: [Int: [UInt8]] = [:]
    for idx in 0..<data.statement_macro.count {
        let st = data.statement_macro[idx]  // ステートメントマクロ
        var bin = st.stream.mnemonic()      // バイナリ(命令群)に変換
        bin.append(lilcaMMLOrder.ret.rawValue)   // 最後にリターンを追加
        mSize[st.name] = bin.count  // サイズ格納
        stList[idx] = bin       // リストに追加
    }
    asmString += "; --------------------------------------------------\n"
    asmString += "; ステートメントマクロのデータ\n"
    asmString += "; --------------------------------------------------\n"
    for st in stList.sorted(by: {$0.key < $1.key}) {  // 番号順ソート済み
        asmString += "\(labelString)_ST_MACRO_\(st.key):\n"
        asmString += bytesToAssemblyString(st.value, labelString)
        asmString += "\n"
    }
    asmString += "\n\n"
    
    // 各チェンネル
    let asmSQ1: [UInt8] = data.square1.mnemonic()
    let asmSQ2: [UInt8] = data.square2.mnemonic()
    let asmTRI: [UInt8] = data.triangle.mnemonic()
    let asmNOZ: [UInt8] = data.noise.mnemonic()
    let asmDPM: [UInt8] = data.dpcm.mnemonic()
    size[MMLChannel.square1.rawValue]   = asmSQ1.count+1
    size[MMLChannel.square2.rawValue]   = asmSQ2.count+1
    size[MMLChannel.triangle.rawValue]  = asmTRI.count+1
    size[MMLChannel.noise.rawValue]     = asmNOZ.count+1
    size[MMLChannel.dpcm.rawValue]      = asmDPM.count+1
    asmString += "; --------------------------------------------------\n"
    asmString += "; 各チャンネルのデータ\n"
    asmString += "; --------------------------------------------------\n"
    asmString += "\(labelString)_SQ1:\n"
    asmString += bytesToAssemblyString(asmSQ1, labelString)
    asmString += "\n\t.byte $FF\n"
    asmString += "\(labelString)_SQ2:\n"
    asmString += bytesToAssemblyString(asmSQ2, labelString)
    asmString += "\n\t.byte $FF\n"
    asmString += "\(labelString)_TRI:\n"
    asmString += bytesToAssemblyString(asmTRI, labelString)
    asmString += "\n\t.byte $FF\n"
    asmString += "\(labelString)_NOZ:\n"
    asmString += bytesToAssemblyString(asmNOZ, labelString)
    asmString += "\n\t.byte $FF\n"
    asmString += "\(labelString)_DPM:\n"
    asmString += bytesToAssemblyString(asmDPM, labelString)
    asmString += "\n\t.byte $FF\n"
    // 終端子
    asmString += "\n"
    asmString += "; That's all!\n"

    return (asmString, size)  // 最後の$FFのための+1
}
