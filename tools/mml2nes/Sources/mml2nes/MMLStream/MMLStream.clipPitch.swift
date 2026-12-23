//
//  MMLStream.clipPitch.swift
//  mml2nes
//
//  Created by MASAYUKI ISE on 2025/12/25.
//


extension MMLStream {
    func isValidPitch(note: Int, octave: Int, curPitch: Int8, diff: Int) -> Bool {
        // 適用後のタイマカウント
        let absNote = MMLStream.absoluteNote(channel: self.channel, note: note, octave: octave)
        let tc = MMLStream.timerCounter(channel: self.channel, absNote: absNote)
        let targetCounter = tc + Int(curPitch) + Int(diff)
        // 有効なピッチ値ならtrue,それ以外false
        switch self.channel {
        case .square1, .square2:
            if targetCounter >= MMLStream.MIN_PITCH_SQ && targetCounter <= MMLStream.MAX_PITCH_SQ {
                return true
            }
        case .triangle:
            if targetCounter >= MMLStream.MIN_PITCH_TR && targetCounter <= MMLStream.MAX_PITCH_TR {
                return true
            }
        case .noise:
            if targetCounter >= MMLStream.MIN_PITCH_NZ && targetCounter <= MMLStream.MAX_PITCH_NZ {
                return true
            }
        case .dpcm:
            break
        case .none:
            break
        }
        return false
    }
    //
    // タイマカウンタを取得
    // absNote: 絶対音程(MIN_ABSOLUTE_NOTE=0 ~ MAX_ABSOLUTE_NOTE=71)
    // RETURN: タイマー値(27=0x001B ~ 1709=0x06B5)
    //
    static func timerCounter(channel: MMLChannel, absNote: Int) -> Int {
        switch channel {
        // 三角波のオクターブ違いはabsNoteで吸収済み
        case .square1, .square2, .triangle:
            return Int(MMLStream.timerTable[absNote])
        case .noise:
            // ノイズはそのまま返す
            return absNote
        case .dpcm:
            // DPCMはゼロを返す
            return 0
        case .none:
            return 0
        }
    }
    
    static func absoluteNote(channel: MMLChannel, note: Int, octave: Int) -> Int {
        // 絶対音程を 0~71(矩形波&三角波)または0~15(ノイズ波)にクランプ
        let bios = channel == .triangle ? 1 : 2
        let res = clampAbsoluteNote(channel: channel, (octave-bios) * 12 + note)
        if res < 0 || res > 71 {
            return res
        }
        return res
        //return clampAbsoluteNote(octave * 12 + note)
    }
    
    static func clampAbsoluteNote(channel: MMLChannel, _ value: Int) -> Int {
        switch channel {
        case .square1, .square2, .triangle:
            if value < MMLStream.MIN_ABSOLUTE_NOTE {
                return MMLStream.MIN_ABSOLUTE_NOTE
            } else if value > MMLStream.MAX_ABSOLUTE_NOTE {
                return MMLStream.MAX_ABSOLUTE_NOTE
            }
        case .noise:
            if value < MMLStream.MIN_PITCH_NZ {
                return MMLStream.MIN_PITCH_NZ
            } else if value > MMLStream.MAX_PITCH_NZ {
                return MMLStream.MAX_PITCH_NZ
            }
        case .dpcm:
            break
        case .none:
            break
        }
        return value
    }
}
