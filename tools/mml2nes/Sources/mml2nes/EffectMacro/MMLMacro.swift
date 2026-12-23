//
//  MMLMacro.swift
//  mml2nes
//
//  Created by MASAYUKI ISE on 2025/10/29.
//

protocol MMLMacro {
    var num: Int { get }
}

enum MMLMacroDef {
    static let LB_COMMAND: Int8 = -128
}

extension Array where Element: MMLMacro {
    func get(num: Int) -> Element? {
        return first { $0.num == num }
    }
}
