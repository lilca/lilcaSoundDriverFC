//
//  MMLMeta.swift
//  mml2nes
//
//  Created by MASAYUKI ISE on 2025/09/14.
//

class MMLMeta: CustomStringConvertible {
    var val: Dictionary<String, String>
    
    init() {
        val = [:]
    }
    init(name: String, value: String) {
        val = [name : value]
    }
    init(val: [String : String] = [:]) {
        self.val = val
    }
    var description: String {
        var result: String = ""
        for (name, value) in val {
            result += "name=\(name): val=\(value)\n"
        }
        return result
    }
    
    func toCommentString() -> String {
        var result = ""
        for (name, value) in val {
            result += "; \(name): \(value)\n"
        }
        return result
    }
        
    func toSemanticString() -> String {
        var result = ""
        let labelString = val["LABEL"] ?? "Undefined"
        for (name, value) in val {
            if name == "TITLE" || name == "COMPOSER" || name == "PROGRAMMER" {
                result += "\(labelString)_\(name):\n"
                result += "\t.byte \"\(value)\", $00\n\n"
            }
        }
        return result
    }
    
    static func + (lhs: MMLMeta, rhs: MMLMeta) -> MMLMeta {
        let mergedVal = lhs.val.merging(rhs.val) { (_, new) in new }
        return MMLMeta(val: mergedVal)
    }
}
