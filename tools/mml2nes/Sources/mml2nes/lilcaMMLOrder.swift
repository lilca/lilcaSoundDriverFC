//
//  lilcaMMLOrder.swift
//  mml2nes
//
//  Created by MASAYUKI ISE on 2025/09/16.
//

// 最終出力の命令セット
enum lilcaMMLOrder {
    case note
    case rest
    case rest_nop
    case volume
    case tone
    case pitch_clear
    case pitch_shift
    case octave
    case octave_up
    case octave_down
//    case length
    case repeat_start
    case repeat_end
    case call
    case ret
    case volume_macro
    case timbre_macro
    case arpeggio_macro
    case pitch_macro
    case vibrato_macro
    
    case arpeggio_macro_end
    case pitch_macro_end
    case vibrato_macro_end
    
    case stop
    
    var rawValue: UInt8 {
        switch self {
        case .note:  return 0x00
        case .rest:  return 0x10
        case .rest_nop: return 0x1F
        case .volume: return 0x20
        case .tone:  return 0x30
        case .pitch_clear: return 0x40
        case .pitch_shift: return 0x41
        case .octave: return 0x50
        case .octave_up: return 0x60
        case .octave_down: return 0x70
//        case .length: return 0x08
        case .repeat_start: return 0xA0
        case .repeat_end: return 0xB0
        case .call: return 0xC0
        case .ret: return 0xD0
        case .volume_macro: return 0x80
        case .timbre_macro: return 0x81
        case .arpeggio_macro: return 0x82
        case .pitch_macro: return 0x83
        case .vibrato_macro: return 0x84
        case .arpeggio_macro_end: return 0x8C
        case .pitch_macro_end: return 0x8D
        case .vibrato_macro_end: return 0x8E
        case .stop:  return 0xFF
        }
    }
}
