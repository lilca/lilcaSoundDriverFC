;---------------------------------
; ゼロページポインタ領域
;---------------------------------
.segment "ZEROPAGE"
TMP_ADRESS:
    .res 1  ; LOW
    .res 1  ; HIGH
TMP_POSITION:
    .res 1  ; X
    .res 1  ; Y
TMP_PAGE:
    .res 1  ; $2000 or $2400 or $2800. or $2C00
TMP_VAL_8:
TMP_VAL_16:
    .res 1  ; テンポラリ
    .res 1  ; 16のHigh

;---------------------------------
; 文字列表示
; 使用レジスタ: A, Y
; データアドレス: Y:A
;---------------------------------
.segment "CODE"
.proc PrintString
    ; 引数アドレス取得設定
    STA TMP_ADRESS
    STY TMP_ADRESS+1
    ; 引数取得
    LDY #$00
    LDA (TMP_ADRESS), Y
    STA TMP_POSITION    ; X座標
    INY
    LDA (TMP_ADRESS), Y
    STA TMP_POSITION+1   ; Y座標

    ; 計算 Y * 32(temp:A)
    LSR                     ; A = y
    LSR
    LSR
    STA TMP_VAL_8     ; temp = y * 256 / 8
    LDA TMP_POSITION+1
    ASL
    ASL
    ASL
    ASL
    ASL                     ; temp:A = y * 32
    ; 計算 + X
    CLC
    ADC TMP_POSITION ;  + x座標
    TAX                     ; temp:X
    LDA TMP_VAL_8
    ADC #$00                   ; A:X 桁上げ
    ; 計算 + page $2X00    LDA 
    CLC
    ADC TMP_PAGE     ; A:X
    ; 格納
    STA $2006
    TXA
    STA $2006
    ;
    ; 出力
    ;
    LDY #$02
loop:
    LDA (TMP_ADRESS), Y   ; Aレジスタに文字取得
    BEQ done        ; ゼロなら終了
    ;
    ; 背景に設定
    STA $2007
    ; インクリメント
    INY
    BNE loop
    INC TMP_ADRESS+1  ; ゼロになったらHIGHをインクリメント
    JMP loop
done:
    RTS
.endproc
