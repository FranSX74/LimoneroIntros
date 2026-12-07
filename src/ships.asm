; ---------------------------------------------------------------------------
;  MSX screen 3 - "naves": cuatro naves limon entran por las esquinas, giran
;  alrededor del logo y lo construyen a rafagas (efecto orbittingvolley de ttfx).
;  Luego se van por las esquinas mientras aparece la linea 2, destello,
;  disolucion y vuelta a empezar. Cualquier tecla sale a BASIC.
;  Tablas en ships.inc (gen_ships.py). Ensamblar: N80 src/ships.asm build/ships.rom
; ---------------------------------------------------------------------------

CHGMOD  equ 005Fh
WRTVDP  equ 0047h
SETWRT  equ 0053h
CHSNS   equ 009Ch
KILBUF  equ 0156h
JIFFY   equ 0FC9Eh
HLPTO   equ 0FFB6h          ; gancho H.LPTO: marca de "ya se salio" en sus bytes 1-3

FB      equ 0C000h          ; framebuffer 1536 bytes, en orden de VRAM (2 px por byte)
FBH     equ 0C0h
V_TICK  equ 0CA01h
V_RLEN  equ 0CA02h
V_RFN   equ 0CA03h          ; word
V_LASTJ equ 0CA05h
V_SPS   equ 0CA06h          ; word
V_KEEP  equ 0CA0Ah          ; 1 = no limpiar el framebuffer
V_MASK  equ 0CA0Bh          ; franjas de 8 lineas que toca este efecto
V_PREVM equ 0CA0Ch          ; franjas del fotograma anterior
V_T0    equ 0CA14h          ; word: JIFFY al empezar la fase
V_LASTF equ 0CA0Eh
V_Q     equ 0CA10h          ; paso del disparo (1..8)
V_SX    equ 0CA11h
V_SC    equ 0CA12h          ; color del punto del disparo
V_SD    equ 0CA13h          ; orientacion de la nave

FL      equ 8               ; ticks de vuelo de un disparo
SHIPC   equ 11              ; color de las naves (limones)
HEADC   equ 15              ; cabeza del disparo
TRAILC  equ 11              ; estela del disparo

        org 4000h
        db "AB"
        dw INIT,0,0,0
        ds 6

INIT:
        ld hl,HLPTO+1           ; si la ROM aparece en espejo en 8000h, la BIOS la vuelve a
        ld a,(hl)               ; arrancar justo despues de salir: la marca lo evita
        cp 'L'
        jr nz,init1
        inc hl
        ld a,(hl)
        cp 'M'
        jr nz,init1
        inc hl
        ld a,(hl)
        cp 'N'
        jr nz,init1
        ld a,0C9h               ; borrar la marca y seguir con el arranque normal
        ld (hl),a
        dec hl
        ld (hl),a
        dec hl
        ld (hl),a
        ret
init1:  ld a,3
        call CHGMOD             ; screen 3
        ld b,1
        ld c,7
        call WRTVDP             ; borde/fondo negro
        ld a,(JIFFY)
        ld (V_LASTJ),a
        ld a,3Fh
        ld (V_PREVM),a
        xor a
        ld (V_KEEP),a

MAIN:
        ld a,3Fh
        ld (V_MASK),a
        ld hl,R_SHIPS
        ld a,BLEN
        call RUN                ; naves girando y disparando
        ld hl,R_LEAVE
        ld a,LLEN
        call RUN                ; las naves se van y aparece la linea 2

        ld a,1
        ld (V_KEEP),a           ; el logo ya esta completo en el framebuffer
        ld a,0Ch
        ld (V_MASK),a
        ld hl,R_HOLD
        ld a,70
        call RUN                ; destello
        xor a
        ld (V_KEEP),a
        ld a,3Fh
        ld (V_PREVM),a

        ld a,0Ch
        ld (V_MASK),a
        ld hl,R_DISSOLVE
        ld a,54
        call RUN                ; disolucion en el orden de los disparos

        xor a
        ld (V_MASK),a
        ld hl,R_NONE
        ld a,10
        call RUN                ; pausa en negro
        jp MAIN

; ---------------------------------------------------------------------------
;  RUN: HL = rutina de render, A = numero de fotogramas (<= 254)
; ---------------------------------------------------------------------------
RUN:
        ld (V_RFN),hl
        ld (V_RLEN),a
        ld hl,(JIFFY)
        ld (V_T0),hl
        xor a
        ld (V_LASTF),a
run1:   ld hl,(JIFFY)           ; tick = 1 cada 2 interrupciones (16 bits: fases largas)
        ld de,(V_T0)
        or a
        sbc hl,de
        srl h
        rr l
        ld a,h
        or a
        jr nz,run3
        ld a,l
        ld hl,V_RLEN
        cp (hl)
        jr c,run2
run3:   ld a,(V_RLEN)
        ld hl,V_LASTF
        ld (hl),1
