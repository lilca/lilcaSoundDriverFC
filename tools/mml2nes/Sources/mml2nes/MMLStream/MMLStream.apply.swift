//
//  MMLStream.apply.swift
//  mml2nes
//
//  Created by MASAYUKI ISE on 2025/11/18.
//

extension MMLStream {
    // 省略適用＆長さ変換(計算)
    func apply(owner: MMLData, isPal: Bool=false) -> MMLStream {
        func applyTie(_ src: [MMLCommand]) -> [MMLCommand] {
            var result: [MMLCommand] = []
            var idx = 0
            while idx < src.count {
                let cmd = src[idx]
                if cmd.order == .tie {
                    // DPCM以外が対象
                    if channel != .dpcm {
                        // 先頭と最後以外である。
                        if idx > 0 && idx < src.count-1 {
                            // 前後の要素が同じ音程のノートである。
                            if src[idx-1].order == MMLOrder.note && src[idx+1].order == MMLOrder.note &&
                                src[idx-1].note_note == src[idx+1].note_note {
                                // 合算
                                result[result.count-1].note_length += src[idx+1].note_length
                                // 1つ先に進める
                                idx += 1
                            } else {
                                fatalError("タイ記号の前後はノートでなければなりません")
                            }
                        }
                    }
                }
                // タイ記号でなければ単純に追加
                else {
                    result.append(cmd)
                }
                idx += 1
            }
            return result
        }
        var base_len: Int   = MMLStream.DEFAULT_LENGTH  // デフォルト 4分音符
        var tempo: Int      = MMLStream.DEFAULT_TEMPO   // デフォルト 120
        // 初期化
        let stream = MMLStream(channel: self.channel)
        // 誤差
        stream.bits = 0.0
        
        // 適用
        let commands = self.getCommands()
        for  cmd in commands {
            switch cmd.order {
            case .note:
                // 長さが省略なら ベースの長さに置換
                let len = Int(cmd.operands[0]) == -1 ? base_len : Int(cmd.operands[0])
                // 付点取得
                let hu = Int(cmd.operands[1])
                // ノート取得
                let note = Int(cmd.operands[2])
                // 長さ、付点、ノートが有効かチェック
                if isValidLength(len), isValidHuten(hu), isValidNote(note) {
                    // 総合的に楽譜的な長さをフレーム数に変換&分割(長さが255を超える場合)
                    let lens: [UInt8]
                    lens = calLength(len: len, huten: hu, base: base_len, tempo: tempo, isPal: isPal)
                    // 長い時は分割されている
                    for ll in lens {
                        // note
                        let __note: UInt8
                        if channel == .noise || channel == .dpcm {          // ノイズの場合
                            let forNoise = note //note - 4 < 0 ? 0 : note - 4
                            __note = UInt8(forNoise)
                        } else {                        // ノイズ以外
                            __note = UInt8(note)
                        }
                        // length
                        let __len = ll + (popBits() ? 1 : 0)
                        // MMLStream
                        stream.add(MMLCommand(cmd.order, Int(__len), 0, Int(__note)))
                    }
                } else { fatalError("不正な値: 音符\(cmd)") }
                break
            case .rest:
                let len = Int(cmd.operands[0]) == -1 ? base_len : Int(cmd.operands[0])
                let hu = Int(cmd.operands[1])
                if isValidLength(len), isValidHuten(hu) {
                    let lens: [UInt8] = calLength(len: len, huten: hu, base: base_len, tempo: tempo, isPal: isPal)
                    for ll in lens {
                        let __len = ll + (popBits() ? 1 : 0)
                        //
                        // MMLStream
                        stream.add(MMLCommand(cmd.order, Int(__len), 0))
                    }
                } else { fatalError("不正な値: 休符\(cmd)") }
                break
            case .rest_nop:
                stream.add(cmd)
                break
            case .repeat_start:
                // MMLStream
                stream.add(cmd)
                break
            case .repeat_end:
                let rep = Int(cmd.operands[0])
                if isValidRepeat(Int(rep)) {
                    let __num = rep
                    // MMLStream
                    stream.add(MMLCommand(cmd.order, __num))
                } else { fatalError("不正な値: 繰り返しエンド(\(cmd))") }
                break
            // ステートメントマクロ
            case .statement_macro:
                let st = owner.statement_macro
                if let idx = st.firstIndex(where: { $0.name == cmd.tag.name} ) {
                    stream.add(MMLCommand(cmd.order, tag: cmd.tag.name, num: idx))
                } else {
                    fatalError("未定義のステートメントマクロ: \(cmd.tag.name)")
                }
                break
            case .tone:
                // 三角はでは無視
                if channel == .square1 || channel == .square2 || channel == .noise {
                    let tn = Int(cmd.operands[0])
                    if isValidTone(Int(tn), channel) {
                        // MMLStream
                        stream.add(MMLCommand(cmd.order, tn))
                    } else { fatalError("不正な値: トーン(\(cmd))") }
                }
                break
            case .length:
                let len = Int(cmd.operands[0])
                if isValidLength(Int(len)) {
                    base_len = len
                } else { fatalError("不正な値: レングス(\(cmd))") }
                break
            case .tempo:
                let tmp = Int(cmd.operands[0])
                if isValidTempo(Int(tmp)) {
                    tempo = tmp
                } else { fatalError("不正な値: テンポ(\(cmd))") }
                break
            case .octave:
                let oct = cmd.operands[0]
                if isValidOctave(Int(oct)) {
                    // MMLStream
                    stream.add(MMLCommand(cmd.order, oct))
                } else { fatalError("不正な値: オクターブ(\(cmd))") }
                break
            case .octave_up:
                // MMLStream
                stream.add(cmd)
                break
            case .octave_down:
                // MMLStream
                stream.add(cmd)
                break
            case .volume:
                // 三角はでは無視
                if channel == .square1 || channel == .square2 || channel == .noise {
                    let vol = cmd.operands[0]
                    if isValidVolume(Int(vol)) {
                        // MMLStream
                        stream.add(MMLCommand(cmd.order, vol))
                    } else { fatalError("不正な値: ボリューム(\(cmd))") }
                }
                break
            case .tie:
                // DPCM以外が対象
                if channel != .dpcm {
                    stream.add(cmd)
                }
                break
            case .pitch_shift, .pitch_clear:
                stream.add(cmd)
                break
            case .volume_macro:
                // 三角はでは無視
                if channel == .square1 || channel == .square2 || channel == .noise {
                    if let num = owner.volume_macro.firstIndex(where: { $0.num == cmd.operands[0] }) {
                        // MMLStream
                        stream.add(MMLCommand(cmd.order, num))
                    } else {fatalError("不正な値: 存在しないボリュームマクロ番号(\(cmd.operands[0]))")  }
                }
                break
            case .timbre_macro:
                // DPC以外
                if channel == .square1 || channel == .square2 || channel == .triangle || channel == .noise {
                    if let num = owner.timbre_macro.firstIndex(where: { $0.num == cmd.operands[0] }) {
                        // MMLStream
                        stream.add(MMLCommand(cmd.order, num))
                    } else {fatalError("不正な値: 存在しない音色マクロ番号(\(cmd.operands[0]))")  }
                }
                break
            case .arpeggio_macro:
                // DPC以外
                if channel == .square1 || channel == .square2 || channel == .triangle || channel == .noise {
                    if let num = owner.arpeggio_macro.firstIndex(where: { $0.num == cmd.operands[0] }) {
                        // MMLStream
                        stream.add(MMLCommand(cmd.order, num))
                    } else {fatalError("不正な値: 存在しないアルペジオマクロ番号(\(cmd.operands[0]))")  }
                }
                break
            case .pitch_macro:
                // DPC以外
                if channel == .square1 || channel == .square2 || channel == .triangle || channel == .noise {
                    if let num = owner.pitch_macro.firstIndex(where: { $0.num == cmd.operands[0] }) {
                        // MMLStream
                        stream.add(MMLCommand(cmd.order, num))
                    } else {fatalError("不正な値: 存在しないピッチマクロ番号(\(cmd.operands[0]))")  }
                }
                break
            case .vibrato_macro:
                // DPC以外
                if channel == .square1 || channel == .square2 || channel == .triangle || channel == .noise {
                    if let num = owner.vibrato_macro.firstIndex(where: { $0.num == cmd.operands[0] }) {
                        // MMLStream
                        stream.add(MMLCommand(cmd.order, num))
                    } else {fatalError("不正な値: 存在しないビブラートマクロ番号(\(cmd.operands[0]))")  }
                }
                break
            case .arpeggio_macro_end:
                // DPC以外
                if channel == .square1 || channel == .square2 || channel == .triangle || channel == .noise {
                    // MMLStream
                    stream.add(cmd)
                }
                break
            case .pitch_macro_end:
                // DPC以外
                if channel == .square1 || channel == .square2 || channel == .triangle || channel == .noise {
                    // MMLStream
                    stream.add(cmd)
                }
                break
            case .vibrato_macro_end:
                // DPC以外
                if channel == .square1 || channel == .square2 || channel == .triangle || channel == .noise {
                    // MMLStream
                    stream.add(cmd)
                }
                break
            }
        }
        // タイ記号適用
        let result = MMLStream(channel: self.channel)
        result.append(applyTie(stream.getCommands()))
        
        return result
    }

}
