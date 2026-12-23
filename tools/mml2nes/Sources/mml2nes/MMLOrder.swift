//
//  MMLOrder.swift
//  mml2nes
//
//  Created by MASAYUKI ISE on 2025/09/13.
//

// MML上の命令セット
enum MMLOrder {
    //
    case note           // op1: 長さ, op2: 付点, op3:音階(0-93)　 *
    case rest           // op1: 長さ(-1=デフォ) op2: 付点*
    case rest_nop       // op1: 長さ
    //
    case tempo          // op1: テンポ(150e.t.c.)
    case length         // op1: 長さ
    case octave         // op1: 1-8?
    case octave_up      // なし
    case octave_down    // なし
    case volume         // op1: 音量(0-15)
    case tone           // op1: 音色番号(duty比)
    case tie            // なし タイ記号
    case pitch_clear    // シフトピッチをクリア
    case pitch_shift    // op1: 変量-127~126
    case repeat_start   // なし
    case repeat_end     // op1:繰返し回数 *
    // エフェクトマクロ
    case volume_macro   // ボリュームマクロ
    case timbre_macro   // 音色マクロ
    case arpeggio_macro // アルペジオマクロ開始
    case pitch_macro    // ピッチマクロ開始
    case vibrato_macro  // ビブラートマクロ開始
    case arpeggio_macro_end // アルペジオマクロ終了
    case pitch_macro_end    // ピッチマクロ終了
    case vibrato_macro_end  // ビブラートマクロ終了
    // ステートメントマクロ
    case statement_macro     // ステートメントマクロ
    
}