run2:   ld (V_TICK),a
        ld a,(V_KEEP)
        or a
        call z,CLEAR
        ld hl,(V_RFN)
        call callhl
        call BLIT
        call CHSNS
        jp nz,EXIT
        ld a,(V_LASTF)
        or a
        ret nz
        call PACE
        jr run1

callhl: jp (hl)

EXIT:
        call KILBUF
        ld a,(0F3AEh)           ; LINL40: si el BIOS aun no lo ha fijado, 39 columnas
        or a
        jr nz,exit1
        ld a,39
        ld (0F3AEh),a
exit1:
        ld hl,HLPTO
        ld a,(hl)
        cp 0C9h                 ; solo si el gancho esta libre (RET)
        jr nz,exit2
        inc hl
        ld (hl),'L'
        inc hl
        ld (hl),'M'
        inc hl
        ld (hl),'N'
exit2:  xor a
        call CHGMOD
        pop hl                  ; descarta el retorno de RUN
        ret

; limpia solo las franjas que estaban sucias en el fotograma anterior (V_PREVM)
CLEAR:  di
        ld (V_SPS),sp
        ld a,(V_PREVM)
        ld e,a
        ld bc,0
        ld hl,FB+256
        ld d,6
cl1:    srl e
        jr nc,cl3
        ld sp,hl
        ld a,32
cl2:    push bc
        push bc
        push bc
        push bc
        dec a
        jr nz,cl2
cl3:    inc h
        dec d
        jr nz,cl1
        ld sp,(V_SPS)
        ei
        ret

; vuelca a la VRAM las franjas (V_MASK | V_PREVM); despues V_PREVM = V_MASK
BLIT:   di
        ld a,(V_MASK)
        ld hl,V_PREVM
        or (hl)
        ld e,a
        ld a,(V_MASK)
        ld (hl),a
        ld d,0
bl_g:   srl e
        jr nc,bl_n
        ld h,d
        ld l,0
        call SETWRT
        ld a,d
        add a,FBH
        ld h,a
        ld l,0
        ld c,98h
        ld b,0
bl_1:   outi
        nop                     ; TMS9918: >= 29 ciclos entre escrituras
        jp nz,bl_1
bl_n:   inc d
        ld a,d
        cp 6
        jr nz,bl_g
        ei
        ret

PACE:   ld a,(V_LASTJ)
        ld c,a
pc1:    ld a,(JIFFY)
        cp c
        jr nz,pc2
        halt
        jr pc1
pc2:    ld (V_LASTJ),a
        ret

; B = x, C = y, E = color. Fuera de pantalla: no hace nada. Conserva B, C, E.
PLOT:   ld a,b
        cp 64
        ret nc
        ld a,c
        cp 48
        ret nc
PLOTF:  ld a,c
        rrca
        rrca
        rrca
        and 1Fh
        add a,FBH
        ld h,a
        ld a,b
        and 0FEh
        add a,a
        add a,a
        ld l,a
        ld a,c
        and 7
        or l
        ld l,a
        bit 0,b
        jr nz,plot_odd
        ld a,(hl)
        and 0Fh
        ld d,a
        ld a,e
        add a,a
        add a,a
        add a,a
        add a,a
        or d
        ld (hl),a
        ret
plot_odd:
        ld a,(hl)
        and 0F0h
        or e
        ld (hl),a
        ret

R_NONE: ret

; ---------------------------------------------------------------------------
;  Construccion: disparos ordenados por tick (ix+5). p = tick - disparo:
;  p < 0 aun no ha salido (y ninguno de los siguientes), p < FL en vuelo, resto aterrizado
; ---------------------------------------------------------------------------
R_SHIPS:
        ld ix,PARTS
rs1:    ld a,(ix+0)
        inc a
        jr z,rs_ships
        ld a,(V_TICK)
        sub (ix+5)
        jr c,rs_ships           ; este y los siguientes aun no se han disparado
        cp FL
        jr nc,rs_land
        call SHOT
        jr rs_next
rs_land:
        sub FL                  ; edad desde que aterrizo
        ld e,(ix+2)
        cp 4
        jr nc,rs_pl
        ld e,HEADC              ; destello al llegar
        cp 2
        jr c,rs_pl
        ld e,TRAILC
rs_pl:  ld b,(ix+0)
        ld c,(ix+1)
        call PLOTF
rs_next:
        ld de,8
        add ix,de
        jr rs1
rs_ships:
        ld de,SHIPT
        jp SHIPS

; A = p (0..FL-1): estela en el paso p y cabeza en p+1
SHOT:   inc a
        ld (V_Q),a
        dec a
        ld e,TRAILC
        call SHOTAT
        ld a,(V_Q)
        ld e,HEADC
SHOTAT: ld hl,V_SC
        ld (hl),e
        push af
        ld b,(ix+3)
        ld c,(ix+0)
        call INTERP
        ld (V_SX),a
        pop af
        ld b,(ix+4)
        ld c,(ix+1)
        call INTERP
        ld c,a
        ld a,(V_SX)
        ld b,a
        ld a,(V_SC)
        ld e,a
        jp PLOT

