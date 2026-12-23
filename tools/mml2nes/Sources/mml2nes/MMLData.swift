//
//  MMLData.swift
//  mml2nes
//
//  Created by MASAYUKI ISE on 2025/09/15.
//


struct MMLData {
    var square1: MMLStream
    var square2: MMLStream
    var triangle: MMLStream
    var noise: MMLStream
    var dpcm: MMLStream
    var meta: MMLMeta
    var volume_macro: [MMLVolumeMacro]
    var timbre_macro: [MMLTimbreMacro]
    var arpeggio_macro: [MMLArpeggioMacro]
    var pitch_macro: [MMLPitchMacro]
    var vibrato_macro: [MMLVibratoMacro]
    var dpcm_macro: [MMLDpcmMacro]
    var statement_macro: [MMLStatementMacro]
    init(_ square1: MMLStream,
         _ square2: MMLStream,
         _ triangle: MMLStream,
         _ noise: MMLStream,
         _ dpcm: MMLStream,
         _ meta: MMLMeta,
         _ volume_macro: [MMLVolumeMacro],
         _ timbre_macro: [MMLTimbreMacro],
         _ arpeggio_macro: [MMLArpeggioMacro],
         _ pitch_macro: [MMLPitchMacro],
         _ vibrato_macro: [MMLVibratoMacro],
         _ dpcm_macro: [MMLDpcmMacro],
         _ statement_macro: [MMLStatementMacro]) {
        self.square1 = square1
        self.square2 = square2
        self.triangle = triangle
        self.noise = noise
        self.dpcm = dpcm
        self.meta = meta
        self.volume_macro = volume_macro
        self.timbre_macro = timbre_macro
        self.arpeggio_macro = arpeggio_macro
        self.pitch_macro = pitch_macro
        self.vibrato_macro = vibrato_macro
        self.dpcm_macro = dpcm_macro
        self.statement_macro = statement_macro
    }
    func debugPrint() {
        //
        // 結果(モニタ)
        //
        let data = self
        print("\nメタ情報\n")
        print("\(data.meta.description)")
        print("\nボリュームマクロ\n")
        print("\(data.volume_macro.description)")
        print("\n音色マクロ\n")
        print("\(data.timbre_macro.description)")
        print("\nアルペジオマクロ\n")
        print("\(data.arpeggio_macro.description)")
        print("\nピッチマクロ\n")
        print("\(data.pitch_macro.description)")
        print("\nビブラートマクロ\n")
        print("\(data.vibrato_macro.description)")
        print("\nDPCMマクロ\n")
        print("\(data.dpcm_macro.description)")
        //--------
        print("\nステートメントマクロ\n")
        print("\(data.statement_macro.description)")
        //--------
        print("\n矩形波1\n")
        print(data.square1)
        print("\n矩形波2\n")
        print(data.square2)
        print("\n三角波\n")
        print(data.triangle)
        print("\nノイズ波\n")
        print(data.noise)
        print("\nDPCM\n")
        print(data.dpcm)
    }
    
    var labelString: String {
        return meta.val["LABEL"] ?? "Undefined"
    }
    func getStatementMacroLabel(num: Int) -> String {
        return self.labelString + "_ST_MACRO_" + String(num)
    }
}
