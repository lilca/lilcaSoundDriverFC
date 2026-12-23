//
//  MMLPitchMacro.swift
//  mml2nes
//
//  Created by MASAYUKI ISE on 2025/10/21.
//

import Foundation

class MMLPitchMacro: MMLMacro, CustomStringConvertible {
    var num: Int        // マクロ番号
    var pitches: [Int8]  // 増減値
    var curIndex: Int   // インデックス
  
    init(num: Int, pitches: [Int8]) {
        self.num = num
        self.pitches = pitches
        self.curIndex = 0
    }

    var description: String {
        var result = "EP\(num)=("
        for pit in pitches {
            result += "\(pit), "
        }
        return result + ")\n"
    }
    
    // ピッチマクロ
    static func parsePitchMacro(_ line: String, _ line_count: Int) -> MMLPitchMacro? {
        var rawList: [Int8] = []
        // 先頭のスペース&タブ除去しつつ数値を取得
        let numberString = line.prefix { $0.isNumber }  // マクロ番号
        // 空行になったら構文エラー
        guard let number = Int(numberString), !numberString.isEmpty else {
            fatalError("構文エラー(ピッチマクロ定義)： \(line_count+1)")
        }
        // "=" 以降へ
        var sub = String(line.dropFirst(numberString.count)) // 取得した数字分を削除
        // {}の位置を取得
        if let startIndex = sub.range(of: "{")?.upperBound, let endIndex = sub.firstIndex(of: "}") {
            // "={" のチェック
            if sub[..<startIndex].filter({ !" \t".contains($0)}) == "={" {
                // 文字列をString配列に変換("|"は"MMLMacroDef.LB_COMMAND(-128=$80)"に痴漢してから)
                sub = String(sub[startIndex..<endIndex])
                    .replacingOccurrences(of: "|", with: " "+String(MMLMacroDef.LB_COMMAND)+" ")    // {}中身
                // [Int]に変換
                rawList = sub
                    .components(separatedBy: CharacterSet(charactersIn: " \t"))
                    .compactMap { Int8($0) }
                // "|" の個数や位置による処理
                let loopBackCount = rawList.filter({ $0 == MMLMacroDef.LB_COMMAND}).count
                if loopBackCount == 0 {
                    rawList.append(MMLMacroDef.LB_COMMAND)
                    rawList.append(-1)
                } else if loopBackCount == 1 {
                    let barIndex = rawList.firstIndex(of: MMLMacroDef.LB_COMMAND)   // "|"の場所
                    if barIndex != rawList.count - 1 {
                        rawList.remove(at: barIndex!)
                        let lb = -Int8(rawList.count - barIndex!)
                        rawList.append(MMLMacroDef.LB_COMMAND)
                        rawList.append(lb)
                    } else { fatalError("構文エラー(ピッチマクロ定義)： \(line_count+1)") }
                } else { fatalError("構文エラー(ピッチマクロ定義)： \(line_count+1)") }
            } else {  fatalError("構文エラー(ピッチマクロ定義)： \(line_count+1)") }
        } else { fatalError("構文エラー(ピッチマクロ定義)： \(line_count+1)") }
        // 格納
        return MMLPitchMacro(num: number, pitches: rawList)
    }
}
