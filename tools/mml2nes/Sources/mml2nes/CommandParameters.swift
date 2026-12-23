//
//  CommandParameters.swift
//  mml2nes
//
//  Created by MASAYUKI ISE on 2025/10/21.
//

import Foundation

class CommandParameters {
    var isPal: Bool = false
    var isDisplayParsed = false
    var isDisplayApplied = false
    var isDisplayOptimized = false
    var isDisplayOutput = false
    var inputURL: URL?
    var isError: Bool = false
    var message: String = ""

    var framesPerSecont: Int {
        return isPal ? 50 : 60
    }
    
    init(_ args: [String]) {
        for (idx, item) in args.enumerated() {
            if idx == 0 {
                isError = true
                message = "Few parametes: \(args.count).\n"
            }
            else if idx == 1 {
                inputURL = URL(fileURLWithPath: item)
                isError = false
                message = "No Error.\n"
            }
            else if item == "-pal" {
                isPal = true
            }
            else if item.prefix(2) == "-d" {
                let start = item.index(item.startIndex, offsetBy: 2)
                let restString = String(item[start...])
                isDisplayParsed = restString.contains("P")
                isDisplayApplied = restString.contains("A")
                isDisplayOptimized = restString.contains("o")
                isDisplayOutput = restString.contains("O")
            }
            else if item == "-h" {
                print("mml2nes ver1.0\n")
                print("Usage: mml2nes <Input File> [options]\n")
                print(" <Input File> : Input MML File.\n")
                print("Options\n")
                print("         -pal : Compile for PAL systems.\n")
                print("          -d\n")
                print("              P : Display parsed result.\n")
                print("              A : Display applied result.\n")
                print("              o : Display optimized result.\n")
                print("              O : Display optimized result.\n")
                print("           -h : Show this help message and version infomation.\n")
            }
        }
    }
    
}
