         TITLE 'MILESTONE 5 - TIME, TIMER AND MEMORY COMMANDS'
* ---------------------------------------------------------------------
*  Original work. ESA/390, 31-bit. Runs on the bare machine.
*
*  How it starts
*     Card 1       24 IPL bytes, read into address 0
*     Cards 2-3    the loader, read into 200 by the IPL channel program
*     Cards 4-n    the nucleus, read into 1000 by the loader
*
*  Halt codes (the last word of the wait PSW)
*     600D  the operator typed HALT
*     0BAD  a bug: read the report on the console
*     DEAD  a machine check: the (virtual) hardware failed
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
         ORG   IMG+X'18'
EXTOLD   DS    XL8                 Old PSWs: where we were when it
SVCOLD   DS    XL8                 happened
PGMOLD   DS    XL8
MCKOLD   DS    XL8
IOOLD    DS    XL8
         ORG   IMG+X'58'
EXTNEW   DS    XL8                 New PSWs: where to go when it does
SVCNEW   DS    XL8
PGMNEW   DS    XL8
MCKNEW   DS    XL8
IONEW    DS    XL8
         ORG   IMG+X'86'
EXTCODE  DS    XL2                 What kind of external interrupt
         ORG   IMG+X'8A'
SVCCODE  DS    XL2                 The number in the SVC instruction
         ORG   IMG+X'8D'
PGMILC   DS    XL1                 Length of the failing instruction
PGMCODE  DS    XL2                 What kind of program check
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
HEXWORK  DS    XL9
         DS    0F
REGSAVE  DS    16F                 Registers when an error struck
IOSAVE   DS    16F                 Registers when I/O interrupted
FAILADDR DS    F                   Address of the failing instruction
INBUF    DS    CL80                What the operator typed
         DS    CL8                 Blanks, so that a scan always stops
VERB     DS    CL8                 The command, in capitals
MEMCOPY  DS    XL16                Memory being displayed
         DS    X                   Spare byte for UNPK
*
* ---------------------------------------------------------------------
*  Cards 4 onward: the nucleus
* ---------------------------------------------------------------------
         ORG   IMG+X'1000'
NUC      DS    0H
         USING NUC,12
*
*  Install the interrupt handlers
*
         MVC   EXTNEW(40),NEWPSWS  All five new PSWs in one move
         LCTL  6,6,CR6VAL          Accept I/O interrupts, all classes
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
TRYNEXT  LA    1,1(,1)
         B     FINDCON
GOTCON   ST    1,CONSID
         OI    SCHIB+5,X'80'       Switch the subchannel on
         MSCH  SCHIB
         BNZ   CONFAIL
*
         LA    2,HELLO
         LA    3,L'HELLO
         BAL   10,PRINT
         LA    2,HINT
         LA    3,L'HINT
         BAL   10,PRINT
*
* ---------------------------------------------------------------------
*  The command loop: prompt, read, look up, run, repeat
*
*  A command gets R4 = address of whatever follows its name, and
*  R5 = the length of that, which may be zero. It returns to PROMPT.
* ---------------------------------------------------------------------
PROMPT   LA    2,PROMPTCH
         LA    3,L'PROMPTCH
         BAL   10,PRINT
         BAL   10,READ             R3 = number of characters typed
         LA    4,INBUF             R4 moves along the line
         LA    5,INBUF(3)          R5 = just past the end of it
SKIP1    CR    4,5                 Step over any leading blanks
         BNL   PROMPT              Nothing there: just prompt again
         CLI   0(4),C' '
         BNE   GETVERB
         LA    4,1(,4)
         B     SKIP1
*
*  Copy the command name to VERB, in capitals
*
GETVERB  MVC   VERB,BLANKS
         LA    6,VERB
         LA    7,8                 Names have at most 8 letters
NEXTCHAR CR    4,5
         BNL   LOOKUP
         CLI   0(4),C' '
         BE    LOOKUP
         LTR   7,7
         BZ    UNKNOWN             The name is too long to be ours
         MVC   0(1,6),0(4)
         OI    0(6),X'40'          In EBCDIC, this makes a capital
         LA    4,1(,4)
         LA    6,1(,6)
         BCTR  7,0
         B     NEXTCHAR
*
*  Find it in the table
*
LOOKUP   LA    4,1(,4)             Step over the one blank after it
         SR    5,4                 R5 = length of the rest
         BNM   LOOKUP2
         SR    5,5                 There was nothing after it
