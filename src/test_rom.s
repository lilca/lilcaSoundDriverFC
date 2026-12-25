;------------------------------------------------------------
; サウンドテスト メインプログラム
;------------------------------------------------------------

;------------------------------------------------------------
; 定数
;------------------------------------------------------------
.define OAM_PAGE #$07

;------------------------------------------------------------
; NESヘッダー
;------------------------------------------------------------
.segment "HEADER"
.include "../inc/sound_header.inc"

;------------------------------------------------------------
; PPUレジスタ
;------------------------------------------------------------
.segment "BSS"
PPU_CTRL_REG_CLONE:
    .res 1
PPU_MASK_REG_CLONE:
    .res 1

;------------------------------------------------------------
; 曲データ(ROM)
;------------------------------------------------------------
.segment "DATA"
.include "../test/mml/etwas-mann.inc"
;.include "../test/mml/test_pitch.inc"
;.include "../test/mml/test_st_macro.inc"
;.include "../test/mml/test_tie.inc"
;.include "../test/mml/test_vibrato.inc"

;------------------------------------------------------------
; プログラムデータ(ROM)
;------------------------------------------------------------
; サブルーチンは各自セグメントに責任を持つ

.include "../inc/lib_print.inc"
.include "../inc/lib_controller.inc"
; ライブラリから
.import InitSoundPlayer, PlaySong, SoundPlayer
.importzp g_SoundAddress

.segment "CODE"
;------------------------------------------------------------
; パレット設定(全部,$0F,$00,$10,$20)
;------------------------------------------------------------
.proc SetPalettes
    LDA #$3F    ; 開始アドレス設定
    STA $2006
    LDA #$00
    STA $2006

    LDX #$08    ; パレット数
    LDY #$00
loop:
    LDA palette, Y
    STA $2007
    INY
    LDA palette, Y
    STA $2007
    INY
    LDA palette, Y
    STA $2007
    INY
    LDA palette, Y
    STA $2007
    LDY #$00
    DEX
    BNE loop
    RTS
palette:
    .byte $0F, $17, $30, $15
.endproc

;------------------------------------------------------------
; OAM設定
;------------------------------------------------------------
.proc InitOAMPage

    ; スプライト0
    LDY #$00
    LDA arrow+0
    STA $0700, Y
    INY
    LDA arrow+1
    STA $0700, Y
    INY
    LDA arrow+2
    STA $0700, Y
    INY
    LDA arrow+3
    STA $0700, Y
    INY
    ; それ以外の63個のスプライト
    LDX #63
loop:
    LDA other+0
    STA $0700, Y
    INY
    LDA other+1
    STA $0700, Y
    INY
    LDA other+2
    STA $0700, Y
    INY
    LDA other+3
    STA $0700, Y
    INY
    DEX
    BNE loop
    RTS
arrow:
    .byte $27    ; Y座標
    .byte $00    ; タイル番号
    .byte $00   ; 属性
    .byte $28   ; X座標
other:
    .byte $F0   ; Y座標
    .byte 5     ; タイル番号
    .byte $00   ; 属性
    .byte 40    ; X座標
.endproc


;------------------------------------------------------------
; ネーム＆属性テーブルゼロ埋め
;------------------------------------------------------------
.proc InitNameTable
    LDX #$00    ; カウンタ初期化値 = 0

    LDA #$20    ; 開始アドレス設定
    STA $2006
    LDA #$00
    STA $2006

    LDY #$04
loop:
    LDA #$00
    STA $2007
    INX
    BNE loop
    DEY
    BNE loop

    RTS
.endproc


;------------------------------------------------------------
; タイトル画面表示
;------------------------------------------------------------
.proc DisplayTitle
    LDA #$20        ; ページ設定($)
    STA TMP_PAGE

    LDY #>title
    LDA #<title
    JSR PrintString
    LDY #>songName
    LDA #<songName
    JSR PrintString
    LDY #>usage1
    LDA #<usage1
    JSR PrintString
    LDY #>usage2
    LDA #<usage2
    JSR PrintString

    RTS
title:
    .byte 6
    .byte 4
    .byte "A SOUND TEST"
    .byte $00
songName:
    .byte 6
    .byte 5
;    .byte "THE THEME OF LILCA"
    .byte "STATEMENT MACRO"
    .byte $00
usage1:
    .byte 6
    .byte 10
    .byte "A (PLAY  PAUSE)"
    .byte $00
usage2:
    .byte 6
    .byte 11
    .byte "UP;DOWN (SELECT A SONG)"
    .byte $00
.endproc

;-----------
; タイトルシーンスタート
;-----------
.proc TitleSceneStart
    ; PPU コントローラレジスタ
    LDA #%10001000  ; NMI有効 (b7=1)
                    ; わからん (b6=0)
                    ; スプライトサイズ 8x8(b5=0)
                    ; 背景tbl=$0000 (b4=0)
                    ; SP tbl=$1000 (b3=1)
                    ; VRAMの増分 (b2=0)
                    ; 基本ネームテーブル$2000 (b1,0 = 00)
    STA $2000
    STA PPU_CTRL_REG_CLONE
    ; PPUマスクレジスタ
    LDA #%00011110  ; SP(b4=1) & BG(b3=1) レンダリング(表示)
                    ; SP(b2=1) & BG(b1=1) 左端描画
                    ; 通常色(b0=0)
    STA $2001
    STA PPU_MASK_REG_CLONE
    ; PPU スクロールレジスタ初期化
    LDA #$00        ; X=0
    STA $2005
    LDA #$00        ; Y=0
    STA $2005

    RTS
