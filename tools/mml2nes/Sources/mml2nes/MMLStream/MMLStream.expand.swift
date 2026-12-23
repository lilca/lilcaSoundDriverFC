//
//  MMLStream.expand.swift
//  mml2nes
//
//  Created by MASAYUKI ISE on 2025/11/18.
//

extension MMLStream {
    // マクロ展開
    func expand(owner: MMLData) -> MMLStream {
        //
        var mVolume: MMLVolumeMacro? = nil
        var mTone: MMLTimbreMacro? = nil
        var mArpeggio: MMLArpeggioMacro? = nil
        var mVibrato: MMLVibratoMacro? = nil
        var mPitch: MMLPitchMacro? = nil
        // オクターブの状態
        var curOctave = MMLStream.DEFAULT_OCTAVE
        // 初期化
        let stream = MMLStream(channel: self.channel)

        for cmd in self.getCommands() {
            switch cmd.order {
            // マクロ以外はそのまま
            case .note:
                if mVolume == nil && mTone == nil && mArpeggio == nil && mVibrato == nil && mPitch == nil {
                    // ノイズ波  ノートを0~15に変換
                    if self.channel == .noise {
                        
                        let noiseNote = convertNoiseNote(cmd.note_note, curOctave)
                        var ops = cmd.operands
                        ops[2] = noiseNote  // ops[2]=ノート
                        cmd.operands = ops
                        stream.add(cmd)
                    }
                    // その他
                    else {
                        stream.add(cmd)
                    }
                } else {
                    // ひとつ前の音程(Note)
                    var prevNote = cmd.note_note
                    // 累積ピッチ
                    let absolutePitch = 0
                    // インデックス
                    var curVolume = 0
                    var curTimbre = 0
                    var curArpeggio = 0
                    var curPitch = 0
                    var curVibrato = 0
                    // ノートの変化量
                    var deltaNote = 0
                    // ビブラートマクロのピッチクリア
                    if mVibrato != nil {
                        mVibrato!.clearPitch()
                    }
                    // 分割
                    let len = cmd.operands[0]   // 長さ
                    for idx in 0..<len {
                        // マクロ展開
                        // アルペジオ
                        if mArpeggio != nil {
                            // マクロ取得
                            var val = mArpeggio!.arpeggioes[curArpeggio]
                            // ループバック反映
                            if val == MMLMacroDef.LB_COMMAND {
                                let loopback = mArpeggio!.arpeggioes[curArpeggio+1]
                                curArpeggio += Int(loopback)
                                val = mArpeggio!.arpeggioes[curArpeggio]
                            }
                            // インクリメント
                            curArpeggio += 1
                            // 安定変化量設定
                            deltaNote += Int(val)
                        }
                        // ボリューム
                        if mVolume != nil {
                            // マクロ取得
                            var val = mVolume!.volumes[curVolume]
                            // ループバック反映
                            if val == MMLMacroDef.LB_COMMAND {
                                let loopback = mVolume!.volumes[curVolume+1]
                                curVolume += Int(loopback)
                                val = mVolume!.volumes[curVolume]
                            }
                            // インクリメント
                            curVolume += 1
                            // ボリューム配置
                            stream.add(MMLCommand(.volume, Int(val)))
                        }
                        // 音色
                        if mTone != nil {
                            // マクロ取得
                            var val = mTone!.timbres[curTimbre]
                            // ループバック反映
                            if val == MMLMacroDef.LB_COMMAND {
                                let loopback = mTone!.timbres[curTimbre+1]
                                curTimbre += Int(loopback)
                                val = mTone!.timbres[curTimbre]
                            }
                            // インクリメント
                            curTimbre += 1
                            // 音色配置
                            stream.add(MMLCommand(.tone, Int(val)))
                        }
                        // ビブラート
                        if mVibrato != nil {
                            // マクロ取得
                            let val = mVibrato!.vibratoDelta(curVibrato, note: cmd.note_note, octave: curOctave, channel: self.channel)
                            // インクリメント
                            curVibrato += 1
                            // ピッチコマンド追加
                            stream.add(MMLCommand(.pitch_shift, Int(val)))
                        }
                        // ピッチ
                        if mPitch != nil {
                            // マクロ取得
                            var val = mPitch!.pitches[curPitch]
                            // ループバック反映
                            if val == MMLMacroDef.LB_COMMAND {
                                let loopback = mPitch!.pitches[curPitch+1]
                                curPitch += Int(loopback)
                                val = mPitch!.pitches[curPitch]
                            }
                            // ピッチクリップ
                            if isValidPitch(
                                note: cmd.note_note,
                                octave: curOctave,
                                curPitch: val,
                                diff: absolutePitch) {
                                // ピッチコマンド追加
                                stream.add(MMLCommand(.pitch_shift, Int(val)))
                            } else {
                                // 無効なピッチになる時はピッチを更新しない
                            }
                            // インデックスをインクリメント
                            curPitch += 1
                        }
                        // ノートの一番最初だけ
                        if idx == 0 {
                            // ノイズはの時
                            if self.channel == .noise {
                                let noiseNote = convertNoiseNote(cmd.note_note+deltaNote, curOctave)
                                stream.add(MMLCommand(.note, 1, 0, noiseNote))
                            } else {
                                //                          len, huten,          note
                                stream.add(MMLCommand(.note, 1, cmd.operands[1], cmd.note_note+deltaNote))
                            }
                            // prev更新
                            prevNote = cmd.note_note + deltaNote
                        } else {
                            //　１つ前と音程が同じなら
                            if cmd.note_note+deltaNote == prevNote {
                                stream.add(MMLCommand(.rest_nop, 1))
                            } else {    // 変わったら
                                if self.channel == .noise {
                                    let noiseNote = convertNoiseNote(cmd.note_note+deltaNote, curOctave)
                                    stream.add(MMLCommand(.note, 1, 0, noiseNote))
                                } else {
                                    stream.add(MMLCommand(.note, 1, 0, cmd.note_note+deltaNote))
                                }
                                // prev更新
                                prevNote = cmd.note_note + deltaNote
                            }
                        }
                    }
                    // ピッチマクロとビブラートマクロが適用が終わったらピッチクリア
                    if mPitch != nil || mVibrato != nil {
                        stream.add(MMLCommand(.pitch_clear))
                    }
                }
                break
            case .rest, .repeat_start, .repeat_end, .statement_macro:
                stream.add(cmd)
                break
            case .tone:
                mTone = nil
                stream.add(cmd)
                break
            case .volume:
                mVolume = nil
                stream.add(cmd)
                break
            case .octave:
                curOctave = cmd.operands[0]
                // ノイズ波は無視
                if self.channel != .noise {
                    stream.add(cmd)
                }
                break
            case .octave_up:
                curOctave += 1
                // ノイズ波は無視
                if self.channel != .noise {
                    stream.add(cmd)
                }
                break
            case .octave_down:
                curOctave -= 1
                // ノイズ波は無視
                if self.channel != .noise {
                    stream.add(cmd)
                }
                break
            // ボリュームマクロ
            case .volume_macro:
                let no = cmd.operands[0]    // マクロ番号
                mVolume = owner.volume_macro.filter { $0.num == no }[0]
                break
            case .timbre_macro:
                let no = cmd.operands[0]    // マクロ番号
                mTone = owner.timbre_macro.filter { $0.num == no }[0]
                break
            case .arpeggio_macro:
                let no = cmd.operands[0]    // マクロ番号
                mArpeggio = owner.arpeggio_macro.filter {$0.num == no }[0]
                break
            case .pitch_macro:
                let no = cmd.operands[0]    // マクロ番号
                mPitch = owner.pitch_macro.filter {$0.num == no }[0]
                break
            case .vibrato_macro:
                let no = cmd.operands[0]    // マクロ番号
                mVibrato = owner.vibrato_macro.filter {$0.num == no }[0]
                break
            case .arpeggio_macro_end:
                mArpeggio = nil
                break
            case .pitch_macro_end:
                mPitch = nil
                break
            case .vibrato_macro_end:
                mVibrato = nil
                break
                
            default:
                break
            }
        }
        return stream
    }
    
    func convertNoiseNote(_ note: Int, _ octave: Int) -> Int {
        let tmp: Int
        // ~o4
        if octave <= 4 {
            tmp = 15 - note
        }
        // o5~
        else {
            tmp = 3 - note
        }
        // クリピング
        if tmp < 0 {
            return 0
        } else if tmp > 15 {
            return 15
        } else {
            return tmp
        }
    }
}
