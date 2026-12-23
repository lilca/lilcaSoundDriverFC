//
//  MMLStream.swift
//  mml2nes
//
//  Created by MASAYUKI ISE on 2025/09/14.
//

class MMLStream: CustomStringConvertible {

    var channel: MMLChannel
    private var commandStream: [MMLCommand]
    var bits: Double
    var label: String = ""
    
    init(channel: MMLChannel) {
        self.channel = channel
        self.bits = 0.0 // 長さの誤差
        self.commandStream = []
    }
    init(stream: MMLStream) {
        self.channel = stream.channel
        self.commandStream = stream.commandStream
        self.bits = stream.bits
    }

    var description: String {
        var result: String = ""
        for item in commandStream {
            result += item.description
        }
        return result
    }
    
    func append(_ cmds: [MMLCommand]) {
        self.commandStream.append(contentsOf: cmds)
    }
    func add(_ command: MMLCommand) {
        self.commandStream.append(command)
    }
    var countOfCommand: Int {
        return self.commandStream.count
    }
    func getCommands() -> [MMLCommand] {
        return self.commandStream
    }
    
    func isValidOctave(_ octave: Int) -> Bool { return (octave >= 1) && (octave <= 7) }
    func isValidTempo(_ tempo: Int) -> Bool { return (tempo >= 30) && (tempo <= 300) }
    func isValidLength(_ length: Int) -> Bool { return (length >= 1) && (length <= 64) }
    func isValidVolume(_ volume: Int) -> Bool { return (volume >= 0) && (volume <= 15) }
    func isValidTone(_ tone: Int, _ channel: MMLChannel) -> Bool { return (tone >= 0) && (tone <= (channel == .noise ? 1 : 3)) }
    func isValidHuten(_ huten: Int) -> Bool { return (huten >= 0) && (huten <= 3) }
    func isValidNote(_ note: Int) -> Bool { return (note >= 0) && (note <= 11)}
    func isValidRepeat(_ count: Int) -> Bool { return (count >= 1) && (count <= 255) }
    
    // ビット反転
    func bitReverse(_ val: UInt8) -> UInt8 {
        var value = val
        var result: UInt8 = 0
        for _ in 0..<8 {
            result <<= 1
            if (value & 0x01) != 0 {  // 1のとき
                result |= 1
            }
            value >>= 1
        }
        return result
    }
    // 長さ計算
    func calLength(len: Int, huten: Int, base: Int, tempo: Int, isPal: Bool=false) -> [UInt8] {
        var result: [UInt8] = []
        
        let fps: Double = isPal ? 50.0 : 60.0
        let length = len == -1 ? base : len
        var hu_len: Double = 1.0
        var huten_len: Double = 1.0
        for _ in 0..<huten {
            hu_len = hu_len / 2
            huten_len += hu_len
        }
        // 1分間の4分音符の数 = fps x 60[s] x 4分音符
        let A = fps * 60.0 * 4.0
        
        
        let raw = (A / Double(tempo) * ( huten_len / Double(length) ) )
        let rounded = UInt(raw)
        bits += raw - Double(rounded)
        var frames = rounded
        while frames > 0 {
            if frames > 255 {
                result.append(255)
                frames -= 255
            } else {
                result.append(UInt8(frames))
                frames = 0
            }
        }
        return result
    }
    func popBits() -> Bool {
        if bits >= 1.0 {
            bits -= 1.0
            return true
        }
        return false
    }
}
