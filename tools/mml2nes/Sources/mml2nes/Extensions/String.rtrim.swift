//
//  String.rtrim.swift
//  mml2nes
//
//  Created by MASAYUKI ISE on 2026/03/09.
//

extension String {
    func rtrim() -> String {
        String(self.reversed().drop { $0.isWhitespace }.reversed())
    }
}
