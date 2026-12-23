;---------------------------------
; 定数
;---------------------------------
.define JOY1_REG $4016
.define JOY2_REG $4017

.define JOY_A_BUTTON #$01
.define JOY_B_BUTTON #$02
.define JOY_SELECT_BUTTON #$04
.define JOY_SART_BUTTON #$08
.define JOY_UP_BUTTON #$10
.define JOY_DOWN_BUTTON #$20
.define JOY_LEFT_BUTTON #$40
.define JOY_RIGHT_BUTTON #$80

;---------------------------------
; ボタンを押した1P
; 1=true, 0=false
; RLDUSsBA
;---------------------------------
.macro IsPressed_1P button_mask
    LDA Player1_Status
    AND Player1_Modified
    AND button_mask
.endmacro
;---------------------------------
; ボタンを離した1P
; 1=true, 0=false
; RLDUSsBA
;---------------------------------
.macro IsReleased_1P button_mask
    LDA Player1_Status
    EOR #$FF    ; 反転
    AND Player1_Modified
    AND button_mask
.endmacro

.segment "BSS"
;---------------------------------
; コントローラステータス
;---------------------------------
Player1_Status:
    .res 1
Player1_Modified:
    .res 1
Player2_Status:
    .res 1
Player2_Modified:
    .res 1

.segment "CODE"
;---------------------------------
; 1Pコントローラステータス更新
; Player1_Status    LRUDSsBA S=Start s=Select
; Player1_Modified  0=same, 1=Change
; Status, Modified
;      0         0  Releasing !STS and !MOD == 1
;      0         1  Released  !STS and  MOD == 1
;      1         0  Pressing   STS and !MOD == 1
;      1         1  Pressed    STS and  MOD == 1
;---------------------------------
.proc LatchPlayer1
    ; Y=前回のコントローラ状態
    LDY Player1_Status
    ; ラッチさせる
    LDA #$01
    STA JOY1_REG
    LDA #$00
    STA JOY1_REG
    ; 読み取り
    LDX #$08
loop:
    LDA JOY1_REG
    AND #$01    ; マスク(値は０番ビットだけ)
    ROR A
    ROR Player1_Status
    DEX 
    BNE loop
    ; 変化を記録
    TYA ;前回ステータス
    EOR Player1_Status
    STA Player1_Modified
    RTS
.endproc