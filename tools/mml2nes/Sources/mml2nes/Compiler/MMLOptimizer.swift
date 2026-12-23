//
//  MMLOptimizer.swift
//  mml2nes
//
//  Created by MASAYUKI ISE on 2025/10/24.
//

class MMLOptimizer {
    let target: MMLData
    
    
    init(target: MMLData) {
        self.target = target
    }
    
    func optimize() -> MMLData {
        // 現在のストリーム
        let sq1 = self.target.square1
        let sq2 = self.target.square2
        let tri = self.target.triangle
        let noz = self.target.noise
        let dpm = self.target.dpcm
        // 変換後のストリーム
        var streames: [MMLStream] = []
        streames.append(MMLStream(stream: sq1))
        streames.append(MMLStream(stream: sq2))
        streames.append(MMLStream(stream: tri))
        streames.append(MMLStream(stream: noz))
        streames.append(MMLStream(stream: dpm))

        // 最適化
        var result: [MMLStream] = []
        for stream in streames {
            let tmp1 = removeDuplicateVolume(stream)
            let tmp2 = removeDuplicateTone(tmp1)
            let tmp3 = removeDuplicatePitch(tmp2)
            let tmp4 = removeDuplicateRest(tmp3)
            let tmp5 = removeDuplivateRestNop(tmp4)
            let tmp = removeDuplicateNote(tmp5)
            //let merged = mergeDuplicates(stream)
            result.append(tmp)
        }

        // 最適後のデータを返す
        return MMLData(result[0], result[1], result[2], result[3], result[4],
                       self.target.meta,
                       self.target.volume_macro,
                       self.target.timbre_macro,
                       self.target.arpeggio_macro,
                       self.target.pitch_macro,
                       self.target.vibrato_macro,
                       self.target.dpcm_macro,
                       self.target.statement_macro)
    }
    func removeDuplivateRestNop(_ stream: MMLStream) -> MMLStream {
        // 状態の初期化
        let curStatus = MMLStreamStatus()
        // 蓄積中のRestNop
        var rn: Int? = nil
        // 出力ストリーム
        let result = MMLStream(channel: stream.channel)
        // 元のストリームのコマンド配列
        let commands = stream.getCommands()
        // コマンドストリームを走査
        for item in commands {
            // RestNopのとき
            if item.order == .rest_nop {
                // 蓄積中のとき
                if rn != nil {
                    rn! += item.rest_length
                } else {
                    rn = item.rest_length
                }
            }
            // RestNopでない
            else {
                // RestNopを蓄積してたら出力してクリア
                if rn != nil {
                    result.add(MMLCommand(.rest_nop, rn!))
                    rn = nil
                }
                result.add(item)
            }
        }
        // 最後に蓄積してたら出力
        if rn != nil {
            result.add(MMLCommand(.rest_nop, rn!))
        }
        return result
    }
    func removeDuplicateRest(_ stream: MMLStream) -> MMLStream {
        // 時間がある時に実装します
        return stream
    }
    func removeDuplicateNote(_ stream: MMLStream) -> MMLStream {
        // 状態の初期化
        let curStatus = MMLStreamStatus()
        // 現状のノート(初期は-1)
        let curNote = curStatus.note
        // 出力ストリーム
        let result = MMLStream(channel: stream.channel)
        // 元のストリームのコマンド配列
        let commands = stream.getCommands()
        //
        for item in commands {
            // ポップがあるか
            if let popCommand = curNote.pool(item) {
                result.add(popCommand)
                if item.order != .note {
                    result.add(item)
                }
            }
            // ポップがなくノートでない
            else if item.order != .note {
                result.add(item)
            }
        }
        // 最後に蓄積が残ってたら出力
        if let popCommand = curNote.restPool() {
            result.add(popCommand)
        }
        return result
    }
    
    // 重複するコマンドを削除
    func removeDuplicateVolume(_ stream: MMLStream) -> MMLStream {
        let curStatus = MMLStreamStatus()
        // 現在のボリューム
        let curVolume = curStatus.volume
        //
        let result = MMLStream(channel: stream.channel)
        let commands = stream.getCommands()
        //
        for item in commands {
            if curVolume.equal(item) {
                // pass
            } else {
                curVolume.changeIf(item)
                result.add(item)
            }
        }
        return result
    }
    
    func removeDuplicateTone(_ stream: MMLStream) -> MMLStream {
        let curStatus = MMLStreamStatus()
        // 現在の音色
        let curTone = curStatus.tone
        //
        let result = MMLStream(channel: stream.channel)
        let commands = stream.getCommands()
        //
        for item in commands {
            if curTone.equal(item) {
                // pass
            } else {
                curTone.changeIf(item)
                result.add(item)
            }
        }
        return result
    }

    func removeDuplicatePitch(_ stream: MMLStream) -> MMLStream {
        // ピッチの状態保存
        let curPitch = MMLStreamStatus().pitch
        // 出力結果
        let result = MMLStream(channel: stream.channel)
        // 元のストリーム
        let commands = stream.getCommands()
        //
        for item in commands {
            // 同じピッチなら
            if curPitch.equal(item) {
                // pass
            } else {
                // 必要あればピッチを変更
                curPitch.changeIf(item)
                result.add(item)
            }
        }
        return result
    }
    
    func isZeroArea(_ cmd: MMLCommand) -> Bool {
        switch(cmd.order) {
        // ゼロエリア
        case .note, .rest, .rest_nop, .arpeggio_macro, .arpeggio_macro_end, .length, .octave, .octave_up, .octave_down, .tie, .pitch_macro, .pitch_macro_end, .repeat_end, .repeat_start, .tempo, .timbre_macro, .tone, .vibrato_macro, .vibrato_macro_end, .volume_macro:
            return true
        case .volume:
            if cmd.operands[0] == 0 {
                return true
            }
            return false
        case .pitch_shift, .pitch_clear:
            return true
        case .statement_macro:
            return true
        }
    }
    func mergeDuplicates(_ stream: MMLStream) -> MMLStream {
        let result = MMLStream(channel: stream.channel)
        var idx: Int = 0
        let items = stream.getCommands()
        while idx < items.count {
            let item = items[idx]
            // 音量が0のとき
            if item.order == .volume && item.operands[0] == 0 {
                // ゼロエリア抽出
                var pool: [MMLCommand] = []
                let top = item // 音量ゼロにしたコマンド
                var amount: Int = 0
                var local = idx + 1
                while local < stream.countOfCommand {
                    let tmp = items[local]
                    if isZeroArea(tmp) == false {
                        break
                    }
                    // .note , .rest, .rest_nopは長さを換算
                    if tmp.order == .note {
                        amount += tmp.note_length
                    } else if tmp.order == .rest || tmp.order == .rest_nop {
                        amount += tmp.rest_length
                    } else {
                        pool.append(tmp)
                    }
                    local += 1
                }
                //
                result.add(top)    // ボリュームゼロ
                result.add(MMLCommand(.rest, 0, amount))
                result.append(pool)   // 残りを追加
                idx += 1 + 1 + pool.count
            }
            else {
                // 特に何もなければそのまま
                result.add(item)
            }
            idx += 1
        }
        return result
    }

}