.endproc

;------------------------------------------------------------
; カーソル移動
;------------------------------------------------------------
.proc MoveCursor
check_up:
    ; 上ボタンが押されているか 0=OFF, それ以外=ON
    IsPressed_1P JOY_UP_BUTTON
    BEQ check_down
    ; 押してたらカーソルの位置を変更
    LDA $0700
    SEC
    SBC #$08
    STA $0700
check_down:
    ; 下ボタンが押されているか 0=OFF, それ以外=ON
    IsReleased_1P JOY_DOWN_BUTTON
    BEQ check_left
    ; 押してたらカーソルの位置を変更
    LDA $0700
    CLC
    ADC #$08
    STA $0700
check_left:
    ; 左ボタンが押されているか 0=OFF, それ以外=ON
    IsReleased_1P JOY_LEFT_BUTTON
    BEQ check_right
    ; 押してたらカーソルの位置を変更
    LDA $0703
    SEC
    SBC #$08
    STA $0703
check_right:
    ; 右ボタンが押されているか 0=OFF, それ以外=ON
    IsReleased_1P JOY_RIGHT_BUTTON
    BEQ proc_end
    ; 押してたらカーソルの位置を変更
    LDA $0703
    CLC
    ADC #$08
    STA $0703

proc_end:
    RTS
.endproc

;------------------------------------------------------------
; NMIルーチン
; * 推奨処理順序
;   VBlank クリア
;   PPU更新
;   OAM
;   スクロール
;   APU
;   入力
;------------------------------------------------------------
NMI:
    ; VBlankクリア
    LDA $2002

    ; カーソル移動
    JSR MoveCursor

;------------------------------------------
; ここはデバッグエリア
;
    LDA #$01
    STA test_area
    STA test_area+1
    ;LDY #$2
    ;LDA REPEAT_STACK_SQ2_REG, Y ; $61, $81. $8161
    ;LDA #>Song_test_SQ2         ; $5E, $81 $815E + 3 
    ;STA test_area+2
                                ;pop後 $81
    LDA #$FF
    STA test_area+3

    LDY #>test_area
    LDA #<test_area
    ; Y:A
    JSR PrintString

;
;
;------------------------------------------


    ; OAM転送
    LDA OAM_PAGE
    STA $4014

    ; スクロール強制
    LDA #$00
    STA $2005
    STA $2005

    ; サウンド処理
    JSR SoundPlayer

    ; 入力をラッチ
    JSR LatchPlayer1

    RTI

;------------------------------------------------------------
; リセット
;------------------------------------------------------------
RESET:
    ; とりあえず
    SEI         ; 割り込み禁止
    CLD         ; デシマルモード無効

    ; スタック初期化
    LDX #$FF    ; X = 255(#FF)
    TXS         ; SP = X, スタック初期化(SP=#01FF)

    ; PPUリセットと安定化
    LDA $2002   ; 1回目 (VBlankフラグクリア)
    LDA $2002   ; 2回目 (念のため、一部のエミュレータ/実機で安定性が増す)

    ; NMIを無効にし、他はデフォルト（スプライト8x8、背景PT $0000、スプライトPT $0000、VRAMインクリメント+1、ネームテーブル$2000）
    ; PPUMASK ($2001) 初期化: 表示オフ、強調色なし、グレースケールなし (一旦クリア)
    LDA #$00
    STA $2000
    STA $2001

    ; ネーム＆属性テーブル初期化
    JSR InitNameTable
    ; OAM初期化
    JSR InitOAMPage
    ; パレット設定
    JSR SetPalettes


    ; 文字を出力
    JSR DisplayTitle


    ; タイトルシーンスタート
    JSR TitleSceneStart

    ; プレイヤー初期化
    JSR InitSoundPlayer
    ; 曲再生
    ; 曲
    LDA #<Song_tto_lilca
    ;LDA #<Song_test
    STA g_SoundAddress
    LDA #>Song_tto_lilca
    ;LDA #>Song_test
    STA g_SoundAddress+1
    JSR PlaySong

;------------------------------------------------------------
; メインループ
;------------------------------------------------------------
MainLoop:
    JMP MainLoop
; テスト用
.segment "BSS"
test_area:
    .res 2  ; 0, 1= x,y
debug_area:
    .res 1  ; 文字
    .res 1  ; FF

;------------------------------------------------------------
; IRQ割り込み
;------------------------------------------------------------
.segment "CODE"
IRQ:
    RTI

;------------------------------------------------------------
; 割り込みベクタ
;------------------------------------------------------------
.segment "VECTORS"
.word NMI       ; NMIハンドラ
.word RESET     ; リセットベクタ（スタート地点）
.word IRQ       ; IRQハンドラ（未使用）

;------------------------------------------------------------
; CHR-ROM
;------------------------------------------------------------
.segment "CHARS"
.incbin "../chr/test_rom.chr"