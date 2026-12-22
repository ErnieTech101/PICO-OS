         TITLE 'MILESTONE 2 - LOAD A NUCLEUS AND GREET THE OPERATOR'
* ---------------------------------------------------------------------
*  Original work. ESA/390, 31-bit. Runs on the bare machine.
*
*  How it starts
*     Card 1       24 IPL bytes, read into address 0
*     Cards 2-3    the loader, read into 200 by the IPL channel program
*     Cards 4-n    the nucleus, read into 1000 by the loader
*
*  Halt codes (the last word of the wait PSW)
*     600D  success
*     0BAD  a program check: our code had a bug
*     10AD  the loader could not read the deck
*     C0E1  no console found at device 0009
*     C0E2  the console reported an error
*
*  Registers with a fixed job
*     R1   subchannel being used (the I/O instructions require this)
*     R12  nucleus base address
*     R14  return address
* ---------------------------------------------------------------------
IMG      START 0
         USING IMG,0               Low memory needs no base register
*
*  Card 1: the first 24 bytes
*
IPLPSW   DC    X'00080000',X'80000200'   Start at 200, 31-bit mode
IPLCCW1  DC    X'02000200',X'60000050'   Read card 2 into 200, go on
IPLCCW2  DC    X'02000250',X'20000050'   Read card 3 into 250, stop
*
*  Places in low memory that the hardware defines
*
         ORG   IMG+X'68'
PGMNEW   DS    XL8                 Program-check new PSW
         ORG   IMG+X'B8'
IPLSID   DS    F                   Identity of the device we IPLed from
*
* ---------------------------------------------------------------------
*  Cards 2 and 3: the loader
* ---------------------------------------------------------------------
         ORG   IMG+X'200'
LOADER   DS    0H
         MVC   PGMNEW(8),BADPSW    From now on, a bug halts with 0BAD
         L     1,IPLSID            Read from the device we IPLed from
         LA    4,NCARDS            R4 = nucleus cards still to read
         LA    2,CARDCCW           R2 = channel program for DOIO
NEXTCARD BAL   14,DOIO             Read one card
         BNZ   LOADFAIL
         L     5,CARDCCW           Move the read address up 80 bytes
         LA    0,80                (the command code is in the top
         AR    5,0                  byte, which this leaves alone)
         ST    5,CARDCCW
         BCT   4,NEXTCARD
         L     12,NUCADDR          Enter the nucleus
         BR    12
LOADFAIL LPSW  LDPSW
*
*  DOIO: run a channel program and wait for it to finish
*     In:   R1 = subchannel, R2 = address of the first CCW
*     Out:  condition code zero if it worked, not zero if it failed
*     Uses: R14 to return. No other register changes.
*
DOIO     ST    2,ORBCCW
         SSCH  ORB                 Start the device
         BNZR  14                  It would not start
WAITIO   TSCH  IRB                 Has it anything to report?
         BC    4,WAITIO            Not yet: ask again
         BNZR  14                  The device is not there
         TM    IRB+8,X'F3'         Any unusual unit status?
         BNZR  14
         CLI   IRB+9,0             Any channel error?
         BNZR  14
         TM    IRB+8,X'04'         Is the device itself finished?
         BZ    WAITIO              No: wait for that too
         CLI   IRB+9,0             Yes: set condition code zero
         BR    14
*
         DS    0F
NUCADDR  DC    A(NUC)
ORB      DC    F'0'                Operation request block
         DC    X'0000FF00'         Any path, format-0 CCWs
ORBCCW   DC    F'0'                Address of the channel program
         DS    0D
CARDCCW  DC    X'02001000',X'20000050'   Read a card, first into 1000
LDPSW    DC    X'000A0000',X'000010AD'
BADPSW   DC    X'000A0000',X'00000BAD'
LOADEND  DS    0X                  Must not pass 2A0
*
*  Work areas. These are not on any card.
*
         ORG   IMG+X'300'
IRB      DS    XL64                Interruption response block
SCHIB    DS    XL52                Subchannel information block
         DS    0D
WORK     DS    XL8
HEXWORK  DS    XL8
*
* ---------------------------------------------------------------------
*  Cards 4 onward: the nucleus
* ---------------------------------------------------------------------
         ORG   IMG+X'1000'
NUC      DS    0H
         USING NUC,12
*
*  Find the console: look at each subchannel in turn for device 0009
*
         L     1,FIRSTSID
FINDCON  STSCH SCHIB
         BC    1,NOCON             CC 3: there are no more subchannels
         TM    SCHIB+5,X'01'       Is a device attached here?
         BZ    TRYNEXT
         CLC   SCHIB+6(2),CONDEV   Is it device 0009?
         BE    GOTCON
TRYNEXT  LA    1,1(,1)             (stays in 31-bit range)
         B     FINDCON
GOTCON   ST    1,CONSID
         OI    SCHIB+5,X'80'       Switch the subchannel on
         MSCH  SCHIB
         BNZ   CONFAIL
*
*  Greet the operator
*
         LA    2,HELLO
         LA    3,L'HELLO
         BAL   10,PRINT
*
*  Say which device we were loaded from
*
         L     1,IPLSID
         STSCH SCHIB
         BNZ   CONFAIL
         UNPK  HEXWORK(5),SCHIB+6(3)     2 bytes become 4 hex digits
         TR    HEXWORK(4),HEXTAB-240
         MVC   LOADDEV,HEXWORK
         LA    2,LOADMSG
         LA    3,LOADLEN
         BAL   10,PRINT
*
         LPSW  GOODPSW             Milestone 2 is done
NOCON    LPSW  NOCONPSW
CONFAIL  LPSW  CONPSW
*
*  PRINT: write one line on the console
*     In:   R2 = address of the text, R3 = its length
*     Uses: R1, R2, R14. Returns through R10.
*
PRINT    ST    2,CONCCW            Text address goes in the CCW
         MVI   CONCCW,X'09'        Command: write, then new line
         STH   3,CONCCW+6          Length
         L     1,CONSID
         LA    2,CONCCW
         BAL   14,DOIO
         BNZ   CONFAIL
         BR    10
*
         DS    0D
CONCCW   DC    X'09000000',X'20000000'
GOODPSW  DC    X'000A0000',X'0000600D'
NOCONPSW DC    X'000A0000',X'0000C0E1'
CONPSW   DC    X'000A0000',X'0000C0E2'
FIRSTSID DC    X'00010000'         The first subchannel is number zero
CONSID   DC    F'0'
CONDEV   DC    X'0009'
HELLO    DC    C'Hello. A new system is awake.'
LOADMSG  DC    C'Loaded from device '
LOADDEV  DC    CL4' '
LOADLEN  EQU   *-LOADMSG
HEXTAB   DC    C'0123456789ABCDEF'
NUCEND   DS    0X
NCARDS   EQU   (NUCEND-NUC+79)/80
         END   IMG