; B = origen, C = destino, A = q (0..8) -> A = (B*(8-q) + C*q + 4) / 8
INTERP: ld hl,4
        ld d,0
        ld e,c
        push af
        or a
        jr z,it2
it1:    add hl,de
        dec a
        jr nz,it1
it2:    pop af
        neg
        add a,8
        jr z,it4
        ld e,b
it3:    add hl,de
        dec a
        jr nz,it3
it4:    srl h
        rr l
        srl h
        rr l
        srl h
        rr l
        ld a,l
        ret

; DE = tabla de naves (12 bytes por tick: 4 x centro x, y, orientacion): dibuja los 4 limones
; del tick actual: cuerpo de 3x3 y un pixel delante y otro detras (0 = horizontal, 1 = vertical)
SHIPS:  ld a,(V_TICK)
        ld l,a
        ld h,0
        add hl,hl
        add hl,hl               ; 4*t
        ld b,h
        ld c,l
        add hl,hl
        add hl,bc               ; 12*t
        add hl,de
        ld a,4
sh1:    push af
        ld b,(hl)
        inc hl
        ld c,(hl)
        inc hl
        ld a,(hl)
        inc hl
        ld (V_SD),a
        push hl
        ld e,SHIPC
        dec b
        dec c
        call PLOT               ; fila de arriba, de izquierda a derecha
        inc b
        call PLOT
        inc b
        call PLOT
        inc c
        call PLOT               ; fila central, de derecha a izquierda
        dec b
        call PLOT
        dec b
        call PLOT
        inc c
        call PLOT               ; fila de abajo
        inc b
        call PLOT
        inc b
        call PLOT
        dec b
        dec c                   ; B, C = centro
        ld a,(V_SD)
        or a
        jr nz,sh_v
        dec b
        dec b
        call PLOT               ; puntas izquierda y derecha
        ld a,b
        add a,4
        ld b,a
        call PLOT
        jr sh_n
sh_v:   dec c
        dec c
        call PLOT               ; puntas arriba y abajo
        ld a,c
        add a,4
        ld c,a
        call PLOT
sh_n:   pop hl
        pop af
        dec a
        jr nz,sh1
        ret

; ---------------------------------------------------------------------------
;  Las naves se van por las esquinas; la linea 2 (disparo = 255) aparece de izquierda
;  a derecha: en blanco WHITET ticks y luego en su color (ix+3 = tick en que aparece)
; ---------------------------------------------------------------------------
R_LEAVE:
        ld ix,PARTS
lv1:    ld a,(ix+0)
        inc a
        jr z,lv2
        ld e,(ix+2)
        ld a,(ix+5)
        inc a
        jr nz,lv_pl             ; linea 1: completa
        ld a,(V_TICK)
        sub (ix+3)
        jr c,lv_next            ; aun no ha aparecido
        cp WHITET
        jr nc,lv_pl
        ld e,15
lv_pl:  ld b,(ix+0)
        ld c,(ix+1)
        call PLOTF
lv_next:
        ld de,8
        add ix,de
        jr lv1
lv2:    ld de,LEAVT
        jp SHIPS

; ---------------------------------------------------------------------------
;  Destello que recorre el logo (igual que en saver.asm)
; ---------------------------------------------------------------------------
R_HOLD:
        ld ix,PARTS
hd1:    ld a,(ix+0)
        inc a
        ret z
        ld a,(ix+1)
        srl a
        add a,(ix+0)            ; x + y/2
        ld hl,V_TICK
        sub (hl)
        sub (hl)
        add a,2
        and 31
        cp 5
        jr nc,hd_next
        ld e,15
        cp 2
        jr nc,hd2
        ld e,(ix+2)
hd2:    ld b,(ix+0)
        ld c,(ix+1)
        call PLOTF
hd_next:
        ld de,8
        add ix,de
        jr hd1

; ---------------------------------------------------------------------------
;  Disolucion: cada pixel se apaga con destello blanco tras su retardo (ix+6): la linea 1
;  en el orden en que se disparo, la linea 2 de izquierda a derecha
; ---------------------------------------------------------------------------
R_DISSOLVE:
        ld ix,PARTS
di1:    ld a,(ix+0)
        inc a
        ret z
        ld a,(ix+6)
        ld d,a
        add a,4
        ld hl,V_TICK
        cp (hl)
        jr c,di_next            ; ya se apago
        ld a,d
        cp (hl)
        ld e,(ix+2)
        jr nc,di2
        ld e,15
di2:    ld b,(ix+0)
        ld c,(ix+1)
        call PLOTF
di_next:
        ld de,8
        add ix,de
        jr di1

        include "ships.inc"

        ds 4000h+4000h-$        ; relleno hasta 16 KB
