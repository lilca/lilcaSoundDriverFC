//
//  MMLDpcmMacro.swift
//  mml2nes
//
//  Created by MASAYUKI ISE on 2025/10/21.
//

import Foundation

class MMLDpcmMacro: MMLMacro, CustomStringConvertible {
    var num: Int          // マクロ番号
    var path: URL         // dpcmデータ
    var pitchIndex: Int = 15  // $4010の b3-b0
    var blocks: Int = 0   // 16単位
    var outputLevel: Int = 0xFF     // 波形の初期値($4013)
    var isLoop: Bool = false        // 1=ループ再生, 0=1ショット($4010のb6)
    // dpcmデータ
    var data: Data

    init(num: Int, path: String, dpcms: [Int]) {
        self.num = num
        self.path = URL(fileURLWithPath: path)
                
        for (idx, item) in dpcms.enumerated() {
            switch(idx) {
            case 0: self.pitchIndex = item; break
            case 1: self.blocks = item; break
            case 2: self.outputLevel = item; break
            case 3: self.isLoop = item == 0 ? false : true; break
            default: break
            }
        }
        // ファイル読み込み
        do {
            self.data = try Data(contentsOf: self.path)
            if self.blocks == 0 {
                self.blocks = data.count / 16
            }
            print("読み込み成功: \(data.count) バイト")
        } catch {
            fatalError("読み込み失敗: \(self.path)")
        }
    }

    var description: String {
        var result = "DPCM\(num)=("
        result += self.path.absoluteString
        result += ", \(self.pitchIndex)"
        result += ", \(self.blocks)"
        result += ", \(self.outputLevel)"
        result += ", \(self.isLoop ? 1 : 0)"
        return result + ")\n"
    }

    // DPCMマクロ
    static func parseDpcmMacro(_ line: String, _ line_count: Int) -> MMLDpcmMacro? {
        var rawList: [Int] = []
        let dpcmPath: String
        // 先頭のスペース&タブ除去しつつ数値を取得
        let numberString = line.prefix { $0.isNumber }  // マクロ番号
        // 空行になったら構文エラー
        guard let number = Int(numberString), !numberString.isEmpty else {
            fatalError("構文エラー(ボリュームマクロ定義)： \(line_count+1)")
        }
        // "=" 以降へ
        var sub = String(line.dropFirst(numberString.count)) // 取得した数字分を削除
        // {}の位置を取得
        if let startIndex = sub.range(of: "{")?.upperBound, let endIndex = sub.firstIndex(of: "}") {
            // "={" のチェック
            if sub[..<startIndex].filter({ !" \t".contains($0)}) == "={" {
                // 文字列をString配列に変換("|"は"-1"に痴漢してから)
                sub = String(sub[startIndex..<endIndex])    // {}中身
                // 一度文字列としてリスト化
                let rawListString = sub
                    .components(separatedBy: CharacterSet(charactersIn: " \t"))
                    .compactMap { String($0) }
                // 最初をパスとして格納
                dpcmPath = rawListString[0]
                // 最初以外[Int]に変換
                rawList = rawListString.dropFirst().compactMap { Int($0) }
                // 有効値チェック パラメータ値 1つないとダメ
                if rawList.count < 1 {
                    fatalError("構文エラー(DPCMマクロ定義)： \(line_count+1)")
                }

            } else {  fatalError("構文エラー(DPCMマクロ定義)： \(line_count+1)") }
        } else { fatalError("構文エラー(DPMCマクロ定義)： \(line_count+1)") }
        // 格納
        return MMLDpcmMacro(num: number, path: dpcmPath, dpcms: rawList)
    }

}
