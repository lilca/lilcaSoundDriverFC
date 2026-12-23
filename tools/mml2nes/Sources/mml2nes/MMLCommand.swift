//
//  MMLCommand.swift
//  mml2nes
//
//  Created by MASAYUKI ISE on 2025/09/14.
//

class MMLCommand: Equatable, Hashable, CustomStringConvertible {
    
    static let defaultLength: Int = -1
    var order: MMLOrder
    var operands: [Int]
    var tag: (name: String, num: Int) = ("", -1)
    
    init(_ order: MMLOrder) {
        self.order = order
        self.operands = []
    }
    init(_ order: MMLOrder, _ operands: Int...) {
        self.order = order
        self.operands = operands
    }
    init(_ order: MMLOrder, tag: String, num: Int) {
        self.order = order
        self.operands = []
        self.tag = (tag, num)
    }
    var note_length: Int {
        get { operands[0] }
        set { operands[0] = newValue }
    }
    var note_note: Int { operands[2] }
    var rest_length: Int { operands[0] }
    
    var description: String {
        var result = ""
        switch order {
        case .note:
            result = "Note: len=\(operands[0]), huten= \(operands[1]), note=\(operands[2])"
        case .rest:
            result = "Rest: len=\(operands[0]), huten= \(operands[1])"
        case .rest_nop:
            result = "Rest NOP: len=\(operands[0])"
        case .volume:
            result = "Volume: \(operands[0])"
        case .tempo:
            result = "Tempo: \(operands[0])"
        case .length:
            result = "Length: \(operands[0])"
        case .pitch_clear:
            result = "Pitch Clear: no operands"
        case .pitch_shift:
            result = "Pitch Shift: \(operands[0])"
        case .octave:
            result = "Octave: \(operands[0])"
        case .octave_up:
            result = "Octave Up"
        case .octave_down:
            result = "Octave Down"
        case .tone:
            result = "Tone: \(operands[0])"
        case .tie:
            result = "Tie"
        case .repeat_start:
            result = "Repeat Start"
        case .repeat_end:
            result = "Repeat End: rep=\(operands[0])"
        case .volume_macro:
            result = "Volume Macro: "
            for op in operands {
                result += "\(op), "
            }
        case .timbre_macro:
            result = "Timbre Macro: "
            for op in operands {
                result += "\(op), "
            }
        case .arpeggio_macro:
            result = "Arpeggio Macro: "
            for op in operands {
                result += "\(op), "
            }
        case .pitch_macro:
            result = "Pitch Macro: "
            for op in operands {
                result += "\(op), "
            }
        case .vibrato_macro:
            result = "Vibrato Macro: "
            for op in operands {
                result += "\(op), "
            }
        case .arpeggio_macro_end:
            result = "Arpeggio Macro End: "
            for op in operands {
                result += "\(op), "
            }
        case .pitch_macro_end:
            result = "Pitch Macro End: "
            for op in operands {
                result += "\(op), "
            }
        case .vibrato_macro_end:
            result = "Vibrato Macro End: "
            for op in operands {
                result += "\(op), "
            }
        case .statement_macro:
            result = "Statement Macro: "
            result += "\(tag)"
        }
        return result + "\n"
    }
    

    
    // ハッシュ
    func hash(into hasher: inout Hasher) {
        // 命令を追加
        hasher.combine(order)
        // 命令ごとにオペランドを追加
        switch self.order {
        case .note:
            hasher.combine(self.note_note)
            hasher.combine(self.note_length)
        case .rest:
            hasher.combine(self.rest_length)
        case .rest_nop,
             .length,
             .tempo,
             .volume,
             .pitch_shift,
             .octave,
             .tone,
             .repeat_end:
            if let op = self.operands.first {
                hasher.combine(op)
            }
        case .octave_up,
             .octave_down,
             .tie,
             .repeat_start,
             .pitch_clear:
            break
        case .volume_macro,
             .timbre_macro,
             .arpeggio_macro,
             .pitch_macro,
             .vibrato_macro:
            hasher.combine(self.operands)
            break
        case .arpeggio_macro_end,
             .pitch_macro_end,
             .vibrato_macro_end:
            break
        case .statement_macro:
            hasher.combine(self.operands[0])
            break
        }

    }
    // 比較
    static func == (lhs: MMLCommand, rhs: MMLCommand) -> Bool {
        // 命令が違えば不成立
        if lhs.order != rhs.order {
            return false
        }
        // 命令ごとに
        switch lhs.order {
        case .note:
            if lhs.note_note == rhs.note_note && lhs.note_length == rhs.note_length {
                return true
            }
        case .rest:
            if lhs.rest_length == rhs.rest_length {
                return true
            }
        case .rest_nop,
             .length,
             .tempo,
             .volume,
             .pitch_shift,
             .octave,
             .tone,
             .repeat_end:
            if lhs.operands[0] == rhs.operands[0] {
                return true
            }
        case .octave_up,
             .octave_down,
             .tie,
             .repeat_start,
             .pitch_clear:
            return true
        case .volume_macro,
             .timbre_macro,
             .arpeggio_macro,
             .pitch_macro,
             .vibrato_macro:
            if lhs.operands == rhs.operands {
                return true
            }
        case .arpeggio_macro_end,
             .pitch_macro_end,
             .vibrato_macro_end:
            return true
        case .statement_macro:
            if lhs.operands[0] == rhs.operands[0] {
                return true
            }
        }
        // それ以外はfalse
        return false
    }
}
