//
//  MMLStream.constants.swift
//  mml2nes
//
//  Created by MASAYUKI ISE on 2025/12/25.
//

extension MMLStream {
    static let DEFAULT_LENGTH: Int = 4      // デフォルト 4分音符
    static let DEFAULT_TEMPO: Int = 120     // デフォルト テンポ120
    static let DEFAULT_OCTAVE: Int = 4      // デフォルト オクターブ4
    static let DEFAULT_VOLUME: Int = 10     // デフォルト ボリューム12
    // タイマカウンタの範囲
    static let MIN_PITCH_SQ = 8
    static let MAX_PITCH_SQ = 0x07FF
    static let MIN_PITCH_TR = 2
    static let MAX_PITCH_TR = 0x07FF
    static let MIN_PITCH_NZ = 0
    static let MAX_PITCH_NZ = 15
    //
    static let MIN_ABSOLUTE_NOTE = 0
    static let MAX_ABSOLUTE_NOTE = 71

    // 矩形波: C2~B7
    // 三角波: C1~B6
    static let timerTable: [UInt16] = [
        // O2
        0x06B5, // 1709
        0x0655, // 1613
        0x05F3, // 1523
        0x05A5, // 1437
        0x0546, // 1356
        0x0500, // 1280
        0x04B0, // 1208
        0x047C, // 1140
        0x0434, // 1076
        0x03F8, // 1016
        0x03BF, // 959
        0x0385, // 905
        // O3
        0x0356, // 854
        0x0326, // 806
        0x02F9, // 761
        0x02CE, // 718
        0x02A6, // 678
        0x0280, // 640
        0x025C, // 604
        0x023A, // 570
        0x021A, // 538
        0x01FB, // 507
        0x01DF, // 479
        0x01C4, // 452
        // O4
        0x01AB, // 427
        0x0192, // 403
        0x017C, // 380
        0x0167, // 359
        0x0152, // 338
        0x013F, // 319
        0x012D, // 301
        0x011C, // 284
        0x010C, // 268
        0x00FD, // 253
        0x00EF, // 239
        0x00E1, // 225
        // O5
        0x00D5, // 213
        0x00C9, // 201
        0x00BD, // 189
        0x00B3, // 179
        0x00A9, // 169
        0x009F, // 159
        0x0096, // 150
        0x008E, // 142
        0x0086, // 134
        0x007E, // 126
        0x0077, // 119
        0x0070, // 112
        // O6
        0x006A, // 106
        0x0064, // 100
        0x005E, // 94
        0x0059, // 89
        0x0054, // 84
        0x004F, // 79
        0x004B, // 75
        0x0046, // 70
        0x0042, // 66
        0x003F, // 63
        0x003B, // 59
        0x0038, // 56
        // O7
        0x0034, // 52
        0x0031, // 49
        0x002F, // 47
        0x002C, // 44
        0x0029, // 41
        0x0027, // 39
        0x0025, // 37
        0x0023, // 35
        0x0021, // 33
        0x001F, // 31
        0x001D, // 29
        0x001B  // 27
    ]
}