LOOKUP2  LA    6,COMMANDS
         LA    7,NCOMMAND
TRYCMD   CLC   VERB,0(6)
         BE    RUNCMD
         LA    6,12(,6)
         BCT   7,TRYCMD
UNKNOWN  LA    2,NOTKNOWN
         LA    3,L'NOTKNOWN
         BAL   10,PRINT
         B     PROMPT
RUNCMD   L     6,8(,6)
         BR    6
*
* ---------------------------------------------------------------------
*  The commands
* ---------------------------------------------------------------------
*  HELP: list the commands
*
CMDHELP  LA    4,HELPTEXT
         LA    5,NHELP
HELPNEXT LR    2,4
         LA    3,L'HELPTEXT
         BAL   10,PRINT
         LA    4,L'HELPTEXT(,4)
         BCT   5,HELPNEXT
         B     PROMPT
*
*  ECHO: repeat what follows
*
CMDECHO  LTR   5,5
         BZ    PROMPT              Nothing to repeat
         LR    2,4
         LR    3,5
         BAL   10,PRINT
         B     PROMPT
*
*  CRASH: hit a bug on purpose, to show the error report
*
CMDCRASH DC    X'0000'             Not an instruction
*
*  TIME: show the day, date and time
*
*  The clock counts microseconds from the start of 1900, in its top
*  52 bits. We divide it into minutes, then days, then years.
*
CMDTIME  STCK  WORK
         LM    2,3,WORK
         SRDL  2,12                R2 and R3 = microseconds since 1900
         D     2,MINUTEUS          R3 = minutes, R2 = what is left over
         LR    7,3
         SR    3,3
         SRDL  2,32
         D     2,SECONDUS          R3 = seconds
         CVD   3,WORK
         UNPK  TSEC,WORK
         OI    TSEC+1,C'0'
         SR    6,6
         D     6,DAYMINS           R7 = days since 1900, R6 = minutes
         LR    9,7                                           into today
         LR    7,6
         SR    6,6
         D     6,HOURMINS          R7 = hour, R6 = minute
         CVD   7,WORK
         UNPK  THOUR,WORK
         OI    THOUR+1,C'0'
         CVD   6,WORK
         UNPK  TMIN,WORK
         OI    TMIN+1,C'0'
*
*  The first day of 1900 was a Monday
*
         LR    7,9
         SR    6,6
         D     6,WEEKDAYS          R6 = 0 for Monday to 6 for Sunday
         MH    6,DAYSIZE
         LA    6,DAYNAMES(6)
         MVC   TDAY,0(6)
*
*  Take off whole years until less than one is left
*
         LA    7,1900              R7 = year
YEARLOOP LA    8,365
         LA    6,3
         NR    6,7                 Does 4 divide the year?
         BNZ   NOTLEAP
         C     7,Y1900             1900 is the one exception we can meet
         BE    NOTLEAP
         LA    8,366
NOTLEAP  CR    9,8
         BL    GOTYEAR
         SR    9,8
         LA    7,1(,7)
         B     YEARLOOP
GOTYEAR  CVD   7,WORK
         UNPK  TYEAR,WORK
         OI    TYEAR+3,C'0'
*
*  Then whole months. R8 still holds the length of this year.
*
         MVC   MONTHS+2(2),FEB28
         C     8,LEAPDAYS
         BNE   NOTLEAP2
         MVC   MONTHS+2(2),FEB29
NOTLEAP2 LA    6,MONTHS
         LA    7,1                 R7 = month
MONLOOP  CH    9,0(,6)
         BL    GOTMONTH
         SH    9,0(,6)
         LA    6,2(,6)
         LA    7,1(,7)
         B     MONLOOP
GOTMONTH CVD   7,WORK
         UNPK  TMONTH,WORK
         OI    TMONTH+1,C'0'
         LA    9,1(,9)             Days are counted from 1
         CVD   9,WORK
         UNPK  TDATE,WORK
         OI    TDATE+1,C'0'
         LA    2,TIMELINE
         LA    3,TIMELEN
         BAL   10,PRINT
         B     PROMPT
*
*  WAIT n: sleep for n seconds, using the timer interrupt
*
CMDWAIT  MVC   RADIX,TEN
         BAL   11,GETNUM
         LTR   8,8
         BNP   WAITHELP            No number, or not a number
         LTR   7,7
         BNP   WAITHELP
         C     7,SIXTY
         BH    WAITHELP
