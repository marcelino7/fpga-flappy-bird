; ============================================================
; Flappy Bird - BREZ ukaza jcs (na tej strojni opremi se je
; izkazal nezanesljiv). Vse "manjse/vecje kot" primerjave so
; nadomescene z varno zanko: premik po 1 piksel + jze (samo
; primerjava na TOCNO 0), enako kot v dokazano delujoci
; referencni datoteki.
;
; OUTP 1=x1  OUTP 2=y1  OUTP 3=lives  OUTP 4=gameover
; INP  1=tipke(0)=skok (dokazano deluje)   INP 5=trk (cev)
; ============================================================

start:
    lda   #150
    sta   x1v
    outp  1

    lda   #250
    sta   y1v
    outp  2

    lda   #0
    sta   vy
    sta   dir
    sta   riseticks
    sta   prevjump

    lda   #3
    sta   livesv
    outp  3

    lda   #0
    sta   gameoverv
    outp  4

mainloop:
    inp   1
    sta   jumpnow

    lda   gameoverv
    jze   notover

    lda   jumpnow
    jze   tail
    lda   prevjump
    jze   dorestart
    jmp   tail
dorestart:
    jmp   start

notover:
    lda   jumpnow
    jze   noedge
    lda   prevjump
    jze   dojump
    jmp   noedge
dojump:
    lda   #1
    sta   dir
    lda   #6
    sta   riseticks
noedge:

    lda   dir
    jze   fall

; ---- vzpon: do 8 korakov po 1 px navzgor, varno ustavi na 0 ----
rise:
    lda   #8
    sta   steps
riseloop:
    lda   steps
    jze   afterrise
    lda   y1v
    jze   afterrise
    lda   y1v
    sbt   #1
    sta   y1v
    lda   steps
    sbt   #1
    sta   steps
    jmp   riseloop
afterrise:
    lda   riseticks
    jze   stoprise
    lda   riseticks
    sbt   #1
    sta   riseticks
    jze   stoprise
    jmp   applyy
stoprise:
    lda   #0
    sta   dir
    sta   vy
    jmp   applyy

; ---- padanje: vy (do 10) korakov po 1 px navzdol, varno ustavi na 560 ----
fall:
    lda   vy
    sbt   #10
    jze   skipinc
    lda   vy
    add   #1
    sta   vy
skipinc:
    lda   vy
    sta   steps
    lda   #0
    sta   hitgroundf
fallloop:
    lda   steps
    jze   afterfall
    lda   y1v
    sbt   #560
    jze   fallstop
    lda   y1v
    add   #1
    sta   y1v
    lda   steps
    sbt   #1
    sta   steps
    jmp   fallloop
fallstop:
    lda   #1
    sta   hitgroundf
afterfall:
    lda   hitgroundf
    jze   applyy
    lda   #0
    sta   vy
    jmp   losehit

applyy:
    lda   y1v
    outp  2

    inp   5
    jze   tail
    jmp   losehit

; ---------------- izguba zivljenja (cev ali tla) ----------------
losehit:
    lda   livesv
    sbt   #1
    sta   livesv
    outp  3

    lda   #250
    sta   y1v
    outp  2
    lda   #0
    sta   vy
    sta   dir
    sta   riseticks

    lda   livesv
    jze   setover
    jmp   tail
setover:
    lda   #1
    sta   gameoverv
    outp  4

tail:
    lda   jumpnow
    sta   prevjump
    jmp   mainloop

.data
x1v:        dw 0
y1v:        dw 0
vy:         dw 0
dir:        dw 0
riseticks:  dw 0
prevjump:   dw 0
jumpnow:    dw 0
steps:      dw 0
hitgroundf: dw 0
livesv:     dw 0
gameoverv:  dw 0
