//
//  MMLStream.mnemonic.swift
//  mml2nes
//
//  Created by MASAYUKI ISE on 2025/11/18.
//

extension MMLStream {
    // IntからUInt8への返還
    func IntToUInt8(_ val: Int) -> UInt8 {
        return UInt8(bitPattern: Int8(truncatingIfNeeded: val))
    }
    
    // 最適化
    func mnemonic() -> [UInt8] {
        
        var result: [UInt8] = []
        
        for cmd in self.getCommands() {
            switch cmd.order {
            case .note:
                // inst
                result.append(lilcaMMLOrder.note.rawValue)
                // note(op[2])
                result.append(IntToUInt8(cmd.operands[2]))
                // length(op[0])
                result.append(IntToUInt8(cmd.operands[0]))
                break
            case .rest:
                // inst
                result.append(lilcaMMLOrder.rest.rawValue)
                // length(op[0])
                result.append(IntToUInt8(cmd.operands[0]))
                break
            case .pitch_clear:
                // inst
                result.append(lilcaMMLOrder.pitch_clear.rawValue)
            case .pitch_shift:
                // inst
                result.append(lilcaMMLOrder.pitch_shift.rawValue)
                // pitch value(op[0])
                result.append(IntToUInt8(cmd.operands[0]))
            case .rest_nop:
                // inst
                result.append(lilcaMMLOrder.rest_nop.rawValue)
                // length(op[0])
                result.append(IntToUInt8(cmd.operands[0]))
                break
            case .repeat_start:
                // inst
                result.append(lilcaMMLOrder.repeat_start.rawValue)
                break
            case .repeat_end:
                // inst
                let inst = lilcaMMLOrder.repeat_end.rawValue
                // count(op[0])
                let _count = IntToUInt8(cmd.operands[0])
                // inst & count $Bc
                result.append(inst | (_count & 0x0F))
                break
            case .tone:
                let tn = Int(cmd.operands[0])
                let __tone = channel == .noise ? UInt8(tn<<3) : UInt8(tn)<<2
                let inst = lilcaMMLOrder.tone.rawValue
                // inst & tone $3t
                result.append(inst | (__tone & 0x0F))
                break
            case .octave:
                let oct = cmd.operands[0]
                let inst = lilcaMMLOrder.octave.rawValue
                result.append(inst | (UInt8(oct) & 0x0F))
                break
            case .octave_up:
                result.append(lilcaMMLOrder.octave_up.rawValue)
                break
            case .octave_down:
                result.append(lilcaMMLOrder.octave_down.rawValue)
                break
            case .volume:
                let vol = cmd.operands[0]
                let inst = lilcaMMLOrder.volume.rawValue
                result.append(inst | (UInt8(vol) & 0x0F))
                break
            case .statement_macro:
                let num = UInt16(cmd.tag.num)   // マクロ番号を取得
                let inst = lilcaMMLOrder.call.rawValue
                result.append(inst)
                let bnum = [UInt8(num & 0xFF), UInt8((num >> 8) & 0xFF)]
                result.append(contentsOf: bnum)
                break
            default:
                lilcaMeessage(.warning, #function, "Invalid Command: \(cmd.description))")
            }
        }
        return result
    }

}
