//
//  MMLStreamStatus.swift
//  mml2nes
//
//  Created by MASAYUKI ISE on 2025/11/29.
//

class MMLStreamStatus {
    class CurrentNote {
        var active: Bool = false    // 蓄積中フラグ
        var note: Int = 0           // ノート
        var length: Int = 0         // 長さ
        
        // 同じ音が連続したら蓄積して結合
        func pool(_ cmd: MMLCommand) -> MMLCommand? {
            // ノートの以外
            if cmd.order != .note {
                // 蓄積中なら
                if self.active {
                    self.active = false
                    // 蓄積したノートを出力(解放)
                    return MMLCommand(.note, self.length, 0, self.note)
                }
                return nil  // ノートを蓄積してなければ何も返さない
            }
            // 蓄積中にノートが来た
            if self.active {
                // 同じ音程なら
                if cmd.note_note == self.note {
                    // 連続してるので長さを追加
                    self.length += cmd.note_length
                    return nil
                }
                // 音程が違う
                else {
                    let result = MMLCommand(.note, self.length, 0, self.note)
                    self.length = cmd.note_length
                    self.note = cmd.note_note
                    return result
                }
            }
            // ノートで蓄積中じゃない
            self.length = cmd.note_length
            self.note = cmd.note_note
            self.active = true
            return nil
        }
        // 蓄積が残っていたら返す
        func restPool() -> MMLCommand? {
            // 蓄積してたら出力
            if self.active {
                self.active = false
                return MMLCommand(.note, self.length, 0, self.note)
            }
            return nil
        }
    }
    
    class CurrentVolume {
        var isMacro: Bool = false
        var value: Int = MMLStream.DEFAULT_VOLUME
        func changeIf(_ cmd: MMLCommand) {
            if cmd.order == .volume {
                self.isMacro = false
                self.value = cmd.operands[0]
            } else if cmd.order == .volume_macro {
                self.isMacro = true
                self.value = cmd.operands[0]
            }
            return
        }
        func equal(_ cmd: MMLCommand) -> Bool {
            if self.isMacro {
                if cmd.order == .volume_macro && cmd.operands[0] == self.value {
                    return true
                }
            } else {
                if cmd.order == .volume && cmd.operands[0] == self.value {
                    return true
                }
            }
            return false
        }
    }
    class CurrentTone {
        var isMacro: Bool = false
        var value: Int = MMLStream.DEFAULT_VOLUME
        func changeIf(_ cmd: MMLCommand) {
            if cmd.order == .tone {
                self.isMacro = false
                self.value = cmd.operands[0]
            } else if cmd.order == .timbre_macro {
                self.isMacro = true
                self.value = cmd.operands[0]
            }
            return
        }
        func equal(_ cmd: MMLCommand) -> Bool {
            if self.isMacro {
                if cmd.order == .timbre_macro && cmd.operands[0] == self.value {
                    return true
                }
            } else {
                if cmd.order == .tone && cmd.operands[0] == self.value {
                    return true
                }
            }
            return false
        }
    }
    
    class CurrentPitch {
        var value: Int = 0
        func changeIf(_ cmd: MMLCommand) {
            if cmd.order == .pitch_shift {
                self.value = cmd.operands[0]
            }
            return
        }
        func equal(_ cmd: MMLCommand) -> Bool {
            if cmd.order == .pitch_shift && cmd.operands[0] == self.value {
                return true
            }
            if cmd.order == .pitch_clear {
                self.value = 0
            }
            return false
        }
    }

    var note = CurrentNote()        // 現在のノート
    var volume = CurrentVolume()    // 現在のボリューム
    var tone = CurrentTone()        // 現在のトーン
    var pitch = CurrentPitch()      // 現在のピッチ
}
