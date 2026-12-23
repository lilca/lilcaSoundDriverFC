//
//  MMLVibratoMacro.swift
//  mml2nes
//
//  Created by MASAYUKI ISE on 2025/10/21.
//

import Foundation

class MMLVibratoMacro: MMLMacro, CustomStringConvertible {
    var num: Int        // マクロ番号
    var delay: Int  // 遅延
    var speed: Int  // 周期
    var depth: Int  // 振幅
    
    var previousPitch: Int  // 前回のピッチ
    var directionUp: Bool   // ビッチ上昇
    
    init(num: Int, vibrato: [Int]) {
        self.num = num
        self.delay = vibrato[0]
        self.speed = vibrato[1]
        self.depth = vibrato[2]
        self.previousPitch = 0
        self.directionUp = false
    }
    
    func clearPitch() {
        self.previousPitch = 0
        self.directionUp = false
    }
    
    var description: String {
        return "MP\(num)=(\(delay), \(speed), \(depth))\n"
    }

    // ビブラートマクロ
    static func parseVibratoMacro(_ line: String, _ line_count: Int) -> MMLVibratoMacro? {
        var rawList: [Int] = []
        // 先頭のスペース&タブ除去しつつ数値を取得
        let numberString = line.prefix { $0.isNumber }  // マクロ番号
        // 空行になったら構文エラー
        guard let number = Int(numberString), !numberString.isEmpty else {
            fatalError("構文エラー(ビブラートマクロ定義)： \(line_count+1)")
        }
        // "=" 以降へ
        var sub = String(line.dropFirst(numberString.count)) // 取得した数字分を削除
        // {}の位置を取得
        if let startIndex = sub.range(of: "{")?.upperBound, let endIndex = sub.firstIndex(of: "}") {
            // "={" のチェック
            if sub[..<startIndex].filter({ !" \t".contains($0)}) == "={" {
                // {}の中身
                sub = String(sub[startIndex..<endIndex])   // {}中身
                // [Int]に変換
                rawList = sub
                    .components(separatedBy: CharacterSet(charactersIn: " \t"))
                    .compactMap { Int($0) }
                // 有効値チェック パラメータ値 3つないとダメ
                if rawList.count < 3{
                    fatalError("構文エラー(ビブラートマクロ定義)： \(line_count+1)")
                }
            } else {  fatalError("構文エラー(ビブラートマクロ定義)： \(line_count+1)") }
        } else { fatalError("構文エラー(ビブラートマクロ定義)： \(line_count+1)") }
        // 格納
        return MMLVibratoMacro(num: number, vibrato: rawList)
    }
    
    func speedConstant(_ offset: Int) -> Int {
        return Int(Double(offset) * Double(self.speed + 1) / 2.0)
    }
    
    func vibratoDelta(_ n: Int, note: Int, octave: Int, channel: MMLChannel) -> Int {
        // LFO計算
        //     NO: 0 1 ..  63  64  65 .. 127 128 129 130 .. 198 192 193 .. 255
        // Single: 0 1 ..  63  64  65 .. 127 128 127 126 ..                  1
        // Byside: 0 2 .. 126 128 126 ..   2   0  -2  -4 .. -126 -128 -126 ..  -1
        func lfo(_ n: UInt8, isUnipolar: Bool) -> Int {
            if isUnipolar {
                if n <= 128 {
                    return Int(n)
                }
                return Int(255 - n) + 1
            }
            // Bipolar
            let tmp: UInt8 = n % 64
            if (n / 64 ) % 2 == 0 {
                return (n < 128 ? Int(tmp) : -Int(tmp)) * 2
            }
            return (n < 128 ? 64 - Int(tmp) : -(64 - Int(tmp))) * 2
        }
        // 長２度を返す
        func m2(octave: Int, note: Int, pitchUp: Bool) -> Int {
            let absoluteNote = MMLStream.absoluteNote(channel: channel, note: note, octave: octave)
            let maxPitch: Int
            if pitchUp {
                let upNote = MMLStream.absoluteNote(channel: channel, note: note+2, octave: octave)
                maxPitch = Int(MMLStream.timerCounter(channel: channel, absNote: upNote))
            } else {
                let downNote = MMLStream.absoluteNote(channel: channel, note: note-2, octave: octave)
                maxPitch = Int(MMLStream.timerCounter(channel: channel, absNote: downNote))
            }
            
            let basePitch = Int(MMLStream.timerCounter(channel: channel, absNote: absoluteNote))
            return maxPitch - basePitch
        }
        // カスタム丸め(正では四捨五入、負では五捨六入)
        func cusRound(_ a: Double) -> Int {
            if a < 0 {
                return Int(ceil(a - 0.5))
            }
            return Int(floor(a + 0.5))
        }
        // delayより前なら変化なし
        if n < self.delay {
            return 0
        }
        // オフセット
        let offset = (n - self.delay)
        
        let lfoValue = lfo(UInt8(self.speedConstant(offset) % 256), isUnipolar: false)
        let pitch = Double(m2(octave: octave, note: note, pitchUp: lfoValue > 0)) * Double(self.depth) / 255.0 * Double(lfoValue) / 128.0
        let result = cusRound(pitch) - self.previousPitch
        // 置き換える
        self.previousPitch = cusRound(pitch)
        //print("\(channel == .triangle ? "T" : "O"); note&oct: \(note)|\(octave), offset: \(offset), lfo: \(lfoValue), m2: \(m2(octave: octave, note: note, pitchUp: lfoValue > 0)), pitch: \(pitch), result: \(result)")
        return result
    }
    
}