*
*  Alarm time = now + n seconds, in the units of the clock
*
         M     6,SECONDUS
         SLDL  6,12
         STCK  WORK
         AL    7,WORK+4
         BC    12,NOCARRY          Did the lower half overflow?
         LA    6,1(,6)
NOCARRY  AL    6,WORK
         STM   6,7,WORK
         SCKC  WORK                Set the alarm
         MVI   ALARM,0
         LCTL  0,0,CR0TIMER        Let the alarm interrupt us
TSLEEP   CLI   ALARM,0
         BNE   TAWAKE
         LPSW  TIMERPSW            Sleep until it does
TWOKEN   B     TSLEEP              The handler left interrupts off
TAWAKE   LCTL  0,0,CR0NONE         Alarm off
         LA    2,TIMEUP
         LA    3,L'TIMEUP
         BAL   10,PRINT
         B     PROMPT
WAITHELP LA    2,WAITUSE
         LA    3,L'WAITUSE
         BAL   10,PRINT
         B     PROMPT
*
*  MEM address length: show memory, 16 bytes to a line
*
CMDMEM   MVC   RADIX,SIXTEEN
         BAL   11,GETNUM
         LTR   8,8
         BNP   MEMHELP
         LTR   9,7                 R9 = address
         BM    NOMEMORY            Addresses have only 31 bits
         BAL   11,GETNUM
         LTR   8,8
         BM    MEMHELP
         BNZ   MEMLEN
         LA    7,64                No length given, so use 64
MEMLEN   LTR   7,7
         BNP   MEMHELP
         C     7,MEMMAX            Show 256 bytes at the most
         BNH   MEMALIGN
         L     7,MEMMAX
MEMALIGN LA    7,15(7,9)           Round the end up and the start down
         SRL   9,4                   to a multiple of 16
         SLL   9,4
         SR    7,9
         SRL   7,4                 R7 = lines to show
*
*  If the address does not exist, the copy causes a program check.
*  RECOVER tells the handler to send us to NOMEMORY instead of halting.
*
MEMLINE  MVC   RECOVER,ANOMEM
         MVC   MEMCOPY,0(9)
         MVC   RECOVER,ZERO
         ST    9,WORK
         LA    2,WORK
         LA    3,MEMADDR
         BAL   10,HEX
         LA    5,MEMCOPY
         LA    4,MEMHEX
         LA    6,4
MEMWORD  LR    2,5
         LR    3,4
         BAL   10,HEX
         LA    5,4(,5)
         LA    4,9(,4)
         BCT   6,MEMWORD
         MVC   MEMTEXT,MEMCOPY
         TR    MEMTEXT,READABLE    Show a dot for what cannot be printed
         LA    2,MEMOUT
         LA    3,MEMOUTL
         BAL   10,PRINT
         LA    9,16(,9)
         BCT   7,MEMLINE
         B     PROMPT
NOMEMORY LA    2,NOMEMMSG
         LA    3,L'NOMEMMSG
         BAL   10,PRINT
         B     PROMPT
MEMHELP  LA    2,MEMUSE
         LA    3,L'MEMUSE
         BAL   10,PRINT
         B     PROMPT
*
*  GETNUM: read the next number on the command line
*     In:   R4 = where to look, R5 = characters left, RADIX = 10 or 16
*     Out:  R7 = the number; R8 = how many digits it had, zero if
*           there was no number, or -1 if it was not a valid one;
*           R4 and R5 have moved past it
*     Uses: R1, R6. Returns through R11.
*
GETNUM   SR    7,7
         SR    8,8
GNBLANK  LTR   5,5
         BNPR  11                  End of the line
         CLI   0(4),C' '
         BNE   GNDIGIT
         LA    4,1(,4)
         BCTR  5,0
         B     GNBLANK
GNDIGIT  SR    1,1
         IC    1,0(,4)
         O     1,CAPITAL
         C     1,CHARZERO          0 to 9 are F0 to F9
         BL    GNLETTER
         S     1,CHARZERO
         B     GNCHECK
GNLETTER S     1,CHARATEN          A to F are C1 to C6
         C     1,TEN
         BL    GNBAD
