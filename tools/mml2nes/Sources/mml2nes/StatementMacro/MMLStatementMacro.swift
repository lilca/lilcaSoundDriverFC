//
//  MMLStatementMacro.swift
//  mml2nes
//
//  Created by MASAYUKI ISE on 2026/03/03.
//

class MMLStatementMacro: CustomStringConvertible {
    var stream: MMLStream
    var num: Int
    var name: String
    
    init(num: Int, name: String, stream: MMLStream) {
        self.num = num
        self.name = name
        self.stream = stream
    }
    
    var description: String {
        var result: String = "\n\(name)(\(stream.channel.str)):\n"
        for item in stream.getCommands() {
            result += item.description
        }
        return result

    }
}
