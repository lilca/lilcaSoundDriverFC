//
//  MMLChannel.swift
//  mml2nes
//
//  Created by MASAYUKI ISE on 2025/09/16.
//

enum MMLChannel: Int, CaseIterable {
    case square1 = 0
    case square2
    case triangle
    case noise
    case dpcm
    case none
//    case none
    var str:String {
        switch self {
        case .square1: return "SQ"
        case .square2: return "SQ"
        case .triangle: return "TR"
        case .noise: return "NZ"
        case .dpcm: return "DP"
        case .none: return "none"
        }
    }
    static func symbolToChannel(symbol: String) -> MMLChannel {
        switch symbol {
        case "A": return .square1
        case "B": return .square2
        case "C": return .triangle
        case "D": return .noise
        case "E": return .dpcm
        default: return .none
        }
    }
}