GNCHECK  C     1,RADIX
         BNL   GNBAD
         LA    8,1(,8)
         C     8,EIGHT
         BH    GNBAD               Too long
         M     6,RADIX
         ALR   7,1
         LA    4,1(,4)
         BCTR  5,0
         LTR   5,5
         BNPR  11
         CLI   0(4),C' '
         BER   11
         B     GNDIGIT
GNBAD    L     8,MINUSONE
         BR    11
*
*  HALT: say goodbye and stop
*
CMDHALT  LA    2,GOODBYE
         LA    3,L'GOODBYE
         BAL   10,PRINT
         LPSW  GOODPSW
*
NOCON    LPSW  NOCONPSW
CONFAIL  LPSW  CONPSW
*
* ---------------------------------------------------------------------
*  PRINT: write one line on the console
*     In:   R2 = address of the text, R3 = its length
*     Uses: R1, R2. Returns through R10.
* ---------------------------------------------------------------------
PRINT    ST    2,CONCCW            Text address goes in the CCW
         MVI   CONCCW,X'09'        Command: write, then new line
         STH   3,CONCCW+6          Length
         LA    2,CONCCW
         BAL   14,CONIO
         CLI   IODONE,1            1 means it worked
         BNE   CONFAIL
         BR    10
*
* ---------------------------------------------------------------------
*  READ: wait for the operator to type a line
*     Out:  INBUF = the line, padded with blanks; R3 = its length
*     Uses: R1, R2. Returns through R10.
* ---------------------------------------------------------------------
READ     MVI   INBUF,C' '
         MVC   INBUF+1(87),INBUF   Fill the buffer with blanks
         LA    2,READCCW
         BAL   14,CONIO
         SR    3,3                 Assume an empty line
         CLI   IODONE,1
         BE    READOK
         CLI   IOSTAT,X'0D'        Finished, but the line was cancelled?
         BNE   CONFAIL
         BR    10                  Then treat it as an empty one
READOK   LA    3,80
         SH    3,IORESID           Take away the space left unused
         BR    10
*
* ---------------------------------------------------------------------
*  CONIO: run a console channel program, sleeping until it is done
*     In:   R2 = address of the CCW
*     Out:  IODONE, IOSTAT and IORESID describe the result
*     Uses: R1. Returns through R14.
* ---------------------------------------------------------------------
CONIO    L     1,CONSID
         ST    2,ORBCCW
         MVI   IODONE,0            Nothing has finished yet
CONSTART SSCH  ORB                 Start the console
         BZ    CONWAIT
         BC    1,CONFAIL           CC 3: the console has gone
         TSCH  IRB                 It has something to tell us first,
         B     CONSTART              so collect that and try again
CONWAIT  CLI   IODONE,0            Has the I/O handler been called?
         BNER  14
         LPSW  WAITPSW             No: sleep until an I/O interrupt
AWAKE    SSM   DISABLED            Awake: shut interrupts off again
         B     CONWAIT
*
* ---------------------------------------------------------------------
*  The I/O interrupt handler: note the result and wake the sleeper
* ---------------------------------------------------------------------
IOINT    STM   0,15,IOSAVE
         L     12,NUCADDR
         L     1,IPLSID            The hardware names the device here
         TSCH  IRB                 Collect its status
         BNZ   IORET               Nothing to collect
         C     1,CONSID
         BNE   IORET               Not our console
         CLI   IRB+8,X'80'         Only "attention"? Someone typed
         BE    IORET                 something; READ will collect it
         MVC   IOSTAT,IRB+8        Keep the details for READ
         MVC   IORESID,IRB+10
         TM    IRB+8,X'F3'         Any unusual unit status?
         BNZ   IOBAD
         CLI   IRB+9,0             Any channel error?
         BNE   IOBAD
         TM    IRB+8,X'04'         Is the device finished?
         BZ    IORET               Not yet: another interrupt follows
         MVI   IODONE,1
         B     IORET
IOBAD    MVI   IODONE,2
IORET    NI    IOOLD+1,X'FD'       Turn off the wait bit in the old PSW
         LM    0,15,IOSAVE
         LPSW  IOOLD               Carry on from where we were
*
* ---------------------------------------------------------------------
*  The error handlers. Each one notes what happened, then all three
*  share one report. The report uses DOIO, which does not rely on
*  interrupts, since we cannot trust much after a failure.
* ---------------------------------------------------------------------
PGMINT   STM   0,15,REGSAVE
         L     12,NUCADDR
         CLC   RECOVER,ZERO        Was this one expected?
         BE    PGMBAD
         MVC   PGMOLD+4(4),RECOVER    Yes: carry on at the place given
         MVC   RECOVER,ZERO
         LM    0,15,REGSAVE
         LPSW  PGMOLD
