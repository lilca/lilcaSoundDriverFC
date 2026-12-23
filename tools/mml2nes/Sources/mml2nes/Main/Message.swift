//
//  Message.swift
//  mml2nes
//
//  Created by MASAYUKI ISE on 2026/02/25.
//

enum lilcaMessageLevel {
    case info
    case warning
    case error
}
func lilcaMeessage(_ level: lilcaMessageLevel, _ scope: String, _ msg: String) {
    switch level {
    case .info:
        print("Info"+": \(msg) [in \(scope)]")
    case .warning:
        print("Warning"+": \(msg) [in \(scope)]")
    case .error:
        print("Error"+": \(msg) [in \(scope)]")
    }
}
