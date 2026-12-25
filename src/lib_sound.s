;------------------------------------------------------------
; エントリーなど
;------------------------------------------------------------
.export InitSoundPlayer, PlaySong, SoundPlayer
.exportzp g_SoundAddress

;------------------------------------------------------------
; 各パラメータのデフォルト
;------------------------------------------------------------
.define DEFAULT_VOLUME  10
.define DEFAULT_OCTAVE  4
.define DEFAULT_PITCH   0
.define DEFAULT_TONE    %00110000
.define REPEAT_BUFFER_SIZE 4
.define TIMER_COUNTER_MASK $07FF    ; タイマーカウンタのマスク値
                                    ; (#TIMER_COUNTER_MASK で ANDして)

;------------------------------------------------------------
; プレイヤーステータス
;------------------------------------------------------------
.define SOUND_PLAYER_STOP       $00
.define SOUND_PLAYER_PLAYING    $01
.define SOUND_PLAYER_PAUSE      $80

;------------------------------------------------------------
; 各チャンネルのデフォルト
;------------------------------------------------------------
.define DEF_4000    %00110000
    ; b7&b6 Duty
    ; b5=1 インデックス無視
    ; b4=1 無限再生
    ; b3-0 音量
.define DEF_4004    %00110000
.define DEF_4008    %11111111
.define DEF_4008_STOP %00000000
    ; b7= レングスカウンタ無視
    ; b6-b0 リニアカウンタ値
.define DEF_400C    %00110000
    ; b7=1 長さループ(永遠)
    ; b6=1 固定音量
    ; b5-b4: 未使用
    ; b3-b0 音量
;------------------------------------------------------------
; マクロ
;------------------------------------------------------------
; ポインタを進める
.macro Macro_ForwardPointer count
    LDA g_Pointer
    CLC
    ADC #count
    STA g_Pointer
    LDA g_Pointer+1
    ADC #$00
    STA g_Pointer+1
.endmacro

; ピッチ += ピッチデルタ
; 依存 X, Y
.macro Macro_AmountPitch
    LDY g_Channel
    LDA PITCH_DELTA_REG, Y
    BEQ @pass
    TAX
    TYA
    ASL
    TAY
    TXA
    CLC
    ADC PITCH_VALUE_REG, Y
    STA PITCH_VALUE_REG, Y
    INY
    ; MSBチェック
    TXA
    AND #$80
    BNE @negative     ; DELTAは負の数
    ; DELTAは正の整数
    LDA #$00
    JMP @end
@negative:
    LDA #$FF
@end:
    ADC PITCH_VALUE_REG, Y
    STA PITCH_VALUE_REG, Y
@pass:
.endmacro

;---------------------------------
; コントローラステータス
;---------------------------------
.segment "ZEROPAGE"
;--- 汎用エリア(使い捨て)
g_SoundAddress:       ; サウンド用アドレスバッファ 汎用
    .res    2
g_SoundVar:         ; 汎用(1バイト、２バイト兼用)
    .res    2

;--- 全チャンネル用
g_Pointer:
    .res    2
g_Channel:
    .res    1
;--- 各チャンネルのレジスタ
; プレイカウント(音の長さ)
PLAYCOUNT_REG_ZERO:
SQ1_playCount:
    .res    1   ; 矩形波1 プレイカウント(音の長さ)
SQ2_playCount:
    .res    1   ; 矩形波2 プレイカウント(音の長さ)
TRI_playCount:
    .res    1   ; 三角波 プレイカウント(音の長さ)
NOZ_playCount:
    .res    1   ; ノイズ プレイカウント(音の長さ)

; ポインタ(曲データの)
POINTER_REG_ZERO:
SQ1_pointer:
    .res    2   ; 矩形波1 ポインタ
SQ2_pointer:
    .res    2   ; 矩形波2 ポインタ
TRI_pointer:
    .res    2   ; 三角波 ポインタ
NOZ_pointer:
    .res    2   ; ノイズ ポインタ

; ピッチシフト
PITCH_VALUE_REG:
    .res 2  ; 矩形波１ シフト値
    .res 2  ; 矩形波２ シフト値
    .res 2  ; 三角波   シフト値
    .res 2  ; ノイズ波 シフト値

.segment "BSS"
; プレイヤーステータス
SoundPlayerStatus:
    .res    1   ;  0=停止, 1=再生中, $80=一時停止

; トーン
TONE_REG:
    .res    1   ; 矩形波1
    .res    1   ; 矩形波2
    .res    1   ; 三角波(実質無効)
    .res    1   ; ノイズ(実質無効)
; オクターブ
OCTAVE_REG:
    .res    1   ; 矩形波1
    .res    1   ; 矩形波2
    .res    1   ; 三角波
    .res    1   ; ノイズ
; ピッチ変化量/フレーム
PITCH_DELTA_REG:
    .res    1   ; 矩形波1
    .res    1   ; 矩形波2
    .res    1   ; 三角波
    .res    1   ; ノイズ
; ボリューム
VOLUME_REG:
    .res    1   ; 矩形波1
    .res    1   ; 矩形波2
    .res    1   ; 三角波(実質無効)
    .res    1   ; ノイズ
; 繰り返し深さ
REPEAT_DEPTH_REG:
    .res    1   ; 矩形波1
    .res    1   ; 矩形波2
    .res    1   ; 三角波
    .res    1   ; ノイズ

; 繰り返しスタック
; Struct Stack {
;   count: UInt8
;   reserved: UInt8
;   address: UInt16
; }
REPEAT_STACK_SQ1_REG:
    .res    (REPEAT_BUFFER_SIZE*4)  ; 繰り返し用スタック CNT, Rev, ADR-low, ADR-high
REPEAT_STACK_SQ2_REG:
    .res    (REPEAT_BUFFER_SIZE*4)  ; 繰り返し用スタック
REPEAT_STACK_TRI_REG:
    .res    (REPEAT_BUFFER_SIZE*4)  ; 繰り返し用スタック CNT, Rev, ADR-low, ADR-high
REPEAT_STACK_NOZ_REG:
    .res    (REPEAT_BUFFER_SIZE*4)  ; 繰り返し用スタック

;---------------------------------
; ノートテーブル base = PulseTimerTable:
; address = base + note * 2
;---------------------------------
.segment "RODATA"; "DATA"
.include "./lib_sound_table.inc"


;---------------------------------
; コード部分
;---------------------------------
.segment "CODE"

;------------------------------------------------------------
; プッシュ＆ポップ
;------------------------------------------------------------
;
; ポインタをプッシュ   A, Y 壊れる
; usage: g_SoundAddress
; EACH_STACK[index*4] = $FF, EACH_STACK[index*4+2] = (uint16_t)address
; INDEX[g_Channel] += 1
.proc pushPointer

    ; スタックアドレスをゼロページへコピー
    ; チェンネルの分岐
    LDA g_Channel
    BNE sq2
    ; 矩形波1なら
    LDA #<REPEAT_STACK_SQ1_REG  ; g_SoundAddress = REPEAT_STACK_REG
    STA g_SoundAddress
    LDA #>REPEAT_STACK_SQ1_REG
    STA g_SoundAddress+1
    JMP next
    ; 矩形波2なら
sq2:
    CMP #$01
    BNE tri
    LDA #<REPEAT_STACK_SQ2_REG  ; g_SoundAddress = REPEAT_STACK_REG
    STA g_SoundAddress
    LDA #>REPEAT_STACK_SQ2_REG
    STA g_SoundAddress+1
    JMP next
tri:
    CMP #$02
    BNE noz
    LDA #<REPEAT_STACK_TRI_REG  ; g_SoundAddress = REPEAT_STACK_REG
    STA g_SoundAddress
    LDA #>REPEAT_STACK_TRI_REG
    STA g_SoundAddress+1
    JMP next
noz:
    CMP #$03
    BNE pcm
    LDA #<REPEAT_STACK_NOZ_REG  ; g_SoundAddress = REPEAT_STACK_REG
    STA g_SoundAddress
    LDA #>REPEAT_STACK_NOZ_REG
    STA g_SoundAddress+1
    JMP next
pcm:
next:
    ; カウンタを$FFに設定
    LDY g_Channel
    LDA REPEAT_DEPTH_REG, Y     ; 該当チャンネルのバッファの数
    ASL
    ASL      ; Y = Index* 4
    ; ベースアドレスを加える
    CLC     
    ADC g_SoundAddress
    STA g_SoundAddress
    LDA g_SoundAddress+1
    ADC #$0
    STA g_SoundAddress+1    ; STACK[index*4]
    ; FF格納
    LDY #$0
    LDA #$FF
    STA (g_SoundAddress), Y
    ; pointerのアドレスをプッシュ
    INY
    INY         ; Y = Index * 4 + 2
    LDA g_Pointer
    STA (g_SoundAddress), Y ;STACK[Index*4+1] = g_Pointer[0]
    INY ; cnt, 未使用, addr_low, addr_high
    LDA g_Pointer+1
    STA (g_SoundAddress), Y ; STACK[Index*4+2] = g_Pointer[1]
    ; インデックス 兼 プッシュされてる数 を更新
    LDY g_Channel
    LDA REPEAT_DEPTH_REG, Y
    CLC
    ADC #$01
    STA REPEAT_DEPTH_REG, Y ; INDEX_REG[g_Channel] = INDEX_REG[g_Channel]+1

    RTS
.endproc

;
; ポインタアドレス取得 A, Y ,g_SoundAddress 壊れる
; usage: g_SoundAddress
; g_SoundAddress = EACH_STACK[index*4+2]
; if EACH_STACK[index*4] == 0 {
;     INDEX[g_Channel] -= 1
;     g_Pointer+=2
; else {
;     g_Pointer = (uint16_t)EACH_STACK[index*4+2]
;     EACH_STACK[index*4] -= 1
; }

.proc popPointer
    ; スタックアドレスをゼロページへコピー
    LDA g_Channel
    BNE sq2
    ; 矩形波1なら
    LDA #<REPEAT_STACK_SQ1_REG  ; g_SoundAddress = REPEAT_STACK_REG
    STA g_SoundAddress
    LDA #>REPEAT_STACK_SQ1_REG
    STA g_SoundAddress+1
    JMP next
    ; 矩形波2なら
sq2:
    CMP #$01
    BNE tri
    LDA #<REPEAT_STACK_SQ2_REG  ; g_SoundAddress = REPEAT_STACK_REG
    STA g_SoundAddress
    LDA #>REPEAT_STACK_SQ2_REG
    STA g_SoundAddress+1
    JMP next
tri:
    CMP #$02
    BNE noz
    LDA #<REPEAT_STACK_TRI_REG  ; g_SoundAddress = REPEAT_STACK_REG
    STA g_SoundAddress
    LDA #>REPEAT_STACK_TRI_REG
    STA g_SoundAddress+1
    JMP next
noz:
    CMP #$03
    BNE pcm
    LDA #<REPEAT_STACK_NOZ_REG  ; g_SoundAddress = REPEAT_STACK_REG
    STA g_SoundAddress
    LDA #>REPEAT_STACK_NOZ_REG
    STA g_SoundAddress+1
    JMP next
pcm:
    ; ここまでで g_SoundAddress = REPEAT_STACK_xxx_REG
next:
    ; X=インデックス
    LDY g_Channel
    LDA REPEAT_DEPTH_REG, Y     ; 該当チャンネルのバッファの数
    TAX                         ; indexは1多いので -1
    DEX                         ;  "REPEAT_DEPTH_REG[g_Channel] - 1"
    TXA
    ASL
    ASL      ; A = Index* 4 "(REPEAT_DEPTH_REG[g_Channel]-1) * 4"
    CLC
    ADC #$02    ; A= Index*4+2 "(REPEAT_DEPTH_REG[g_Channel]-1) * 4 + 2 " = popするアドレスの位置
    ; ベースアドレスを加える
    CLC     
    ADC g_SoundAddress  
    STA g_SoundAddress
    LDA g_SoundAddress+1
    ADC #$0
    STA g_SoundAddress+1    ; g_SoundAddress = STACK[index*4+2]
    ; アドレスをg_SoundAddressへ
    LDY #$0
    LDA (g_SoundAddress), Y
    STA g_Pointer
    INY
    LDA (g_SoundAddress), Y
    STA g_Pointer+1
    ; ここまで g_Pointer = REPEAT_STACK_XXX_REG[ REPEAT_DEPTH_REG[g_Channel]]

    RTS
.endproc


;------------------------------------------------------------
; サウンドプレイヤー初期化
;------------------------------------------------------------
.proc InitSoundPlayer
    ; 停止状態に
    LDA #SOUND_PLAYER_STOP
    STA SoundPlayerStatus
    RTS
.endproc

;------------------------------------------------------------
; サウンドプレイヤー
;------------------------------------------------------------
.proc SoundPlayer
    ; プレイヤーステータス確認
    LDA SoundPlayerStatus
    CMP #SOUND_PLAYER_PLAYING
    BEQ start
    RTS

start:
    LDA #$00    ; 矩形1
    STA g_Channel
    LDA SQ1_playCount
    BNE countDown   ;再生中
    JSR Fetch       ; カウンタがゼロなら次のデータをフェッチ
countDown:
    DEC SQ1_playCount
    ; ピッチを更新
    Macro_AmountPitch   ; A,X,Y無保証
    ; ピッチ変化があればタイマー更新
    LDA PITCH_DELTA_REG
    BEQ next1
    LDA PITCH_VALUE_REG
    STA $4002
    LDA PITCH_VALUE_REG+1
    AND #$07
    STA $4003
next1:

    
    LDA #$01    ; 矩形2
    STA g_Channel
    LDA SQ2_playCount
    BNE countDown2   ;再生中
    JSR Fetch        ; カウンタがゼロなら次のデータをフェッチ
countDown2:
    DEC SQ2_playCount
    ; ピッチを更新
    Macro_AmountPitch   ; A,X,Y無保証
    ; ピッチ変化があればタイマー更新
    LDA PITCH_DELTA_REG+1
    BEQ next2
    LDA PITCH_VALUE_REG+2
    STA $4006
    LDA PITCH_VALUE_REG+3
    AND #$07
    STA $4007
next2:


    LDA #$02    ; 三角
    STA g_Channel
    LDA TRI_playCount
    BNE countDown3   ; 再生中
    JSR Fetch        ; カウンタがゼロなら次のデータをフェッチ
countDown3:
    DEC TRI_playCount
    ; ピッチを更新
    Macro_AmountPitch   ; A,X,Y無保証
    ; ピッチ変化があればタイマー更新
    LDA PITCH_DELTA_REG+2
    BEQ next3
    LDA PITCH_VALUE_REG+4
    STA $400A
    LDA PITCH_VALUE_REG+5
    AND #$07
    STA $400B
next3:


    LDA #$03    ; ノイズチャンネル
    STA g_Channel
    LDA NOZ_playCount
    BNE countDown4   ; 再生中
    JSR Fetch        ; カウンタがゼロなら次のデータをフェッチ
countDown4:          ; 再生中のとき
    DEC NOZ_playCount
    ; ピッチを更新
    Macro_AmountPitch   ; A,X,Y無保証
    ; ピッチ変化があればタイマー更新
    LDA PITCH_DELTA_REG+3
    BEQ next4
    LDA PITCH_VALUE_REG+6
    AND #$0F
    STA $400E
next4:


    RTS
.endproc

;---------------------------------
; 曲を再生
; use: A
; Arg: g_SoundAddress(曲のアドレス)
; Return: なし
;---------------------------------
; Song_tto_lilca

.proc PlaySong
    ; アドレスをポインタにセット
    ; 矩形波1
    LDY #$0
    LDA (g_SoundAddress), Y
    STA SQ1_pointer
    INY
    LDA (g_SoundAddress), Y
    STA SQ1_pointer+1
    ; 矩形波2
    INY
    LDA (g_SoundAddress), Y
    STA SQ2_pointer
    INY
    LDA (g_SoundAddress), Y
    STA SQ2_pointer+1
    ; 三角波
    INY
    LDA (g_SoundAddress), Y
    STA TRI_pointer
    INY
    LDA (g_SoundAddress), Y
    STA TRI_pointer+1
    ; ノイズ
    INY
    LDA (g_SoundAddress), Y
    STA NOZ_pointer
    INY
    LDA (g_SoundAddress), Y
    STA NOZ_pointer+1

    ; チャンネル初期化
    LDA #%00001111  ; チャンネル1をON
                    ; b7-5 reserved
                    ; b4 DPCM
                    ; b3 Noise
                    ; b2 Triangle
                    ; b1 Square 2
                    ; b0 Square 1
    STA $4015

    ; 矩形波1変数初期化
    JSR SoundInitSQ1
    JSR SoundInitSQ2
    JSR SoundInitTRI
    JSR SoundInitNOZ

    ; プレイヤーステータス変更
    LDA #SOUND_PLAYER_PLAYING
    STA SoundPlayerStatus

    RTS
.endproc

;---------------------------------
; 矩形波1を初期化
; use: A
; Return: なし
;---------------------------------
.proc SoundInitSQ1
    LDA #$00
    STA REPEAT_DEPTH_REG
    LDA #$01
    STA SQ1_playCount
    LDA #DEFAULT_OCTAVE
    STA OCTAVE_REG
    LDA #DEFAULT_TONE
    STA TONE_REG
    LDA #DEFAULT_VOLUME
    STA VOLUME_REG
    LDA #$0
    STA PITCH_DELTA_REG
    STA PITCH_VALUE_REG
    STA PITCH_VALUE_REG+1

    ; チャンネル設定
    LDA #DEF_4000
    
    STA $4000
    ; 音量ゼロなのでならない
    LDA #01
    STA $4002
    STA $4003
    RTS
.endproc

;---------------------------------
; 矩形波2を初期化
; use: A
; Return: なし
;---------------------------------
.proc SoundInitSQ2
    LDA #$00
    STA REPEAT_DEPTH_REG+1
    LDA #$01
    STA SQ2_playCount
    LDA #DEFAULT_OCTAVE
    STA OCTAVE_REG+1
    LDA #DEFAULT_TONE
    STA TONE_REG+1
    LDA #DEFAULT_VOLUME
    STA VOLUME_REG+1
    LDA #$0
    STA PITCH_DELTA_REG+1
    STA PITCH_VALUE_REG+2
    STA PITCH_VALUE_REG+3

    ; チャンネル設定
    LDA #DEF_4004
    
    STA $4004
    ; 音量ゼロなのでならない
    LDA #01
    STA $4006
    STA $4007
    RTS
.endproc

;---------------------------------
; 三角波を初期化
; use: A
; Return: なし
;---------------------------------
.proc SoundInitTRI
    LDA #$00
    STA REPEAT_DEPTH_REG+2
    LDA #$01
    STA TRI_playCount
    LDA #DEFAULT_OCTAVE
    STA OCTAVE_REG+2
    ;LDA #DEFAULT_TONE
    ;STA TONE_REG+2
    ;LDA #DEFAULT_VOLUME
    ;STA VOLUME_REG+2
    LDA #$0
    STA PITCH_DELTA_REG+2
    STA PITCH_VALUE_REG+4
    STA PITCH_VALUE_REG+5

    ; チャンネル設定
    LDA #DEF_4008

    STA $4008
    ; 音量ゼロ(レングスゼロ)
    LDA #00
    STA $400A
    STA $400B
    RTS
.endproc

;---------------------------------
; ノイズを初期化
; use: A
; Return: なし
;---------------------------------
.proc SoundInitNOZ
    LDA #$00
    STA REPEAT_DEPTH_REG+3
    LDA #$01
    STA NOZ_playCount
    LDA #DEFAULT_OCTAVE
    STA OCTAVE_REG+3
    LDA #DEFAULT_TONE
    STA TONE_REG+3
    LDA #DEFAULT_VOLUME
    STA VOLUME_REG+3
    LDA #$0
    STA PITCH_DELTA_REG+3
    STA PITCH_VALUE_REG+6
    STA PITCH_VALUE_REG+7


    ; チャンネル設定
    LDA #DEF_400C

    STA $400C
    ; 音量ゼロなのでならない
    ;LDA #%00000000  ; b7=0 通常, =1短周期(トーンで制御)
                    ; b6-b4 未使用
                    ; b3-b0 周期インデックス
    ;STA $400E
    ; これを実行しちゃうと音が鳴る
    ;LDA #%00000000  ; b7-b3 レングスカウンタ
                    ; b2-b0 未使用
    ;STA $400F
    RTS
.endproc

;---------------------------------
; ノートテーブル取得
; use: A, X, Y
; Arg: X=note, Y=octave:
; Return: g_SoundVar(2byte)
;---------------------------------
.proc GetFreqTimer
    ; X=note, Y=octave
    ; ノイズならノートを返す
    LDA g_Channel
    CMP #$03
    BNE start
    TXA
    ;STA g_SoundVar     確認後削除
    STA PITCH_VALUE_REG+6
    LDA #$00
    ;STA g_SoundVar+1       確認後削除
    STA PITCH_VALUE_REG+7
    RTS
    ; SoundTimerAddress = octave x 12
start:
    LDA #0
    DEY     ; o2c=0のインデックスなのでoctave-2
    DEY
loop:
    BEQ next
    CLC
    ADC #12
    DEY
    BNE loop
next:
    STA g_SoundAddress
    ; SoundTimerAddress = octave x 12 + note
    TXA
    CLC
    ADC g_SoundAddress  ; +note
    STA g_SoundAddress
    ; テーブルは２バイト単位なのでx2
    LDA #0
    STA g_SoundAddress+1
    CLC
    ROL g_SoundAddress
    ROL g_SoundAddress+1
    ; SoundTimerAddress += PulseTimerTable
    CLC
    LDA g_SoundAddress
    ADC #<PulseTimerTable
    STA g_SoundAddress
    LDA g_SoundAddress+1
    ADC #>PulseTimerTable
    STA g_SoundAddress+1
    ; タイマー値取得
    LDY #0
    LDA (g_SoundAddress), Y
    STA g_SoundVar
    LDY #1
    LDA (g_SoundAddress), Y
    STA g_SoundVar+1
    ;----update 2026-01-19
    ; 各チャンネルのタイマー値に保存
    LDA g_Channel   ; Y = channel x 2
    ASL
    TAY
    LDA g_SoundVar
    STA PITCH_VALUE_REG, Y
    INY
    LDA g_SoundVar+1
    STA PITCH_VALUE_REG, Y

    RTS
.endproc

;---------------------------------
; 矩形波フェッチ
; use: A, X, Y, g_SoundAddress, g_SoundVar
; Arg: g_Channel=channel(0 or 1)
; Return: なし
;---------------------------------
.proc Fetch

    ; ポインタアドレス取得
    LDA g_Channel
    ASL     ; A = X * 2
    TAX
    LDA POINTER_REG_ZERO, X
    STA g_Pointer
    LDA POINTER_REG_ZERO+1, X
    ; ゼロページだからキャリーは省略
    STA g_Pointer+1
    ; g_SoundAddress = pointer
next_command:
    ; バッファ内のポインタの位置から値取得
    LDY #0  ; pointerの相対位置
    LDA (g_Pointer), Y       ; A=buffer[ptr]
    ; 命令だけ残す
    AND #$F0
    ; 分岐
    CMP #$00
    BEQ Relay_Note
    CMP #$10
    BEQ Relay_Rest
    CMP #$20
    BEQ Relay_Volume
    CMP #$30
    BEQ Relay_Tone
    CMP #$40
    BEQ Relay_Pitch
    CMP #$50
    BEQ Relay_Octave
    CMP #$60
    BEQ Relay_OctaveUp
    CMP #$70
    BEQ Relay_OctaveDown
    CMP #$A0
    BEQ Relay_RepeatStart
    CMP #$B0
    BEQ Relay_RepeatEnd
    CMP #$C0
    BEQ Relay_Call
    CMP #$D0
    BEQ Relay_Ret
    CMP #$F0
    BEQ Relay_SongEnded
    ; 未定義の場合 1バイト進める
    LDA g_Pointer
    CLC
    ADC #$02
    STA g_Pointer
    LDA g_Pointer+1
    ADC #$0
    STA g_Pointer+1
    JMP ProcEnd

;---- タミージャンプ
Relay_Note:
    JMP Note
Relay_Rest:
    JMP Rest
Relay_Volume:
    JMP Volume
Relay_Tone:
    JMP Tone
Relay_Pitch:
    JMP Pitch
Relay_Octave:
    JMP Octave
Relay_OctaveUp:
    JMP OctaveUp
Relay_OctaveDown:
    JMP OctaveDown
Relay_RepeatStart:
    JMP RepeatStart
Relay_RepeatEnd:
    JMP RepeatEnd
Relay_Call:
    JMP Call
Relay_Ret:
    JMP Ret
Relay_SongEnded:
    JMP SongEnded
;----

;---------------------------------
; Rest
;---------------------------------
Rest:
    ; レングス設定
    LDY #1
    LDA (g_Pointer), Y  ; 長さ取得
    LDY g_Channel
    STA PLAYCOUNT_REG_ZERO, Y   ; playCount=休符の長さ
    TYA ; Y(チャンネル)を退避
    TAX
    ;
    LDY #0
    LDA (g_Pointer), Y  ; モード取得
    AND #$0F
    BNE restNop         ; モードが０以外なら
    TXA ; Yに復帰
    TAY

    ; 各該当チャンネルを停止
    CPY #$00
    BNE restSQ2
    LDA #DEF_4000   ; 矩形波1消音
    STA $4000
    JMP restEnd
restSQ2:
    CPY #$01
    BNE restTRI
    LDA #DEF_4004
    STA $4004
    JMP restEnd
restTRI:
    CPY #$02
    BNE restNOZ
    LDA #DEF_4008_STOP
    STA $4008
    JMP restEnd
restNOZ:
    CPY #$03
    BNE restPCM
    LDA #DEF_400C
    STA $400C
    JMP restEnd
restPCM:
    JMP restEnd

restNop:
    TXA ; Yに復帰
    TAY

    ; 各該当チャンネルを停止
    CPY #$00
    BNE restNopSQ2
    LDA #DEF_4000   ; 矩形波1(トーンと音量を更新)
    ORA TONE_REG
    ORA VOLUME_REG
    STA $4000
    JMP restEnd
restNopSQ2:
    CPY #$01
    BNE restNopTRI
    LDA #DEF_4004
    ORA TONE_REG+1
    ORA VOLUME_REG+1
    STA $4004
    JMP restEnd
restNopTRI:
    CPY #$02
    BNE restNopNOZ
    JMP restEnd
restNopNOZ:
    CPY #$03
    BNE restNopPCM
    LDA #DEF_400C
    ORA VOLUME_REG+3
    STA $400C
    LDA PITCH_VALUE_REG+6
    AND #$0F
    ORA TONE_REG+3
    JMP restEnd

restNopPCM:
    JMP restEnd

restEnd:
    ; ポインタを進めて終了
    Macro_ForwardPointer 2

    JMP ProcEnd

;---------------------------------
; Volume
;---------------------------------
Volume:
    ; ボリューム設定
    LDY #0
    LDA (g_Pointer), Y
    AND #$0F    ; ボリューム部分だけを取得
    LDY g_Channel
    STA VOLUME_REG, Y
    ; ポインタを進めて終了
    Macro_ForwardPointer 1

    JMP next_command

;---------------------------------
; Tone
;---------------------------------
Tone:
    ; トーン番号
    LDY #0
    LDA (g_Pointer), Y
    ASL
    ASL
    ASL
    ASL     ; 下位ビットを上位ビットに
    LDY g_Channel
    STA TONE_REG, Y
    ; ポインタを進めて終了
    Macro_ForwardPointer 1

    JMP next_command

;---------------------------------
; Pitch
;---------------------------------
Pitch:
    ; ピッチ
    LDY #0
    LDA (g_Pointer), Y
    AND #$0F    ; モード部分を取得
    BNE Pitch_Change_Delta
    ;-----------------
    ; ピッチクリアモード
    ;-----------------
    ; ピッチデルタクリア
    LDY g_Channel
    LDA #0
    STA PITCH_DELTA_REG, Y
    ; ピッチシフト値クリア
    TYA     ; チャンネル数を２倍
    ASL
    TAY
    LDA #0
    STA PITCH_VALUE_REG, Y
    INY
    STA PITCH_VALUE_REG, Y

    ; ポインタを進めて次へ
    Macro_ForwardPointer 1

    JMP next_command

Pitch_Change_Delta:
    ;-----------------
    ; ピッチセットモード
    ;-----------------
    ; デルタ値取得
    LDY #1              ; ピッチ量取得
    LDA (g_Pointer), Y
    LDY g_Channel       ; チャンネル設定 
    STA PITCH_DELTA_REG, Y
    ; PITCH_VALUE_REG += PITCH_DELTA_REG
    Macro_AmountPitch   ; A,X,Yは保証しない

    ; ポインタを進めて次へ
    Macro_ForwardPointer 2
    
    JMP next_command

;---------------------------------
; Octave
;---------------------------------
Octave:
    ; オクターブ
    LDY #0
    LDA (g_Pointer), Y
    AND #$0F    ; オクターブ部分だけを取得
    LDY g_Channel
    STA OCTAVE_REG, Y
    ; ポインタを進めて終了
    Macro_ForwardPointer 1

    JMP next_command

OctaveUp:
    ; オクターブを加算
    LDY g_Channel
    LDA OCTAVE_REG, Y
    CLC
    ADC #$01
    STA OCTAVE_REG, Y
    ; ポインタを進めて終了
    Macro_ForwardPointer 1

    JMP next_command

OctaveDown:
    ; オクターブを減算
    LDY g_Channel
    LDA OCTAVE_REG, Y
    SEC
    SBC #$01
    STA OCTAVE_REG, Y
    ; ポインタを進めて終了
    Macro_ForwardPointer 1

    JMP next_command

;---------------------------------
; Repeat
;---------------------------------
RepeatStart:
    ; ポインタを進めて終了
    Macro_ForwardPointer 1
    ; ポインターをプッシュ
    JSR pushPointer

    JMP next_command

RepeatEnd:
    ;
    ; チャンネルをインデックスから、スタックのアドレス取得
    ; 
    LDY g_Channel
    LDA REPEAT_DEPTH_REG, Y         ; A = Index
    TAX                             ; X = REPEAT_DEPTH_REG[g_Channel]
    DEX                             ; X = REPEAT_DEPTH_REG[g_Channel]--
    TXA                             ; A = REPEAT_DEPTH_REG[g_Channel]--
    ASL                             ; A = ( REPEAT_DEPTH_REG[g_Channel]-- ) * 2
    ASL                             ; A = ( REPEAT_DEPTH_REG[g_Channel]-- ) * 4
    TAY                             ; Y = ( REPEAT_DEPTH_REG[g_Channel]-- ) * 4
    ; カウント取得
    LDA g_Channel
    BNE end_sq2
    ; 矩形波1
    LDA #<REPEAT_STACK_SQ1_REG
    STA g_SoundAddress
    LDA #>REPEAT_STACK_SQ1_REG
    STA g_SoundAddress+1            ; g_SoundAddress: UInt16 = REPEAT_STACK_SQ1_REG: UInt16
    JMP end_next
end_sq2:
    CMP #$01
    BNE end_tri
    ; 矩形波2
    LDA #<REPEAT_STACK_SQ2_REG
    STA g_SoundAddress
    LDA #>REPEAT_STACK_SQ2_REG
    STA g_SoundAddress+1
    JMP end_next
end_tri:
    CMP #$02
    BNE end_noz
    ; 三角波
    LDA #<REPEAT_STACK_TRI_REG
    STA g_SoundAddress
    LDA #>REPEAT_STACK_TRI_REG
    STA g_SoundAddress+1
    JMP end_next
end_noz:
    CMP #$03
    BNE end_pcm
    ; ノイズ波
    LDA #<REPEAT_STACK_NOZ_REG
    STA g_SoundAddress
    LDA #>REPEAT_STACK_NOZ_REG
    STA g_SoundAddress+1
    JMP end_next
end_pcm:
    ; ここまででの結果
    ; Y = Index * 4, g_SoundAddress = STACKのベースアドレス

    ;
    ; 
    ;
end_next:
    LDA (g_SoundAddress), Y    ; A = count = REPEAT_STACK_xxx_REG[Y]
    CMP #$FF
    BNE countDown   ; カウンタがFF以外ならカウントダウンへ
    ; カウントが初期値なので 繰り返し回数をセット
    ; Y 退避
    STY g_SoundVar
    ; カウンタ回数入れる
    LDY #0
    LDA (g_Pointer), Y  ; 繰り返し回数取得
    AND #$0F            ; カウントを取得


    LDY g_SoundVar
    STA (g_SoundAddress), Y ; STACK[index*4] = 繰り返し回数 
    ; カウントダウン
countDown:
    LDA (g_SoundAddress), Y    ; A=STACK[index*4] 省略可？
    SEC ; set carry
    SBC #$01
    STA (g_SoundAddress), Y     ; STACK[index*4] -= 1
    BNE loopBack
    ; ゼロなら ポインタを進めて
    Macro_ForwardPointer 1
    ; バッファを減らす
    LDY g_Channel
    LDA REPEAT_DEPTH_REG, Y         ; A = Index
    SEC
    SBC #$01
    STA REPEAT_DEPTH_REG, Y
    JMP next_command
    ; ループバック
loopBack:
    JSR popPointer
    JMP next_command

;---------------------------------
; Call
;---------------------------------
Call:
    ; ジャンプアドレス保存
    LDY #1
    LDA (g_Pointer), Y  ; ジャンプ先アドレス(下位)取得
    STA g_SoundVar
    INY
    LDA (g_Pointer), Y  ; ジャンプ先アドレス(上位)取得
    STA g_SoundVar+1

    ; 戻りアドレスをpush
    ; ポインタを進め
    Macro_ForwardPointer 3
    ; ポインターをプッシュ
    JSR pushPointer

    ; ジャンプパート
    LDA g_SoundVar      ; ジャンプ先アドレス(下位)取得
    STA g_Pointer
    LDA g_SoundVar+1    ; ジャンプ先アドレス(上位)取得
    STA g_Pointer+1

    ; ポインタを進めて終了
    ;Macro_ForwardPointer 1

    JMP next_command

;---------------------------------
; Ret
;---------------------------------
Ret:
    ; g_Pointerをスタックのトップにあるアドレスに
    JSR popPointer

    ; スタックの深さをデクリメントする
    LDY g_Channel
    LDA REPEAT_DEPTH_REG, Y
    SEC
    SBC #$01
    STA REPEAT_DEPTH_REG, Y
    ; ポインタを進めて終了
    ;Macro_ForwardPointer 1

    JMP next_command

;---------------------------------
; SongEnded
;---------------------------------
SongEnded:
    LDA g_Channel
    BNE so_sq2
    LDA #DEF_4000
    STA $4000
    JMP SongEnded_end
so_sq2:
    CMP #$01
    BNE so_tri
    LDA #DEF_4004
    STA $4004
    JMP SongEnded_end
so_tri:
    CMP #$02
    BNE so_noz
    LDA #$00
    STA $400A
    STA $400B
    JMP SongEnded_end
so_noz:
    LDA #DEF_400C
    STA $400C
SongEnded_end:
    ; 一つのチャンネルが終わっても全体が終了するのでコメント
    ; 要らなければ削除
    ;LDA #SOUND_PLAYER_STOP
    ;STA SoundPlayerStatus
    JMP ProcEnd

;---------------------------------
; Note
;---------------------------------
Note:
    ; レングス設定
    LDY #2
    LDA (g_Pointer), Y  ; レングス(フレーム数)取得?
    LDY g_Channel
    STA PLAYCOUNT_REG_ZERO, Y
    ; ノート設定
    LDY #1
    LDA (g_Pointer), Y    ; X=note
    TAX
    LDY g_Channel
    LDA OCTAVE_REG, Y
    TAY                   ; Y=octave
    JSR GetFreqTimer ; A, X, Y 壊れます 戻り値=(uint16_t)g_SoundVar
    ; 音量を設定
    LDY g_Channel
    BNE note_sq2
note_sq1:
    LDA TONE_REG, Y     ; toneにはduty比が(DD00 0000)bで入ってる
    ORA #DEF_4000        ; レングスインデックス無視 & 無限再生 を設定
    ORA VOLUME_REG, Y   ; 音量設定
    STA $4000
    ; ピッチシフトを加算して レジスタ設定
    ;CLC                確認後削除
    LDA PITCH_VALUE_REG
    ;ADC g_SoundVar     確認後削除
    STA $4002
    LDA PITCH_VALUE_REG+1
    ;ADC g_SoundVar+1   確認後削除
    AND #$07
    STA $4003
    ; ポインタを進めて終了
    Macro_ForwardPointer 3
    JMP ProcEnd
note_sq2:
    CPY #$01
    BNE note_tri
    LDA TONE_REG, Y     ; toneにはduty比が(DD00 0000)bで入ってる
    ORA #DEF_4004       ; レングスインデックス無視 & 無限再生 を設定
    ORA VOLUME_REG, Y   ; 音量設定
    STA $4004
    ; ピッチシフトを加算して レジスタに設定
    CLC
    LDA PITCH_VALUE_REG+2
    ;ADC g_SoundVar     確認後削除
    STA $4006
    LDA PITCH_VALUE_REG+3
    ;ADC g_SoundVar+1           確認後削除
    AND #$07
    STA $4007
    ; ポインタを進めて終了
    Macro_ForwardPointer 3
    JMP ProcEnd
note_tri:
    CPY #$02
    BNE note_noz
    ; 鳴らす
    LDA #DEF_4008        ; 鳴らす(DEF_4008では無音になる)
    STA $4008
    ; 音階を２倍しながらレジスタ設定
    ; ピッチも追加
    CLC
    LDA PITCH_VALUE_REG+4
    ;ADC g_SoundVar         確認後削除
    STA $400A
    LDA PITCH_VALUE_REG+5
    ;    ADC g_SoundVar+1   確認後削除
    AND #$07
    STA $400B
    ; ポインタを進めて終了
    Macro_ForwardPointer 3
    JMP ProcEnd
note_noz:
    CPY #$03
    BNE note_pcm
    ; 鳴らす
    LDA VOLUME_REG, Y     ; ボリューム取得
    ORA #DEF_400C
    STA $400C
    ; ピッチを加算して ノートを設定
    CLC
    LDA PITCH_VALUE_REG+6
    ;ADC g_SoundVar         確認後削除
    AND #$0F
    ORA TONE_REG, Y        ; トーンを合成
    STA $400E
    LDA #$08        ; 発音のため必要。なんでもいい？
    STA $400F
    ; ポインタを進めて終了
    Macro_ForwardPointer 3
    JMP ProcEnd
note_pcm:
    JMP ProcEnd

;---------------------------------
; 演奏終了
;---------------------------------
ProcEnd:
    LDA g_Channel
    BNE store_sq2   ; A != 0 でジャンプ
    ; SQ1 ポインタ更新
    LDA g_Pointer
    STA SQ1_pointer
    LDA g_Pointer+1
    STA SQ1_pointer+1
    JMP done
store_sq2:
    CMP #$01
    BNE store_tri
    ; ポインタ更新
    LDA g_Pointer
    STA SQ2_pointer
    LDA g_Pointer+1
    STA SQ2_pointer+1
    JMP done
store_tri:
    CMP #$02
    BNE store_noz
    ; ポインタ更新
    LDA g_Pointer
    STA TRI_pointer
    LDA g_Pointer+1
    STA TRI_pointer+1
    JMP done
store_noz:
    CMP #$03
    BNE store_pcm
    ; ポインタ更新
    LDA g_Pointer
    STA NOZ_pointer
    LDA g_Pointer+1
    STA NOZ_pointer+1
    JMP done
store_pcm:
done:
    RTS
.endproc 