PGMBAD   DS    0H
         MVC   PGMNEW(8),BADPSW    A bug in the report itself just halts
         LA    7,PGMCODE           R7 = the code to print
         LA    8,PGMOLD            R8 = the old PSW
         MVC   TITLE,TPGM
*
*  Work out which instruction failed. The old PSW points just past it.
*
         L     5,PGMOLD+4
         LA    5,0(,5)             Drop the 31-bit mode flag
         SR    6,6
         IC    6,PGMILC
         SR    5,6
         ST    5,FAILADDR
*
*  Give the common codes a name. Codes 1 to B are in the table.
*
         MVC   TNAME,NAMES         Start with the "other" entry
         CLI   PGMCODE,0
         BNE   REPORT
         SR    5,5
         IC    5,PGMCODE+1
         CLI   PGMCODE+1,X'0B'
         BH    REPORT
         MH    5,NAMESIZE
         LA    5,NAMES(5)
         MVC   TNAME,0(5)
         B     REPORT
*
SVCINT   STM   0,15,REGSAVE
         L     12,NUCADDR
         MVC   PGMNEW(8),BADPSW
         LA    7,SVCCODE
         LA    8,SVCOLD
         MVC   TITLE,TSVC
         B     REPORT
*
EXTINT   STM   0,15,REGSAVE
         L     12,NUCADDR
         CLC   EXTCODE,TIMERINT    Is it our alarm?
         BNE   EXTBAD
         MVI   ALARM,1
         NI    EXTOLD,X'FE'        Go back with external interrupts off
         NI    EXTOLD+1,X'FD'        and no longer waiting
         LM    0,15,REGSAVE
         LPSW  EXTOLD
EXTBAD   DS    0H
         MVC   PGMNEW(8),BADPSW
         LA    7,EXTCODE
         LA    8,EXTOLD
         MVC   TITLE,TEXT
*
*  The report
*
REPORT   UNPK  HEXWORK(5),0(3,7)
         TR    HEXWORK(4),HEXTAB-240
         MVC   TCODE,HEXWORK
         LA    2,HEADING
         LA    3,HEADLEN
         BAL   10,PANIC
*
         LA    2,FAILADDR          Only a program check has a failing
         LA    3,WHEREHEX            instruction to show
         BAL   10,HEX
         LA    5,PGMCODE
         CR    7,5
         BNE   SHOWPSW
         LA    2,WHERE
         LA    3,WHERELEN
         BAL   10,PANIC
*
SHOWPSW  LR    2,8
         LA    3,PSWHEX1
         BAL   10,HEX
         LA    2,4(,8)
         LA    3,PSWHEX2
         BAL   10,HEX
         LA    2,PSWLINE
         LA    3,PSWLEN
         BAL   10,PANIC
*
*  Sixteen registers, four to a line
*
         LA    5,REGSAVE           R5 = next register to show
         LA    6,4                 R6 = lines left
         SR    9,9                 R9 = number of the first in the line
REGLINE  LA    0,4                 R0 = registers left in this line
         LA    4,REGHEX            R4 = where the next one goes
         STC   9,WORK
         UNPK  HEXWORK(3),WORK(2)
         TR    HEXWORK(2),HEXTAB-240
         MVC   REGNUM,HEXWORK+1
REGNEXT  LR    2,5
         LR    3,4
         BAL   10,HEX
         LA    5,4(,5)
         LA    4,9(,4)
         BCT   0,REGNEXT
         LA    2,REGTEXT
         LA    3,REGLEN
         BAL   10,PANIC
         LA    9,4(,9)
         BCT   6,REGLINE
         LPSW  BADPSW              The report is done: halt with 0BAD
*
*  PANIC: like PRINT, but without interrupts
*
PANIC    ST    2,CONCCW
         MVI   CONCCW,X'09'
         STH   3,CONCCW+6
         L     1,CONSID
         LA    2,CONCCW
         BAL   14,DOIO
         BNZ   CONFAIL
         BR    10
*
*  HEX: turn the word at R2 into 8 readable hex digits at R3
*
HEX      UNPK  HEXWORK(9),0(5,2)
         TR    HEXWORK(8),HEXTAB-240
         MVC   0(8,3),HEXWORK
         BR    10
