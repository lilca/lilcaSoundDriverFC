//
//  MMLParser.swift
//  mml2nes
//
//  Created by MASAYUKI ISE on 2025/09/13.
//

import Foundation

class MMLParser {
    var lines: [String]
    var line_count: Int

    enum MMLStatementType {
        case square1(MMLStream)
        case square2(MMLStream)
        case triangle(MMLStream)
        case noise(MMLStream)
        case dpcm(MMLStream)
        case meta(MMLMeta)
        case volume_macro(MMLVolumeMacro)
        case timbre_macro(MMLTimbreMacro)
        case arpeggio_macro(MMLArpeggioMacro)
        case pitch_macro(MMLPitchMacro)
        case vibrato_macro(MMLVibratoMacro)
        case dpcm_macro(MMLDpcmMacro)
        case statement_macro(MMLStatementMacro)
        case none
    }
    
    init(text: String) {
        self.lines = text.components(separatedBy: CharacterSet.newlines)
        self.line_count = 0
    }
    
    // 余分なスペース文字や改行やタブを削除
    func skip(_ line: String) -> String {
        // スキップ文字を含んでいる間ループ
        return String(line.drop(while: { [" ", "\t"].contains($0) }))
    }
    // パーズメソッド
    func parse() -> MMLData {
        let sq1: MMLStream = MMLStream(channel: .square1)
        let sq2: MMLStream = MMLStream(channel: .square2)
        let tri: MMLStream = MMLStream(channel: .triangle)
        let noise: MMLStream = MMLStream(channel: .noise)
        let dpcm: MMLStream = MMLStream(channel: .dpcm)
        var meta: MMLMeta = MMLMeta()
        var tn_macro: [MMLTimbreMacro] = []
        var vl_macro: [MMLVolumeMacro] = []
        var ar_macro: [MMLArpeggioMacro] = []
        var pt_macro: [MMLPitchMacro] = []
        var vb_macro: [MMLVibratoMacro] = []
        var dp_macro: [MMLDpcmMacro] = []
        var st_macro: [MMLStatementMacro] = []

        // ------------------------------
        // プリプロセス
        // ------------------------------
        // 空行削除
        let removedEmptyLine = lines.filter({$0 != ""})
        // 各行のコメント削除
        let removedComments = removedEmptyLine.map({ $0.split(separator: ";", maxSplits: 1, omittingEmptySubsequences: false).first.map(String.init) ?? "" })
        // 右側のトリム
        let trimed = removedComments.map({ $0.rtrim() })
        // "\"で連結
        var preProcessedLines: [String] = []
        var buffer = ""
        for line in trimed {
            // 最後が"\"
            if line.hasSuffix("\\") {
                buffer += String(line.dropLast())   // 最後の文字"\"を除去
            } else {
                preProcessedLines.append(buffer + line)
                buffer = ""
            }
        }
        // bufferが残ってる場合
        if !buffer.isEmpty {
            preProcessedLines.append(buffer)
        }
        
        // 構文解析
        for index in 0..<preProcessedLines.count {
            line_count = index  // 格納
            let tokens = parseMMLStatement(line: preProcessedLines[index])
            for token in tokens{
                switch token {
                case .square1(let stream):
                    sq1.append(stream.getCommands())
                    break
                case .square2(let stream):
                    sq2.append(stream.getCommands())
                    break
                case .triangle(let stream):
                    tri.append(stream.getCommands())
                    break
                case .noise(let stream):
                    noise.append(stream.getCommands())
                    break
                case .dpcm(let stream):
                    dpcm.append(stream.getCommands())
                    break
                case .meta(let data):
                    meta = meta + data
                    break
                case .volume_macro(let macro):
                    vl_macro.append(macro)
                    break
                case .timbre_macro(let macro):
                    tn_macro.append(macro)
                    break
                case .arpeggio_macro(let macro):
                    ar_macro.append(macro)
                    break
                case .pitch_macro(let macro):
                    pt_macro.append(macro)
                    break
                case .vibrato_macro(let macro):
                    vb_macro.append(macro)
                    break
                case .dpcm_macro(let macro):
                    dp_macro.append(macro)
                    break
                case .statement_macro(let statement_macro):
                    // 既存のステートメントマクロに追記
                    if let idx = st_macro.firstIndex(where: {$0.name == statement_macro.name}) {
                        st_macro[idx].stream.append(statement_macro.stream.getCommands())
                    }
                    // 新規作成
                    else {
                        st_macro.append(statement_macro)
                    }
                    break
                default: break
                    
                }
            }
        }
        return MMLData(sq1, sq2, tri, noise, dpcm, meta, vl_macro, tn_macro, ar_macro, pt_macro, vb_macro, dp_macro, st_macro)
    }
    // MMLステートメント
    func parseMMLStatement(line: String) -> [MMLStatementType] {
        var curLine = skip(line)
        // 空行なら何もナシ
        if curLine.count == 0 { return [.none] }
        // メタ情報ならパーズ
        if curLine.prefix(1) == "#" {
            if let meta: MMLMeta = parseMetaData(String(curLine.dropFirst())) { // 最初の文字"#"を除外
                return [.meta(meta)]
            } else {
                fatalError("構文エラー(メタ情報)： \(line_count+1)")
            }
        }
        
        // 途中コメントをカット
        if let index = curLine.firstIndex(of: ";") {
            curLine = String(curLine[..<index])
        }
        
        // ボリュームマクロ
        if curLine.prefix(2) == "@v" {
            if let volumes: MMLVolumeMacro = MMLVolumeMacro.parseVolumeMacro(String(curLine.dropFirst(2)), line_count) {
                return [.volume_macro(volumes)]
            } else {
                fatalError("構文エラー(ボリュームマクロ)： \(line_count+1)")
            }
        }
        // アルペジオマクロ
        if curLine.prefix(3) == "@EN" {
            if let arpeggioes: MMLArpeggioMacro = MMLArpeggioMacro.parseArpeggioMacro(String(curLine.dropFirst(3)), line_count) {
                return [.arpeggio_macro(arpeggioes)]
            } else {
                fatalError("構文エラー(アルペジオマクロ)： \(line_count+1)")
            }
        }
        // ピッチマクロ
        if curLine.prefix(3) == "@EP" {
            if let pitches: MMLPitchMacro = MMLPitchMacro.parsePitchMacro(String(curLine.dropFirst(3)), line_count) {
                return [.pitch_macro(pitches)]
            } else {
                fatalError("構文エラー(ピッチマクロ)： \(line_count+1)")
            }
        }
        // ビブラートマクロ
        if curLine.prefix(3) == "@MP" {
            if let vibratoes: MMLVibratoMacro = MMLVibratoMacro.parseVibratoMacro(String(curLine.dropFirst(3)), line_count) {
                return [.vibrato_macro(vibratoes)]
            } else {
                fatalError("構文エラー(ビブラートマクロ)： \(line_count+1)")
            }
        }
        // DCPMマクロ
        if curLine.prefix(5) == "@DPCM" {
            if let dpcms: MMLDpcmMacro = MMLDpcmMacro.parseDpcmMacro(String(curLine.dropFirst(5)), line_count) {
                return [.dpcm_macro(dpcms)]
            } else {
                fatalError("構文エラー(ビブラートマクロ)： \(line_count+1)")
            }
        }
        // 音色マクロ
        if curLine.prefix(1) == "@" {
            if let timbres: MMLTimbreMacro = MMLTimbreMacro.parseTimbreMacro(String(curLine.dropFirst(1)), line_count) {
                return [.timbre_macro(timbres)]
            } else {
                fatalError("構文エラー(音色マクロ)： \(line_count+1)")
            }
        }
        
        // チャンネルデータ
        // スペースなければエラー
        guard let spIndex = curLine.firstIndex(of: " ") else {
            fatalError("構文エラー(チャンネルとして正しくない: \(curLine)")
        }
        // チャンネルシンボル
        let symbols = String(curLine[..<spIndex])
        // シンボルチェック
        let res = isValidSymbols(symbols)
        if res.valid == false {
            fatalError("チャンネルシンボルが正しくない: \(symbols)")
        }
        // コマンドストリームテキスト
        let cmdText = curLine[curLine.index(after: spIndex)...]
        // チャンネルデータの戻り値
        var resultChannels: [MMLStatementType] = []
        
        
        
        // 矩形波１ならパーズ
        if res.symbols.contains("A") {
            if let channel: MMLStream = parseChannel(String(cmdText), channel: .square1)  { // 最初の2文字"A "を除外
                // ステートメントマクロ
                if let name = res.name {
                    let st: MMLStatementMacro = MMLStatementMacro(num: -1, name: name, stream: channel)
                    resultChannels.append(.statement_macro(st))
                }
                //　通常のステートメント
                else {
                    resultChannels.append(.square1(channel))
                }
            } else {
                fatalError("構文エラー(Aチャンネル矩形波１)： \(line_count+1)")
            }
        }

        // 矩形波2ならパーズ
        if res.symbols.contains("B") {
            if let channel: MMLStream = parseChannel(String(cmdText), channel: .square2)  { // 最初の2文字"B "を除外
                // ステートメントマクロ
                if let name = res.name {
                    let st: MMLStatementMacro = MMLStatementMacro(num: -1, name: name, stream: channel)
                    resultChannels.append(.statement_macro(st))
                }
                //　通常のステートメント
                else {
                    resultChannels.append(.square2(channel))
                }
            } else {
                fatalError("構文エラー(Bチャンネル矩形波2)： \(line_count+1)")
            }
        }
        // 三角波ならパーズ
        if res.symbols.contains("C") {
            if let channel: MMLStream = parseChannel(String(cmdText), channel: .triangle)  { // 最初の2文字"C "を除外
                // ステートメントマクロ
                if let name = res.name {
                    let st: MMLStatementMacro = MMLStatementMacro(num: -1, name: name, stream: channel)
                    resultChannels.append(.statement_macro(st))
                }
                //　通常のステートメント
                else {
                    resultChannels.append(.triangle(channel))
                }
            } else {
                fatalError("構文エラー(Cチャンネル三角波)： \(line_count+1)")
            }
        }
        // ノイズ波ならパーズ
        if res.symbols.contains("D") {
            if let channel: MMLStream = parseChannel(String(cmdText), channel: .noise)  { // 最初の2文字"D "を除外
                // ステートメントマクロ
                if let name = res.name {
                    let st: MMLStatementMacro = MMLStatementMacro(num: -1, name: name, stream: channel)
                    resultChannels.append(.statement_macro(st))
                }
                //　通常のステートメント
                else {
                    resultChannels.append(.noise(channel))
                }
            } else {
                fatalError("構文エラー(Dチャンネル矩形波2)： \(line_count+1)")
            }
        }
        // DPCMならパーズ
        if res.symbols.contains("E") {
            if let channel: MMLStream = parseChannel(String(cmdText), channel: .dpcm)  { // 最初の2文字"E "を除外
                // ステートメントマクロ
                if let name = res.name {
                    let st: MMLStatementMacro = MMLStatementMacro(num: -1, name: name, stream: channel)
                    resultChannels.append(.statement_macro(st))
                }
                //　通常のステートメント
                else {
                    resultChannels.append(.dpcm(channel))
                }
            } else {
                fatalError("構文エラー(Eチャンネル矩形波2)： \(line_count+1)")
            }
        }
        // チャンネルデータがあれば返す
        if resultChannels.count != 0 {
            return resultChannels
        }
        // どれでもない
        return [.none]
    }
    // シンボルが正しいか確認
    func isValidSymbols(_ sym: String) -> (valid: Bool, symbols: String, name: String?) {
        let falseResult = (false, "", "")

        var chs: String = sym
        var name: String? = nil
        // ステートメントマクロ
        if let dotIdx = sym.firstIndex(of: ".") {
            chs = String(sym[..<dotIdx])
            let namePos = sym.index(after: dotIdx)
            name = String(sym[namePos...])
        }
        // チャンネル部分の確認
        if !chs.allSatisfy({$0 >= "A" && $0 <= "E"}) {
            return falseResult
        }
        // "AA"を防止
        if Set(chs).count != chs.count {
            return falseResult
        }
        // マクロ名確認
        if let name = name, !name.isEmpty && isValidStatementMacroName(name: name) == false {
            return falseResult
        }
        return (true, chs, name)
    }
    // ステートメントマクロ名のチェック
    func isValidStatementMacroName(name: String) -> Bool {
        // 空文字列を警戒
        if name.isEmpty { return false }
        // 先頭が英字でない
        let first = name.first!
        if !(first >= "a" && first <= "z") {
            return false
        }
        // それ以外が英数でない
        if name.allSatisfy( { $0.isNumber || $0 >= "a" && $0 <= "z"} ) == false {
            return false
        }
        return true
    }
    // メータ情報
    func parseMetaData(_ line: String) -> MMLMeta? {
        //
        if let spaceIndex = line.firstIndex(of: " ") {
            let name = String(line[..<spaceIndex])
            let value = String(line[line.index(after: spaceIndex)...])
            return MMLMeta(name: name, value: value)
        } else { return nil }
        
    }
    // チャンネル
    func parseChannel(_ line: String, channel: MMLChannel) -> MMLStream? {
        var curLine = line
        let stream = MMLStream(channel: channel)
        while !curLine.isEmpty {
            curLine = skip(curLine) // タブやスペース除去
            if curLine.isEmpty { continue }
            // 最初の１文字
            let first = curLine.prefix(1)
            //
            // ボリュームマクロ
            //
            if curLine.prefix(2).lowercased() == "@v" {
                let sub = curLine.dropFirst(2)  // ２文字削除
                let numberString = sub.prefix { $0.isNumber }
                // 数値
                guard let number = Int(numberString), !numberString.isEmpty else {
                    fatalError("構文エラー(ボリュームマクロ)： \(line_count+1)")
                }
                curLine = String(sub.dropFirst(numberString.count))
                // 登録
                stream.add(MMLCommand(.volume_macro, number))
            }
            //
            // 音色マクロ
            //
            else if curLine.prefix(2) == "@@" {
                let sub = curLine.dropFirst(2)  // ２文字削除
                let numberString = sub.prefix { $0.isNumber }
                // 数値
                guard let number = Int(numberString), !numberString.isEmpty else {
                    fatalError("構文エラー(音色マクロ)： \(line_count+1)")
                }
                curLine = String(sub.dropFirst(numberString.count))
                // 登録
                stream.add(MMLCommand(.timbre_macro, number))
            }
            //
            // アルペジオマクロ終了
            //
            else if curLine.prefix(4) == "ENOF" {
                curLine = String(curLine.dropFirst(4))  // ２文字削除
                // 登録
                stream.add(MMLCommand(.arpeggio_macro_end))
            }
            //
            // アルペジオマクロ開始
            //
            else if curLine.prefix(2) == "EN" {
                let sub = curLine.dropFirst(2)  // ２文字削除
                let numberString = sub.prefix { $0.isNumber }
                // 数値
                guard let number = Int(numberString), !numberString.isEmpty else {
                    fatalError("構文エラー(アルペジオマクロ開始)： \(line_count+1)")
                }
                curLine = String(sub.dropFirst(numberString.count))
                // 登録
                stream.add(MMLCommand(.arpeggio_macro, number))
            }
            //
            // ピッチマクロ終了
            //
            else if curLine.prefix(4) == "EPOF" {
                curLine = String(curLine.dropFirst(4))  // ２文字削除
                // 登録
                stream.add(MMLCommand(.pitch_macro_end))
            }
            //
            // ピッチマクロ開始
            //
            else if curLine.prefix(2) == "EP" {
                let sub = curLine.dropFirst(2)  // ２文字削除
                let numberString = sub.prefix { $0.isNumber }
                // 数値
                guard let number = Int(numberString), !numberString.isEmpty else {
                    fatalError("構文エラー(ピッチマクロ)： \(line_count+1)")
                }
                curLine = String(sub.dropFirst(numberString.count))
                // 登録
                stream.add(MMLCommand(.pitch_macro, number))
            }
            //
            // ビブラートマクロ終了
            //
            else if curLine.prefix(4) == "MPOF" {
                curLine = String(curLine.dropFirst(4))  // ２文字削除
                // 登録
                stream.add(MMLCommand(.vibrato_macro_end))
            }
            //
            // ビブラートマクロ開始
            //
            else if curLine.prefix(2) == "MP" {
                let sub = curLine.dropFirst(2)  // ２文字削除
                let numberString = sub.prefix { $0.isNumber }
                // 数値
                guard let number = Int(numberString), !numberString.isEmpty else {
                    fatalError("構文エラー(ビブラートマクロ)： \(line_count+1)")
                }
                curLine = String(sub.dropFirst(numberString.count))
                // 登録
                stream.add(MMLCommand(.vibrato_macro, number))
            }
            //
            // ステートメントマクロ
            //
            else if first == "$" {
                let sub = curLine.dropFirst(1) // 1文字削除
                let name = sub.prefix { $0.isLowercase || $0.isNumber }
                // 登録
                stream.add(MMLCommand(.statement_macro, tag: String(name), num: -1))
                // curLineの更新
                curLine = String(sub.dropFirst(name.count))
            }
            //
            // トーン
            //
            else if first.lowercased() == "@" {
                let sub = curLine.dropFirst()
                let numberString = sub.prefix { $0.isNumber }
                guard let number = Int(numberString), !numberString.isEmpty else {
                    fatalError("構文エラー(トーン)： \(line_count+1)")
                }
                // 登録
                stream.add(MMLCommand(.tone, number))    //
                // curLineを更新
                curLine = String(sub.dropFirst(numberString.count))
            }
            //
            // ボリューム
            //
            else if first.lowercased() == "v" {
                let sub = curLine.dropFirst()
                let numberString = sub.prefix { $0.isNumber }
                guard let number = Int(numberString), !numberString.isEmpty else {
                    fatalError("構文エラー(ボリューム)： \(line_count+1)")
                }
                // 登録
                stream.add(MMLCommand(.volume, number))    //
                // curLineを更新
                curLine = String(sub.dropFirst(numberString.count))
            }
            //
            // テンポ
            //
            else if first.lowercased() == "t" {
                let sub = curLine.dropFirst()
                let numberString = sub.prefix { $0.isNumber }
                guard let number = Int(numberString), !numberString.isEmpty else {
                    fatalError("構文エラー(テンポ)： \(line_count+1)")
                }
                // 登録
                stream.add(MMLCommand(.tempo, number))    //
                // curLineを更新
                curLine = String(sub.dropFirst(numberString.count))
            }
            //
            // レングス
            //
            else if first.lowercased() == "l" {
                let sub = curLine.dropFirst()
                let numberString = sub.prefix { $0.isNumber }
                guard let number = Int(numberString), !numberString.isEmpty else {
                    fatalError("構文エラー(長さ)： \(line_count+1)")
                }
                // 登録
                stream.add(MMLCommand(.length, number))    //
                // curLineを更新
                curLine = String(sub.dropFirst(numberString.count))
            }
            //
            // オクターブ
            //
            else if first.lowercased() == "o" {
                let sub = curLine.dropFirst()
                let numberString = sub.prefix { $0.isNumber }
                guard let number = Int(numberString), !numberString.isEmpty else {
                    fatalError("構文エラー(オクターブ)： \(line_count+1)")
                }
                // 登録
                stream.add(MMLCommand(.octave, number))    //
                // curLineを更新
                curLine = String(sub.dropFirst((numberString).count))
            }
            //
            // オクターブ Down
            //
            else if first.lowercased() == "<" {
                // 登録
                stream.add(MMLCommand(.octave_down))
                // curLineを更新
                curLine = String(curLine.dropFirst())
            }
            //
            // オクターブ Up
            //
            else if first.lowercased() == ">" {
                // 登録
                stream.add(MMLCommand(.octave_up))
                // curLineを更新
                curLine = String(curLine.dropFirst())
            }
            //
            // タイ記号
            //
            else if first == "_" || first == "&" {
                // 登録
                stream.add(MMLCommand(.tie))
                // curLineを更新
                curLine = String(curLine.dropFirst())
            }
            //
            // 繰り返し開始
            //
            else if first.lowercased() == "[" {
                // 登録
                stream.add(MMLCommand(.repeat_start))
                // curLineを更新
                curLine = String(curLine.dropFirst())
            }
            //
            // 繰り返し終了
            //
            else if first.lowercased() == "]" {
                let sub = curLine.dropFirst()
                let numberString = sub.prefix { $0.isNumber }
                guard let number = Int(numberString), !numberString.isEmpty else {
                    fatalError("構文エラー(リポートエンド)： \(line_count+1)")
                }
                // 登録
                stream.add(MMLCommand(.repeat_end, number))    //
                // curLineを更新
                curLine = String(sub.dropFirst(numberString.count))
            }
            //
            // 休符
            //
            else if first.lowercased() == "r" {
                let sub = curLine.dropFirst()   // 最初の文字除去
                // 数値を取得
                let number = Int(sub.prefix {$0.isNumber}) ?? MMLCommand.defaultLength
                // curLineを進める
                curLine = String(sub.drop {$0.isNumber})
                // 付点のパーズ
                let huten = parseHuten(&curLine)
                // 登録
                stream.add(MMLCommand(.rest, number, huten))
            }
            //
            // ノート
            //
            else if first.lowercased() >= "a" && first.lowercased() <= "g" {
                let table: [Character: Int] = ["c": 0, "d": 2, "e": 4, "f": 5, "g":7, "a": 9, "b": 11]
                var noteValue: Int = 0
                // 音階の値
                if let n = curLine.first, let note = table[n] {
                    noteValue = note
                } else { fatalError("構文エラー(ノート)： line:\(line_count+1), note#: \(curLine.first)") }
                var sub = curLine.dropFirst()   // 最初の文字除去
                // シャープ＆フラット
                if sub.prefix(1) == "+" {
                    noteValue = noteValue + 1
                    sub = sub.dropFirst()
                } else if sub.prefix(1) == "-" {
                    noteValue = noteValue - 1
                    sub = sub.dropFirst()
                }
                // 数値を取得
                let number = Int(sub.prefix {$0.isNumber}) ?? MMLCommand.defaultLength
                // curLineを進める
                curLine = String(sub.drop {$0.isNumber})
                // 付点のパーズ
                let huten = parseHuten(&curLine)
                // 登録
                stream.add(MMLCommand(.note, number, huten, noteValue))

            }
            else {
                fatalError("構文エラー(未知のキーワード)： \(line_count+1), \"\(curLine)\"")
            }
        }
        
        return stream
    }
    
    func parseHuten(_ line: inout String) -> Int {
        let huten = line.prefix { $0 == "." }
        if !huten.isEmpty {
            line = String(line.dropFirst(huten.count))
            return huten.count
        }
        return 0
    }
}

