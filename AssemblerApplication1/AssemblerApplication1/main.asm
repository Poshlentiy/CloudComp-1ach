;
; ==============================================
; ATmega168
; Dual timer USART message generator
;
; Timer0 -> "ping1\r\n"
; Timer2 -> "pong1\r\n"
;
; Tick:   ~16 ms
; Period: ~300 ms
;
; Author: p.gordienko
; ==============================================

.include "m168def.inc"

; ==============================================
; Register aliases
; ==============================================
.def t0_tick_cnt     = r16     ; Timer0 software counter
.def t2_tick_cnt     = r17     ; Timer2 software counter

.def work            = r18     ; general purpose
.def tx_char         = r19     ; USART transmit register

; ==============================================
; Constants
; ==============================================
.equ F_CPU       = 16000000
.equ BAUDRATE    = 9600
.equ UBRR_VAL    = F_CPU / 16 / BAUDRATE - 1

; --- timing ---
.equ TICK_MS     = 16
.equ PERIOD_MS  = 300
.equ TICKS_MAX  = PERIOD_MS / TICK_MS   ; ?18

; ==============================================
; Interrupt vector table
; ==============================================
.cseg
.org 0x0000
    rjmp RESET_HANDLER

.org OC0Aaddr
    rjmp TIMER0_COMPARE_ISR

.org OC2Aaddr
    rjmp TIMER2_COMPARE_ISR

.org INT_VECTORS_SIZE


; ==============================================
; Reset
; ==============================================
RESET_HANDLER:
    ; init stack
    ldi work, low(RAMEND)
    out SPL, work
    ldi work, high(RAMEND)
    out SPH, work

    clr t0_tick_cnt
    clr t2_tick_cnt

    rcall USART_Init
    rcall TIMER0_Init
    rcall TIMER2_Init

    sei

MAIN_LOOP:
    rjmp MAIN_LOOP


; ==============================================
; Timer0 Compare A ISR
; ==============================================
TIMER0_COMPARE_ISR:
    inc t0_tick_cnt
    cpi t0_tick_cnt, TICKS_MAX
    brne T0_EXIT

    clr t0_tick_cnt
    rcall SEND_PING

T0_EXIT:
    reti


; ==============================================
; Timer2 Compare A ISR
; ==============================================
TIMER2_COMPARE_ISR:
    inc t2_tick_cnt
    cpi t2_tick_cnt, TICKS_MAX
    brne T2_EXIT

    clr t2_tick_cnt
    rcall SEND_PONG

T2_EXIT:
    reti


; ==============================================
; USART initialization
; 9600 baud, 8N1, TX only
; ==============================================
USART_Init:
    ldi work, low(UBRR_VAL)
    sts UBRR0L, work
    ldi work, high(UBRR_VAL)
    sts UBRR0H, work

    ldi work, (1<<TXEN0)
    sts UCSR0B, work

    ldi work, (1<<UCSZ01)|(1<<UCSZ00)
    sts UCSR0C, work
    ret


; ==============================================
; Timer0 init (CTC, OCR0A)
; ~16 ms tick
; ==============================================
TIMER0_Init:
    ldi work, 249
    out OCR0A, work

    ldi work, (1<<WGM01)
    out TCCR0A, work

    ldi work, (1<<CS02)|(1<<CS00)
    out TCCR0B, work

    ldi work, (1<<OCIE0A)
    sts TIMSK0, work
    ret


; ==============================================
; Timer2 init (CTC, OCR2A)
; ~16 ms tick
; ==============================================
TIMER2_Init:
    ldi work, 249
    sts OCR2A, work

    ldi work, (1<<WGM21)
    sts TCCR2A, work

    ldi work, (1<<CS22)|(1<<CS21)|(1<<CS20)
    sts TCCR2B, work

    ldi work, (1<<OCIE2A)
    sts TIMSK2, work
    ret


; ==============================================
; USART transmit one byte (tx_char)
; ==============================================
USART_SendChar:
WAIT_UDRE:
    lds work, UCSR0A
    sbrs work, UDRE0
    rjmp WAIT_UDRE
    sts UDR0, tx_char
    ret


; ==============================================
; Send "ping1\r\n"
; ==============================================
SEND_PING:
    ldi tx_char, 'p'
    rcall USART_SendChar
    ldi tx_char, 'i'
    rcall USART_SendChar
    ldi tx_char, 'n'
    rcall USART_SendChar
    ldi tx_char, 'g'
    rcall USART_SendChar
    ldi tx_char, '1'
    rcall USART_SendChar
    ldi tx_char, 13
    rcall USART_SendChar
    ldi tx_char, 10
    rcall USART_SendChar
    ret


; ==============================================
; Send "pong1\r\n"
; ==============================================
SEND_PONG:
    ldi tx_char, 'p'
    rcall USART_SendChar
    ldi tx_char, 'o'
    rcall USART_SendChar
    ldi tx_char, 'n'
    rcall USART_SendChar
    ldi tx_char, 'g'
    rcall USART_SendChar
    ldi tx_char, '1'
    rcall USART_SendChar
    ldi tx_char, 13
    rcall USART_SendChar
    ldi tx_char, 10
    rcall USART_SendChar
    ret