*
* ---------------------------------------------------------------------
*  Constants and messages
* ---------------------------------------------------------------------
         DS    0D
NEWPSWS  DC    X'00080000',A(EXTINT+X'80000000')   External
         DC    X'00080000',A(SVCINT+X'80000000')   Supervisor call
         DC    X'00080000',A(PGMINT+X'80000000')   Program check
         DC    X'000A0000',X'0000DEAD'             Machine check
         DC    X'00080000',A(IOINT+X'80000000')    Input/output
WAITPSW  DC    X'020A0000',A(AWAKE+X'80000000')  Sleep, I/O allowed
TIMERPSW DC    X'010A0000',A(TWOKEN+X'80000000')   Sleep, timer allowed
GOODPSW  DC    X'000A0000',X'0000600D'
NOCONPSW DC    X'000A0000',X'0000C0E1'
CONPSW   DC    X'000A0000',X'0000C0E2'
CONCCW   DC    X'09000000',X'20000000'
READCCW  DC    X'0A',AL3(INBUF),X'20000050'   Read up to 80 characters
CR0TIMER DC    X'00000800'         Only the alarm may interrupt
CR0NONE  DC    F'0'
RECOVER  DC    F'0'                Where to go after a program check
ANOMEM   DC    A(NOMEMORY+X'80000000')
ZERO     DC    F'0'
MINUSONE DC    F'-1'
RADIX    DC    F'0'
EIGHT    DC    F'8'
TEN      DC    F'10'
SIXTEEN  DC    F'16'
SIXTY    DC    F'60'
MEMMAX   DC    F'256'
CAPITAL  DC    X'00000040'
CHARZERO DC    X'000000F0'         The character 0
CHARATEN DC    X'000000B7'         The character A, less ten
MINUTEUS DC    F'60000000'         Microseconds in a minute
SECONDUS DC    F'1000000'          Microseconds in a second
DAYMINS  DC    F'1440'
HOURMINS DC    F'60'
WEEKDAYS DC    F'7'
Y1900    DC    F'1900'
LEAPDAYS DC    F'366'
CR6VAL   DC    X'FF000000'
FIRSTSID DC    X'00010000'         The first subchannel is number zero
CONSID   DC    F'0'
CONDEV   DC    X'0009'
NAMESIZE DC    H'22'
IORESID  DC    H'0'                Bytes of the buffer left unused
IOSTAT   DC    X'00'               The device's final status
MONTHS   DC    H'31,28,31,30,31,30,31,31,30,31,30,31'
FEB28    DC    H'28'
FEB29    DC    H'29'
DAYSIZE  DC    H'10'
TIMERINT DC    X'1004'             External interrupt code of the alarm
ALARM    DC    X'00'               1 once the alarm has gone off
IODONE   DC    X'00'               0 waiting, 1 worked, 2 failed
DISABLED DC    X'00'
HEXTAB   DC    C'0123456789ABCDEF'
HELLO    DC    C'Hello. A new system is awake.'
HINT     DC    C'Type HELP for a list of commands.'
PROMPTCH DC    C'>'
NOTKNOWN DC    C'I do not know that command. Type HELP for a list.'
GOODBYE  DC    C'Goodbye.'
BLANKS   DC    CL8' '
HELPTEXT DC    CL40'HELP   Show this list'
         DC    CL40'ECHO   Repeat whatever you type after it'
         DC    CL40'TIME   Show the day, date and time'
         DC    CL40'WAIT   Sleep: WAIT seconds (1 to 60)'
         DC    CL40'MEM    Show memory: MEM address length'
         DC    CL40'CRASH  Hit a bug, to show the report'
         DC    CL40'HALT   Stop the system'
NHELP    EQU   (*-HELPTEXT)/L'HELPTEXT
         DS    0F
COMMANDS DC    CL8'HELP',A(CMDHELP)
         DC    CL8'ECHO',A(CMDECHO)
         DC    CL8'TIME',A(CMDTIME)
         DC    CL8'WAIT',A(CMDWAIT)
         DC    CL8'MEM',A(CMDMEM)
         DC    CL8'CRASH',A(CMDCRASH)
         DC    CL8'HALT',A(CMDHALT)
NCOMMAND EQU   (*-COMMANDS)/12
TIMEUP   DC    C'Time is up.'
WAITUSE  DC    C'Use WAIT with 1 to 60 seconds, such as WAIT 5'
MEMUSE   DC    C'Use MEM with an address and length in hex, such as MEM 0 80'
NOMEMMSG DC    C'There is no memory at that address.'
TIMELINE DS    0C
TDAY     DC    CL10' '
TYEAR    DC    CL4' '
         DC    C'-'
TMONTH   DC    CL2' '
         DC    C'-'
TDATE    DC    CL2' '
         DC    C'  '
THOUR    DC    CL2' '
         DC    C':'
TMIN     DC    CL2' '
         DC    C':'
TSEC     DC    CL2' '
TIMELEN  EQU   *-TIMELINE
DAYNAMES DC    CL10'Monday'
         DC    CL10'Tuesday'
         DC    CL10'Wednesday'
         DC    CL10'Thursday'
         DC    CL10'Friday'
         DC    CL10'Saturday'
         DC    CL10'Sunday'
MEMOUT   DS    0C
MEMADDR  DC    CL8' '
         DC    C'  '
MEMHEX   DC    CL35' '
         DC    C'  '
MEMTEXT  DC    CL16' '
MEMOUTL  EQU   *-MEMOUT
HEADING  DC    C'*** '
TITLE    DC    CL20' '
TCODE    DC    CL4' '
         DC    C' '
TNAME    DC    CL22' '
HEADLEN  EQU   *-HEADING
TPGM     DC    CL20'PROGRAM CHECK'
TSVC     DC    CL20'UNEXPECTED SVC'
TEXT     DC    CL20'UNEXPECTED EXTERNAL'
WHERE    DC    C'Failed at  '
WHEREHEX DC    CL8' '
WHERELEN EQU   *-WHERE
PSWLINE  DC    C'PSW        '
PSWHEX1  DC    CL8' '
         DC    C' '
PSWHEX2  DC    CL8' '
PSWLEN   EQU   *-PSWLINE
REGTEXT  DC    C'Regs '
REGNUM   DC    C' '
         DC    CL5' '
REGHEX   DC    CL35' '
REGLEN   EQU   *-REGTEXT
NAMES    DC    CL22'(other)'
         DC    CL22'Not an instruction'
         DC    CL22'Privileged operation'
         DC    CL22'Bad EXECUTE'
         DC    CL22'Protected storage'
         DC    CL22'No such address'
         DC    CL22'Bad operand or address'
         DC    CL22'Bad decimal data'
         DC    CL22'Number too large'
         DC    CL22'Divide error'
         DC    CL22'Decimal too large'
         DC    CL22'Decimal divide error'
*
*  Which characters can be shown: anything else becomes a dot (4B)
*
READABLE DS    0C
         DC    X'4B4B4B4B4B4B4B4B4B4B4B4B4B4B4B4B'
         DC    X'4B4B4B4B4B4B4B4B4B4B4B4B4B4B4B4B'
         DC    X'4B4B4B4B4B4B4B4B4B4B4B4B4B4B4B4B'
         DC    X'4B4B4B4B4B4B4B4B4B4B4B4B4B4B4B4B'
         DC    X'404B4B4B4B4B4B4B4B4B4B4B4C4D4E4B'
         DC    X'504B4B4B4B4B4B4B4B4B5A5B5C5D5E4B'
         DC    X'60614B4B4B4B4B4B4B4B4B6B6C6D6E6F'
         DC    X'4B4B4B4B4B4B4B4B4B4B7A7B7C7D7E7F'
         DC    X'4B8182838485868788894B4B4B4B4B4B'
         DC    X'4B9192939495969798994B4B4B4B4B4B'
         DC    X'4B4BA2A3A4A5A6A7A8A94B4B4B4B4B4B'
         DC    X'4B4B4B4B4B4B4B4B4B4B4B4B4B4B4B4B'
         DC    X'4BC1C2C3C4C5C6C7C8C94B4B4B4B4B4B'
         DC    X'4BD1D2D3D4D5D6D7D8D94B4B4B4B4B4B'
         DC    X'4B4BE2E3E4E5E6E7E8E94B4B4B4B4B4B'
         DC    X'F0F1F2F3F4F5F6F7F8F94B4B4B4B4B4B'
NUCEND   DS    0X
NCARDS   EQU   (NUCEND-NUC+79)/80
         END   IMG
