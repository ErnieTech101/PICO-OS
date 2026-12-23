         TITLE 'PICO/OS MILESTONE 8 - RUNNING PROGRAMS'
* ---------------------------------------------------------------------
*  Original work. ESA/390, 31-bit. Runs on the bare machine.
*
*  How it starts
*     Card 1       24 IPL bytes, read into address 0
*     Cards 2-3    the loader, read into 200 by the IPL channel program
*     Cards 4-n    the nucleus, read into 1000 by the loader
*
*  Or, once INSTALL has copied the system to disk
*     Block 0      24 IPL bytes and the disk loader, read into 800
*     Block 1      a copy of memory from 200
*     Blocks 2-n   the nucleus, a copy of memory from 1000
*
*  Files
*     Blocks 64-71 the file list: a heading, then 127 entries of 32
*                  bytes. FILE, near the end, describes an entry.
*     Blocks 72-   the files. Each one is a single unbroken run of
*                  blocks. Each line in it is a length byte, then text.
*
*  Programs
*     RUN copies a program to address 20000 and starts it there, in
*     problem state with storage key 8. It can change only its own
*     64K, from 20000 to 2FFFF, and it asks the system for services
*     with the SVC instruction. PROGHDR, near the end, describes the
*     first 16 bytes of every program.
*
*  Halt codes (the last word of the wait PSW)
*     600D  the operator typed HALT
*     0BAD  a bug: read the report on the console
*     DEAD  a machine check: the (virtual) hardware failed
*     10AD  the loader could not read the deck
*     D15C  the disk loader could not read the disk
*     C0E1  no console found at device 0009
*     C0E2  the console reported an error
*
*  Registers with a fixed job
*     R1   subchannel being used (the I/O instructions require this)
*     R12  nucleus base address
*     R13  the same plus 4096, since one base covers only 4096 bytes
*     R14  return address
* ---------------------------------------------------------------------
IMG      START 0
DISKBUF  EQU   X'A000'             One disk block, above the nucleus
FILELIST EQU   X'B000'             The file list, 4096 bytes
FILEBUF  EQU   X'10000'            The file being used, 32768 bytes
USERMEM  EQU   X'20000'            Where programs run, 65536 bytes
USERARGS EQU   X'2FF80'            What was typed after the program name
USERBACK EQU   X'2FF70'            Holds an SVC 0, for BR 14 to reach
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
         LM    12,13,NUCADDR       Enter the nucleus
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
NUCADDR  DC    A(NUC,NUC+4096)     For R12 and R13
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
DSKINFO  DS    XL32                What the disk says about itself
FNAME    DS    CL16                The file name typed, in capitals
         DS    0D
USERPSW  DS    XL8                 The program's PSW and registers,
USERREGS DS    16F                   while the system works for it
ARGLEN   DS    F
ARGTEXT  DS    CL80                What was typed after its name
OLDENTRY DS    F                   The entry of a file being replaced
MEMCOPY  DS    XL16                Memory being displayed
         DS    X                   Spare byte for UNPK
*
* ---------------------------------------------------------------------
*  Cards 4 onward: the nucleus
* ---------------------------------------------------------------------
         ORG   IMG+X'1000'
NUC      DS    0H
         USING NUC,12,13
*
*  Note which device we came from now. Every I/O interrupt will
*  store its own device in the same place.
*
         MVC   BOOTSID,IPLSID
*
*  Install the interrupt handlers
*
         MVC   EXTNEW(40),NEWPSWS  All five new PSWs in one move
         LCTL  6,6,CR6VAL          Accept I/O interrupts, all classes
*
*  Give the system's memory key 0 and the program area key 8. A
*  program runs with key 8, so the hardware stops it from changing
*  anything outside its own area.
*
         SR    2,2                 R2 = key
         SR    3,3                 R3 = page
         L     4,USERLOW
KEYSYS   SSKE  2,3
         LA    3,4095(,3)
         LA    3,1(,3)
         CR    3,4
         BL    KEYSYS
         LA    2,X'80'
         L     4,USERHIGH
KEYUSER  SSKE  2,3
         LA    3,4095(,3)
         LA    3,1(,3)
         CR    3,4
         BL    KEYUSER
*
*  Find the console. We cannot go on without it.
*
         LH    3,CONDEV
         BAL   10,FINDDEV
         LTR   1,1
         BZ    NOCON
         ST    1,CONSID
*
*  Find the disk, and ask how big it is. We can manage without it.
*
         SR    0,0
         ST    0,DSKSID
         LH    3,DSKDEV
         BAL   10,FINDDEV
         LTR   1,1
         BZ    NODISK
         ST    1,DSKSID
         LA    2,SIZECCW
         BAL   10,DISKIO
         CLI   IODONE,1
         BNE   DISKBAD
         MVC   DSKSIZE,DSKINFO+14  Number of blocks
         L     3,DSKSIZE
         BCTR  3,0
         ST    3,DXLAST            The last block we may touch
         C     3,SYSLAST
         BNL   NODISK
DISKBAD  SR    0,0                 No use to us: carry on without it
         ST    0,DSKSID
*
*  Greet the operator
*
NODISK   DS    0H
         LA    2,HELLO
         LA    3,L'HELLO
         BAL   10,PRINT
         L     1,BOOTSID           Say which device we came from
         STSCH SCHIB
         BNZ   CONFAIL
         UNPK  HEXWORK(5),SCHIB+6(3)
         TR    HEXWORK(4),HEXTAB-240
         MVC   LOADDEV,HEXWORK
         LA    2,LOADMSG
         LA    3,LOADLEN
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
CMDHELP  L     4,AHELP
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
         BAL   11,FMTTIME
         LA    2,TIMELINE
         LA    3,TIMELEN
         BAL   10,PRINT
         B     PROMPT
*
*  FMTTIME: turn the clock value in WORK into words, in TIMELINE
*     Uses: R2, R3, R6 to R9. Returns through R11.
*
FMTTIME  LM    2,3,WORK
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
         BR    11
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
*  DISK: describe the disk
*
CMDDISK  BAL   11,NEEDDISK
         L     3,DSKSIZE
         CVD   3,WORK
         MVC   DISKNUM,DIGITS
         ED    DISKNUM,WORK+4
         LA    2,DISKMSG
         LA    3,DISKMSGL
         BAL   10,PRINT
         LA    2,DISKMSG2
         LA    3,L'DISKMSG2
         BAL   10,PRINT
         B     PROMPT
*
*  READ block: read a block, and show the first 128 of its 512 bytes
*
CMDREAD  BAL   11,NEEDDISK
         MVC   RADIX,TEN
         BAL   11,GETNUM
         LTR   8,8
         BNP   READHELP
         C     7,DSKSIZE
         BNL   NOBLOCK
         ST    7,LOCBLOCK          Which block
         MVI   LOCOP,X'06'         Locate for reading
         MVI   MOVECCW,X'42'       Read
         LA    2,BLOCKPGM
         BAL   10,DISKIO
         CLI   IODONE,1
         BNE   DISKERR
         L     9,ADISKBUF          Let MEM show it
         LA    7,8
         B     MEMLINE
READHELP LA    2,READUSE
         LA    3,L'READUSE
         BAL   10,PRINT
         B     PROMPT
*
*  WRITE block text: fill a block with the text, then blanks
*
CMDWRITE BAL   11,NEEDDISK
         MVC   RADIX,TEN
         BAL   11,GETNUM
         LTR   8,8
         BNP   WRITHELP
         C     7,DSKSIZE
         BNL   NOBLOCK
         C     7,SYSLAST
         BNH   SYSBLOCK            Do not let it overwrite the system
         BAL   11,READLIST           or a file, if there are files
         CLC   0(8,9),LISTMARK
         BNE   WRITEOK
         LA    6,NFILES
         USING FILE,9
WRITECHK LA    9,FILELEN(,9)
         CLI   FILENAME,0
         BE    WRITENXT
         L     1,FILESTRT
         CR    7,1
         BL    WRITENXT            Before this file
         AH    1,FILEBLKS
         CR    7,1
         BL    FILEBLK             Inside it
WRITENXT BCT   6,WRITECHK
         DROP  9
WRITEOK  DS    0H
         LA    4,1(,4)             Step over the blank before the text
         BCTR  5,0
         LTR   5,5
         BNP   WRITHELP
         ST    7,LOCBLOCK
         L     9,ADISKBUF
         MVI   0(9),C' '
         MVC   1(255,9),0(9)
         MVC   256(256,9),0(9)
         BCTR  5,0                 MVC wants the length less one
         EX    5,MOVETEXT
         MVI   LOCOP,X'01'         Locate for writing
         MVI   MOVECCW,X'41'       Write
         LA    2,BLOCKPGM
         BAL   10,DISKIO
         CLI   IODONE,1
         BNE   DISKERR
         LA    2,WROTE
         LA    3,L'WROTE
         BAL   10,PRINT
         B     PROMPT
MOVETEXT MVC   0(0,9),0(4)
WRITHELP LA    2,WRITEUSE
         LA    3,L'WRITEUSE
         BAL   10,PRINT
         B     PROMPT
*
*  INSTALL: copy the running system to the disk
*
CMDINST  BAL   11,NEEDDISK
         LA    2,INSTPGM
         BAL   10,DISKIO
         CLI   IODONE,1
         BNE   DISKERR
         LA    2,INSTMSG
         LA    3,L'INSTMSG
         BAL   10,PRINT
         B     PROMPT
*
*  Shared by the disk commands
*
NEEDDISK CLC   DSKSID,ZERO         Is there a disk?
         BNER  11
         LA    2,NODSKMSG
         LA    3,L'NODSKMSG
         BAL   10,PRINT
         B     PROMPT
NOBLOCK  LA    2,NOBLKMSG
         LA    3,L'NOBLKMSG
         BAL   10,PRINT
         B     PROMPT
SYSBLOCK LA    2,SYSBLMSG
         LA    3,L'SYSBLMSG
         BAL   10,PRINT
         B     PROMPT
FILEBLK  LA    2,FILBLMSG
         LA    3,L'FILBLMSG
         BAL   10,PRINT
         B     PROMPT
DISKERR  LA    2,DSKERMSG
         LA    3,L'DSKERMSG
         BAL   10,PRINT
         B     PROMPT
*
* ---------------------------------------------------------------------
*  The file commands
* ---------------------------------------------------------------------
*  FORMAT YES: start a new, empty file list
*
CMDFORM  BAL   11,NEEDDISK
         BAL   11,GETNAME
         CLC   FNAME,YES
         BNE   FORMWARN            Make sure it is really wanted
         L     2,ALIST
         LA    3,4095(,0)
         LA    3,1(,3)             R3 = 4096
         SR    5,5                 Clear the whole list
         MVCL  2,4
         L     9,ALIST
         MVC   0(8,9),LISTMARK
         BAL   11,WRITLIST
         LA    2,FORMMSG
         LA    3,L'FORMMSG
         B     SAYDONE
FORMWARN LA    2,WARNMSG
         LA    3,L'WARNMSG
         BAL   10,PRINT
         LA    2,WARNMSG2
         LA    3,L'WARNMSG2
         B     SAYDONE
*
*  LIST: show every file, then the totals
*
CMDLIST  BAL   11,OPENLIST
         USING FILE,9
         LA    4,NFILES            R4 = entries left to look at
         SR    5,5                 R5 = files found
         L     7,DSKSIZE
         S     7,FIRSTBLK          R7 = blocks free
         STM   4,7,LISTREGS
LISTNEXT LA    9,FILELEN(,9)
         CLI   FILENAME,0          Is this entry in use?
         BE    LISTSKIP
         LM    4,7,LISTREGS
         LA    5,1(,5)
         SH    7,FILEBLKS
         STM   4,7,LISTREGS
         MVC   LNAME,FILENAME
         MVC   LTYPE,TTEXT
         CLI   FILETYPE,0
         BE    LISTTEXT
         MVC   LTYPE,TPROG
LISTTEXT DS    0H
         L     3,FILEBYTS
         CVD   3,WORK
         MVC   LSIZE,DIGITS
         ED    LSIZE,WORK+4
         MVC   WORK(4),FILETIME
         XC    WORK+4(4),WORK+4
         ST    9,LISTHERE          FMTTIME uses R9
         BAL   11,FMTTIME
         MVC   LTIME,TYEAR
         LA    2,LISTLINE
         LA    3,LISTLINL
         BAL   10,PRINT
         L     9,LISTHERE
LISTSKIP L     4,LISTREGS
         BCTR  4,0
         ST    4,LISTREGS
         LTR   4,4
         BNZ   LISTNEXT
         DROP  9
         LM    4,7,LISTREGS
         CVD   5,WORK
         MVC   LCOUNT,DIGITS
         ED    LCOUNT,WORK+4
         CVD   7,WORK
         MVC   LFREE,DIGITS
         ED    LFREE,WORK+4
         LA    2,TOTALS
         LA    3,TOTALSL
         B     SAYDONE
*
*  SHOW name: print a file
*
CMDSHOW  BAL   11,OPENLIST
         BAL   11,NEEDNAME
         BAL   11,FINDFILE
         LTR   9,9
         BZ    NOFILE
         USING FILE,9
         CLI   FILETYPE,0
         BNE   SHOWPROG
         MVI   LOCFILE,X'06'
         MVI   FMOVE,X'42'
         BAL   11,FILEIO
         L     6,AFILEBUF          R6 = next line
         LR    7,6
         A     7,FILEBYTS          R7 = the end of the file
         DROP  9
SHOWLINE CR    6,7
         BNL   PROMPT
         SR    3,3
         IC    3,0(,6)             The length byte
         LA    2,1(,6)
         LA    6,1(3,6)            Move on to the line after it
         LTR   3,3
         BNZ   SHOWIT
         LA    2,BLANKS            The console cannot print nothing,
         LA    3,1                   so print one blank instead
SHOWIT   BAL   10,PRINT
         B     SHOWLINE
*
SHOWPROG LA    2,ISPROG
         LA    3,L'ISPROG
         B     SAYDONE
*
*  DELETE name
*
CMDDEL   BAL   11,OPENLIST
         BAL   11,NEEDNAME
         BAL   11,FINDFILE
         LTR   9,9
         BZ    NOFILE
         XC    0(FILELEN,9),0(9)   Its blocks are now free too
         BAL   11,WRITLIST
         LA    2,DELMSG
         LA    3,L'DELMSG
         B     SAYDONE
*
*  SAVE name: take lines from the operator until one is just a period
*
CMDSAVE  MVI   NEWTYPE,0
         BAL   11,OPENLIST
         BAL   11,NEEDNAME
         BAL   11,FINDFILE
         ST    9,OLDENTRY          Zero if this is a new file
         LTR   9,9
         BNZ   SAVEOLD
         BAL   11,FINDFREE         Is there room in the list?
         LTR   9,9
         BZ    LISTFULL
         B     SAVEASK
SAVEOLD  LA    2,REPLMSG
         LA    3,L'REPLMSG
         BAL   10,PRINT
SAVEASK  LA    2,SAVEMSG
         LA    3,L'SAVEMSG
         BAL   10,PRINT
         L     2,AFILEBUF
         L     3,FILEMAX
         SR    5,5                 Clear the buffer
         MVCL  2,4
         L     6,AFILEBUF          R6 = where the next line goes
         SR    7,7                 R7 = bytes so far
SAVELINE LA    2,LINECH
         LA    3,L'LINECH
         BAL   10,PRINT
         BAL   10,READ
         C     3,ONE
         BNE   SAVETEXT
         CLI   INBUF,C'.'
         BE    SAVEEND
SAVETEXT LA    8,1(3,7)            Bytes, once this line is added
         C     8,FILEMAX
         BH    SAVEBIG
         STC   3,0(,6)
         LTR   1,3
         BZ    SAVENEXT            An empty line has no text to move
         BCTR  1,0
         EX    1,MOVELINE
SAVENEXT LA    6,1(3,6)
         LR    7,8
         B     SAVELINE
MOVELINE MVC   1(0,6),INBUF
SAVEBIG  LA    2,BIGMSG            Keep what we have so far
         LA    3,L'BIGMSG
         BAL   10,PRINT
SAVEEND  LTR   7,7
         BZ    SAVENONE
SAVEFIT  DS    0H                  LOAD joins in here
*
*  Find a run of free blocks: start at the first one, and move past
*  each file that is in the way
*
         LA    8,511(,7)
         SRL   8,9                 R8 = blocks needed
         L     6,FIRSTBLK          R6 = where it might go
FITAGAIN LR    3,6
         AR    3,8                 R3 = just past where it would end
         C     3,DSKSIZE
         BH    DISKFULL
         L     9,ALIST
         LA    4,NFILES
         USING FILE,9
FITNEXT  LA    9,FILELEN(,9)
         CLI   FILENAME,0
         BE    FITSKIP
         L     1,FILESTRT
         CR    1,3
         BNL   FITSKIP             This file is after our place
         AH    1,FILEBLKS
         CR    1,6
         BNH   FITSKIP             This file is before our place
         LR    6,1                 In the way: try just past it
         B     FITAGAIN
FITSKIP  BCT   4,FITNEXT
*
*  Write the file first, and only then the list. If something goes
*  wrong in between, any old version is still intact.
*
         L     9,OLDENTRY
         LTR   9,9
         BNZ   SAVEPUT
         BAL   11,FINDFREE
SAVEPUT  MVC   FILENAME,FNAME
         ST    6,FILESTRT
         STH   8,FILEBLKS
         MVC   FILETYPE,NEWTYPE
         ST    7,FILEBYTS
         STCK  WORK
         MVC   FILETIME,WORK
         MVI   LOCFILE,X'01'
         MVI   FMOVE,X'41'
         BAL   11,FILEIO
         BAL   11,WRITLIST
         DROP  9
         LA    2,SAVEDMSG
         LA    3,L'SAVEDMSG
         B     SAYDONE
SAVENONE LA    2,NONEMSG
         LA    3,L'NONEMSG
         B     SAYDONE
DISKFULL LA    2,FULLMSG
         LA    3,L'FULLMSG
         B     SAYDONE
LISTFULL LA    2,LFULLMSG
         LA    3,L'LFULLMSG
         B     SAYDONE
NOFILE   LA    2,NOFILMSG
         LA    3,L'NOFILMSG
SAYDONE  BAL   10,PRINT
         B     PROMPT
*
* ---------------------------------------------------------------------
*  Programs
* ---------------------------------------------------------------------
*  LOAD name: read a program from the card reader and save it
*
CMDLOAD  MVI   NEWTYPE,1
         BAL   11,OPENLIST
         BAL   11,NEEDNAME
         BAL   11,FINDFILE
         ST    9,OLDENTRY
         LTR   9,9
         BNZ   LOADRDR
         BAL   11,FINDFREE
         LTR   9,9
         BZ    LISTFULL
LOADRDR  LH    3,RDRDEV
         BAL   10,FINDDEV
         LTR   1,1
         BZ    NORDR
         ST    1,RDRSID
         L     6,AFILEBUF          R6 = where the next card goes
         BAL   11,READCARD
         BNE   NOCARDS
         L     9,AFILEBUF
         USING PROGHDR,9
         CLC   PROGMARK,PROGWORD
         BNE   NOTPROG
         L     7,PROGLEN           R7 = bytes in the program
         C     7,SIXTEEN
         BNH   NOTPROG
         C     7,FILEMAX
         BH    NOTPROG
         DROP  9
         LR    4,7
         BCTR  4,0
         SR    5,5
         SRDL  4,32
         D     4,EIGHTY            R5 = cards still to read
         LTR   5,5
         BZ    SAVEFIT
LOADCARD LA    6,80(,6)
         BAL   11,READCARD
         BNE   NOCARDS
         BCT   5,LOADCARD
         B     SAVEFIT             The rest is just like SAVE
NORDR    LA    2,NORDRMSG
         LA    3,L'NORDRMSG
         B     SAYDONE
NOCARDS  LA    2,NOCRDMSG
         LA    3,L'NOCRDMSG
         B     SAYDONE
NOTPROG  LA    2,NOPRGMSG
         LA    3,L'NOPRGMSG
         B     SAYDONE
*
*  READCARD: read one card to the address in R6
*     Out:  condition code "equal" if it worked. Returns through R11.
*
READCARD ST    6,CARDPGM
         MVI   CARDPGM,X'02'
         LA    2,CARDPGM
         L     1,RDRSID
         BAL   14,STARTIO
         CLI   IODONE,1
         BR    11
*
*  RUN name text: run a program, and give it the text
*
CMDRUN   BAL   11,OPENLIST
         BAL   11,NEEDNAME
         MVC   ARGTEXT,BLANKS80
         LA    4,1(,4)             Step over the blank after the name
         BCTR  5,0
         LTR   5,5
         BP    RUNARGS
         SR    5,5
         B     RUNFIND
RUNARGS  LR    1,5
         BCTR  1,0
         EX    1,MOVEARGS
RUNFIND  ST    5,ARGLEN
         BAL   11,FINDFILE
         LTR   9,9
         BZ    NOFILE
         USING FILE,9
         CLI   FILETYPE,1
         BNE   NOTPROG2
         MVI   LOCFILE,X'06'
         MVI   FMOVE,X'42'
         BAL   11,FILEIO
         DROP  9
         L     9,AFILEBUF
         USING PROGHDR,9
         CLC   PROGMARK,PROGWORD   Make sure it is still a good one
         BNE   NOTPROG2
         L     5,PROGLEN
         C     5,FILEMAX
         BH    NOTPROG2
         L     8,PROGSTRT          R8 = where it starts, from its
         CR    8,5                      first byte
         BNL   NOTPROG2
         DROP  9
         LR    4,9                 Copy it to the program area, and
         L     2,USERLOW             clear the rest of that area
         L     3,USERHIGH
         SR    3,2
         MVCL  2,4
         L     1,AARGS
         MVC   0(80,1),ARGTEXT
         L     2,ABACK
         MVC   0(2,2),SVCZERO
*
*  Set up its first registers and PSW
*
         XC    USERREGS(64),USERREGS
         ST    1,USERREGS+4        R1  = the text
         MVC   USERREGS(4),ARGLEN  R0  = its length
         ST    2,USERREGS+56       R14 = where to go when finished
         A     8,USERLOW
         ST    8,USERREGS+60       R15 = its own starting address
         ST    8,USERPSW+4
         MVC   USERPSW(4),PROGPSW
         OI    USERPSW+4,X'80'
*
*  Let the operator's interrupt key stop it. If the key was pressed
*  earlier, get that one out of the way first.
*
         LCTL  0,0,CR0KEY
         SSM   KEYON
         SSM   DISABLED
RESUME   LM    0,15,USERREGS       Hand over to the program
         LPSW  USERPSW
MOVEARGS MVC   ARGTEXT(0),0(4)
NOTPROG2 LA    2,ISTEXT
         LA    3,L'ISTEXT
         B     SAYDONE
*
* ---------------------------------------------------------------------
*  The services. SVCINT comes here with R0 and R1 as the program set
*  them. Each service ends by going to RESUME.
* ---------------------------------------------------------------------
*  SVC 0: the program has finished. R15 = its return code.
*
SVCEND   LCTL  0,0,CR0NONE
         L     3,USERREGS+60
         N     3,CODEMASK          Codes are 0 to 4095
         BZ    PROMPT              Zero means all went well
         CVD   3,WORK
         MVC   RCNUM,DIGITS
         ED    RCNUM,WORK+4
         LA    2,RCMSG
         LA    3,RCMSGL
         B     SAYDONE
*
*  SVC 1: print a line. R1 = the text, R0 = its length.
*
SVCPRINT LR    7,0
         LTR   7,7
         BP    SVCPR1
         LA    2,BLANKS            Nothing to print: a blank line
         LA    3,1
         B     SVCPR3
SVCPR1   C     7,LINEMAX
         BNH   SVCPR2
         L     7,LINEMAX
SVCPR2   LR    3,7
         BAL   11,CHKUSER
         LR    2,6
SVCPR3   BAL   10,PRINT
         B     RESUME
*
*  SVC 2: read a line. R1 = an 80-byte area. R0 is set to the length.
*
SVCREAD  LA    7,80
         BAL   11,CHKUSER
         BAL   10,READ
         MVC   0(80,6),INBUF
         ST    3,USERREGS
         B     RESUME
*
*  SVC 3: the day, date and time. R1 = a 30-byte area.
*
SVCTIME  LA    7,TIMELEN
         BAL   11,CHKUSER
         ST    6,TIMEAREA
         STCK  WORK
         BAL   11,FMTTIME
         L     6,TIMEAREA
         MVC   0(TIMELEN,6),TIMELINE
         B     RESUME
*
*  CHKUSER: is an area the program gave us really its own?
*     In:   R1 = address, R7 = length
*     Out:  R6 = address. Does not return if the answer is no.
*     Uses: R7. Returns through R11.
*
CHKUSER  LA    6,0(,1)             Drop any mode flag
         C     6,USERLOW
         BL    BADAREA
         AR    7,6
         C     7,USERHIGH
         BNHR  11
BADAREA  LA    7,SVCCODE
         LA    8,SVCOLD
         MVC   TITLE,TAREA
         MVC   TNAME,BLANKS80
         B     REPORT
*
* ---------------------------------------------------------------------
*  Subroutines for files. All return through R11.
* ---------------------------------------------------------------------
*  OPENLIST: read the file list, and make sure there is one
*     Out:  R9 = its address
*
OPENLIST ST    11,OPENRET
         BAL   11,NEEDDISK
         BAL   11,READLIST
         L     11,OPENRET
         CLC   0(8,9),LISTMARK
         BER   11
         LA    2,NOLSTMSG
         LA    3,L'NOLSTMSG
         B     SAYDONE
*
*  READLIST and WRITLIST: read or write the file list
*     Out:  R9 = its address. Uses R1, R2, R10, R14.
*
READLIST MVI   LOCLIST,X'06'
         MVI   LMOVE,X'42'
         B     LISTIO
WRITLIST MVI   LOCLIST,X'01'
         MVI   LMOVE,X'41'
LISTIO   LA    2,LISTPGM
         BAL   10,DISKIO
         CLI   IODONE,1
         BNE   DISKERR
         L     9,ALIST
         BR    11
*
*  FILEIO: read or write the file whose entry is at R9. The caller
*  sets the two command codes. Uses R1, R2, R10, R14.
*
         USING FILE,9
FILEIO   MVC   LOCFILE+4(4),FILESTRT
         LH    1,FILEBLKS
         STH   1,LOCFILE+2
         SLL   1,9                 Blocks to bytes
         STH   1,FMOVE+6
         LA    2,FILEPGM
         BAL   10,DISKIO
         CLI   IODONE,1
         BNE   DISKERR
         BR    11
*
*  FINDFILE: look for the file called FNAME
*  FINDFREE: look for an entry that is not in use
*     Out:  R9 = the entry, or zero. Uses R4.
*
FINDFILE L     9,ALIST
         LA    4,NFILES
FINDF1   LA    9,FILELEN(,9)
         CLC   FILENAME,FNAME
         BER   11
         BCT   4,FINDF1
         SR    9,9
         BR    11
FINDFREE L     9,ALIST
         LA    4,NFILES
FINDF2   LA    9,FILELEN(,9)
         CLI   FILENAME,0
         BER   11
         BCT   4,FINDF2
         SR    9,9
         BR    11
         DROP  9
*
*  NEEDNAME: like GETNAME, but insist on a good name
*  GETNAME:  copy the next word on the command line to FNAME
*     In:   R4 = where to look, R5 = characters left
*     Out:  FNAME in capitals; R8 = its length, or 17 if too long
*     Uses: R1, R6
*
NEEDNAME ST    11,OPENRET
         BAL   11,GETNAME
         L     11,OPENRET
         LTR   8,8
         BZ    BADNAME
         C     8,SIXTEEN
         BNHR  11
BADNAME  LA    2,NAMEMSG
         LA    3,L'NAMEMSG
         B     SAYDONE
GETNAME  MVC   FNAME,BLANKS
         LA    6,FNAME
         SR    8,8
NAMESKIP LTR   5,5
         BNPR  11                  End of the line
         CLI   0(4),C' '
         BNE   NAMECHAR
         LA    4,1(,4)
         BCTR  5,0
         B     NAMESKIP
NAMECHAR LA    8,1(,8)
         C     8,SIXTEEN
         BHR   11                  Too long
         MVC   0(1,6),0(4)
         OI    0(6),X'40'          Make it a capital
         LA    6,1(,6)
         LA    4,1(,4)
         BCTR  5,0
         LTR   5,5
         BNPR  11
         CLI   0(4),C' '
         BNE   NAMECHAR
         BR    11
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
*  DISKIO: the same for the disk, but it returns through R10
*     In:   R2 = address of the CCW
*     Out:  IODONE, IOSTAT and IORESID describe the result
*     Uses: R1. Returns through R14.
* ---------------------------------------------------------------------
DISKIO   LR    14,10
         L     1,DSKSID
         B     STARTIO
CONIO    L     1,CONSID
STARTIO  ST    2,ORBCCW
         ST    1,IOSID             Tell the I/O handler what to expect
         MVI   IODONE,0            Nothing has finished yet
CONSTART SSCH  ORB                 Start the device
         BZ    CONWAIT
         BC    1,CONFAIL           CC 3: the device has gone
         TSCH  IRB                 It has something to tell us first,
         B     CONSTART              so collect that and try again
CONWAIT  CLI   IODONE,0            Has the I/O handler been called?
         BNER  14
         LPSW  WAITPSW             No: sleep until an I/O interrupt
AWAKE    SSM   DISABLED            Awake: shut interrupts off again
         B     CONWAIT
*
* ---------------------------------------------------------------------
*  FINDDEV: find a device by its number and switch it on
*     In:   R3 = device number
*     Out:  R1 = its subchannel, or zero if it does not exist
*     Uses: R3. Returns through R10.
* ---------------------------------------------------------------------
FINDDEV  STH   3,WORK
         L     1,FIRSTSID
FINDNEXT STSCH SCHIB
         BC    1,FINDNONE          CC 3: there are no more subchannels
         TM    SCHIB+5,X'01'       Is a device attached here?
         BZ    FINDSTEP
         CLC   SCHIB+6(2),WORK     Is it the one we want?
         BE    FINDGOT
FINDSTEP LA    1,1(,1)
         B     FINDNEXT
FINDGOT  OI    SCHIB+5,X'80'       Switch the subchannel on
         MSCH  SCHIB
         BZR   10
FINDNONE SR    1,1
         BR    10
*
* ---------------------------------------------------------------------
*  The I/O interrupt handler: note the result and wake the sleeper
* ---------------------------------------------------------------------
IOINT    STM   0,15,IOSAVE
         LM    12,13,NUCADDR
         L     1,IPLSID            The hardware names the device here
         TSCH  IRB                 Collect its status
         BNZ   IORET               Nothing to collect
         C     1,IOSID
         BNE   IORET               Not the device we are waiting for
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
         LM    12,13,NUCADDR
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
         LM    12,13,NUCADDR
         TM    SVCOLD+1,X'01'      Was it a program that asked?
         BZ    SVCBAD
         SR    5,5
         IC    5,SVCCODE+1
         C     5,LASTSVC           Is there such a service?
         BH    SVCBAD
         MVC   USERREGS(64),REGSAVE
         MVC   USERPSW,SVCOLD
         SLL   5,2
         L     5,SERVICES(5)
         BR    5
SVCBAD   DS    0H
         MVC   PGMNEW(8),BADPSW
         LA    7,SVCCODE
         LA    8,SVCOLD
         MVC   TITLE,TSVC
         MVC   TNAME,BLANKS80      These have no second name
         B     REPORT
*
EXTINT   STM   0,15,REGSAVE
         LM    12,13,NUCADDR
         CLC   EXTCODE,KEYINT      Is it the operator's key?
         BE    EXTKEY
         CLC   EXTCODE,TIMERINT    Is it our alarm?
         BNE   EXTBAD
         MVI   ALARM,1
         NI    EXTOLD,X'FE'        Go back with external interrupts off
         NI    EXTOLD+1,X'FD'        and no longer waiting
         LM    0,15,REGSAVE
         LPSW  EXTOLD
EXTKEY   TM    EXTOLD+1,X'01'      Is a program running?
         BO    EXTSTOP
         NI    EXTOLD,X'FE'        No: ignore it
         LM    0,15,REGSAVE
         LPSW  EXTOLD
EXTSTOP  LCTL  0,0,CR0NONE
         LA    2,STOPMSG
         LA    3,L'STOPMSG
         B     SAYDONE
EXTBAD   DS    0H
         MVC   PGMNEW(8),BADPSW
         LA    7,EXTCODE
         LA    8,EXTOLD
         MVC   TITLE,TEXT
         MVC   TNAME,BLANKS80
*
*  The report
*
*  If a program was to blame, we carry on afterwards. If it was the
*  system itself, we halt.
*
REPORT   MVI   INUSER,0
         TM    1(8),X'01'          Look at the old PSW
         BZ    REPORT2
         MVI   INUSER,1
REPORT2  UNPK  HEXWORK(5),0(3,7)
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
         CLI   INUSER,1
         BE    PROGDEAD
         LPSW  BADPSW              The system failed: halt with 0BAD
PROGDEAD LCTL  0,0,CR0NONE
         MVC   PGMNEW(8),NEWPSWS+16   Ready for the next one
         LA    2,DEADMSG
         LA    3,L'DEADMSG
         B     SAYDONE
*
*  PANIC: like PRINT, but without interrupts
*
PANIC    CLI   INUSER,1            If only a program failed, the normal
         BE    PRINT                 way still works
         ST    2,CONCCW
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
*
*  Disk channel programs. Each one says which blocks we may touch
*  (63), finds the place (43), then reads (42) or writes (41).
*
SIZECCW  DC    X'64',AL3(DSKINFO),X'20000020'      What are you?
BLOCKPGM DC    X'63',AL3(DXDATA),X'40000010'
         DC    X'43',AL3(LOCDATA),X'40000008'
MOVECCW  DC    X'42',AL3(DISKBUF),X'00000200'
LISTPGM  DC    X'63',AL3(DXDATA),X'40000010'
         DC    X'43',AL3(LOCLIST),X'40000008'
LMOVE    DC    X'42',AL3(FILELIST),X'00001000'
FILEPGM  DC    X'63',AL3(DXDATA),X'40000010'
         DC    X'43',AL3(LOCFILE),X'40000008'
FMOVE    DC    X'42',AL3(FILEBUF),X'00000000'
INSTPGM  DC    X'63',AL3(DXDATA),X'40000010'
         DC    X'43',AL3(LOCNUC),X'40000008'
         DC    X'41',AL3(NUC),X'4000',AL2(NUCBLKS*512)
         DC    X'43',AL3(LOCLOW),X'40000008'
         DC    X'41',AL3(LOADER),X'40000200'
         DC    X'43',AL3(LOCBOOT),X'40000008'
         DC    X'41',AL3(BOOTBLK),X'00000200'      Boot block last
CONCCW   DC    X'09000000',X'20000000'
READCCW  DC    X'0A',AL3(INBUF),X'20000050'   Read up to 80 characters
CR0TIMER DC    X'00000800'         Only the alarm may interrupt
CR0NONE  DC    F'0'
CR0KEY   DC    X'00000040'         Only the interrupt key may interrupt
PROGPSW  DC    X'01890000'         Key 8, problem state, key allowed
USERLOW  DC    A(USERMEM)
USERHIGH DC    A(USERMEM+65536)
AARGS    DC    A(USERARGS)
ABACK    DC    A(USERBACK)
AHELP    DC    A(HELPTEXT)
CODEMASK DC    X'00000FFF'
LINEMAX  DC    F'130'
EIGHTY   DC    F'80'
TIMEAREA DC    F'0'
RDRSID   DC    F'0'
CARDPGM  DC    X'02000000',X'20000050'   Read a card
LASTSVC  DC    A((SERVEND-SERVICES)/4-1)
SERVICES DC    A(SVCEND,SVCPRINT,SVCREAD,SVCTIME)
SERVEND  DS    0F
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
BOOTSID  DC    F'0'                The device we were IPLed from
DSKSID   DC    F'0'                Zero if there is no disk
IOSID    DC    F'0'                The device we are waiting for
DSKSIZE  DC    F'0'
SYSLAST  DC    F'71'               The last block kept for the system
ADISKBUF DC    A(DISKBUF)
DXDATA   DC    XL12'00'            From block 0, writing allowed
DXLAST   DC    F'0'                  to here
LOCDATA  DS    0F
LOCOP    DC    X'06',X'00',H'1'    Operation, and one block
LOCBLOCK DC    F'0'                Which block
LOCLIST  DC    X'0600',H'8',F'64'  The 8 blocks of the file list
LOCFILE  DC    X'0600',H'0',F'0'   Filled in by FILEIO
FIRSTBLK DC    F'72'               Where files may begin
ALIST    DC    A(FILELIST)
AFILEBUF DC    A(FILEBUF)
FILEMAX  DC    F'32768'
ONE      DC    F'1'
OPENRET  DC    F'0'
LISTHERE DC    F'0'
LISTREGS DC    4F'0'
LOCBOOT  DC    X'0100',H'1',F'0'   Write 1 block at block 0
LOCLOW   DC    X'0100',H'1',F'1'   Write 1 block at block 1
LOCNUC   DC    X'0100',AL2(NUCBLKS),F'2'   Write the rest from block 2
CONDEV   DC    X'0009'
DSKDEV   DC    X'0120'
NAMESIZE DC    H'22'
IORESID  DC    H'0'                Bytes of the buffer left unused
IOSTAT   DC    X'00'               The device's final status
MONTHS   DC    H'31,28,31,30,31,30,31,31,30,31,30,31'
FEB28    DC    H'28'
FEB29    DC    H'29'
DAYSIZE  DC    H'10'
KEYINT   DC    X'0040'             External interrupt code of the key
RDRDEV   DC    X'000C'
SVCZERO  DC    X'0A00'             The instruction SVC 0
TIMERINT DC    X'1004'             External interrupt code of the alarm
ALARM    DC    X'00'               1 once the alarm has gone off
IODONE   DC    X'00'               0 waiting, 1 worked, 2 failed
DISABLED DC    X'00'
KEYON    DC    X'01'               External interrupts allowed
INUSER   DC    X'00'               1 if a program failed, not us
NEWTYPE  DC    X'00'               Type of the file being saved
HEXTAB   DC    C'0123456789ABCDEF'
HELLO    DC    C'PICO/OS  Personal Interactive Control Operating System'
HINT     DC    C'Type HELP for a list of commands.'
PROMPTCH DC    C'>'
NOTKNOWN DC    C'I do not know that command. Type HELP for a list.'
GOODBYE  DC    C'Goodbye.'
BLANKS   DC    CL16' '
LOADMSG  DC    C'Loaded from device '
LOADDEV  DC    CL4' '
LOADLEN  EQU   *-LOADMSG
DIGITS   DC    X'4020202020202120'
DISKMSG  DC    C'Disk 0120 has'
DISKNUM  DC    CL8' '
         DC    C' blocks of 512 bytes.'
DISKMSGL EQU   *-DISKMSG
DISKMSG2 DC    C'Blocks 0 to 71 hold the system and the file list.'
READUSE  DC    C'Use READ with a block number, such as READ 100'
WRITEUSE DC    C'Use WRITE with a block and text, such as WRITE 100 Hello'
WROTE    DC    C'Written.'
INSTMSG  DC    C'The system is on the disk. You can now IPL from 0120.'
NODSKMSG DC    C'There is no usable disk at 0120.'
NOBLKMSG DC    C'The disk has no such block. DISK shows its size.'
SYSBLMSG DC    C'Blocks 0 to 71 hold the system and the file list.'
FILBLMSG DC    C'That block belongs to a file.'
LISTMARK DC    CL8'FILES 01'       Marks a disk that has a file list
YES      DC    CL16'YES'
FORMMSG  DC    C'The disk is ready for files.'
WARNMSG  DC    C'This erases every file on the disk, but not the system.'
WARNMSG2 DC    C'To go ahead, type FORMAT YES'
LISTLINE DS    0C
LNAME    DC    CL16' '
LTYPE    DC    CL7' '
LSIZE    DC    CL8' '
         DC    C'  '
LTIME    DC    CL20' '
LISTLINL EQU   *-LISTLINE
TTEXT    DC    CL7'Text'
TPROG    DC    CL7'Program'
TOTALS   DC    C'Files:'
LCOUNT   DC    CL8' '
         DC    C'   Free blocks:'
LFREE    DC    CL8' '
TOTALSL  EQU   *-TOTALS
PROGWORD DC    CL8'PROGRAM1'       Every program starts with this
ISPROG   DC    C'That is a program. Use RUN with it.'
ISTEXT   DC    C'That file is not a program.'
NORDRMSG DC    C'There is no card reader at 000C.'
NOCRDMSG DC    C'The card reader is empty, or ran out of cards.'
NOPRGMSG DC    C'The cards in the reader are not a program.'
STOPMSG  DC    C'The program was stopped by the operator.'
DEADMSG  DC    C'The program was stopped. PICO/OS is still running.'
RCMSG    DC    C'Return code'
RCNUM    DC    CL8' '
RCMSGL   EQU   *-RCMSG
BLANKS80 DC    CL80' '
DELMSG   DC    C'Deleted.'
SAVEMSG  DC    C'Type your text. End with a line that is just a period.'
REPLMSG  DC    C'This will replace the file of that name.'
LINECH   DC    C':'
SAVEDMSG DC    C'Saved.'
NONEMSG  DC    C'No text, so nothing was saved.'
BIGMSG   DC    C'The file is full. Saving all but that last line.'
FULLMSG  DC    C'There is not enough free space on the disk.'
LFULLMSG DC    C'The file list is full. Delete a file first.'
NOFILMSG DC    C'There is no file of that name. LIST shows them all.'
NOLSTMSG DC    C'This disk is not set up for files. Type FORMAT YES'
NAMEMSG  DC    C'Give a file name of 1 to 16 characters.'
DSKERMSG DC    C'The disk reported an error.'
         DS    0F
COMMANDS DC    CL8'HELP',A(CMDHELP)
         DC    CL8'ECHO',A(CMDECHO)
         DC    CL8'TIME',A(CMDTIME)
         DC    CL8'WAIT',A(CMDWAIT)
         DC    CL8'MEM',A(CMDMEM)
         DC    CL8'LIST',A(CMDLIST)
         DC    CL8'SHOW',A(CMDSHOW)
         DC    CL8'SAVE',A(CMDSAVE)
         DC    CL8'DELETE',A(CMDDEL)
         DC    CL8'LOAD',A(CMDLOAD)
         DC    CL8'RUN',A(CMDRUN)
         DC    CL8'FORMAT',A(CMDFORM)
         DC    CL8'DISK',A(CMDDISK)
         DC    CL8'READ',A(CMDREAD)
         DC    CL8'WRITE',A(CMDWRITE)
         DC    CL8'INSTALL',A(CMDINST)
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
TAREA    DC    CL20'BAD AREA FOR SVC'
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
*
*  The help text. It is out of reach of R12 and R13, so HELP finds it
*  through AHELP.
*
HELPTEXT DC    CL44'HELP     Show this list'
         DC    CL44'ECHO     Repeat whatever you type after it'
         DC    CL44'TIME     Show the day, date and time'
         DC    CL44'WAIT     Sleep: WAIT seconds (1 to 60)'
         DC    CL44'MEM      Show memory: MEM address length'
         DC    CL44'LIST     List your files'
         DC    CL44'SHOW     Print a file: SHOW name'
         DC    CL44'SAVE     Type in a file: SAVE name'
         DC    CL44'DELETE   Delete a file: DELETE name'
         DC    CL44'LOAD     Read a program from cards: LOAD name'
         DC    CL44'RUN      Run a program: RUN name text'
         DC    CL44'FORMAT   Prepare the disk for files'
         DC    CL44'DISK     Describe the disk'
         DC    CL44'READ     Show a disk block: READ block'
         DC    CL44'WRITE    Fill a block: WRITE block text'
         DC    CL44'INSTALL  Copy the system to disk'
         DC    CL44'CRASH    Hit a bug, to show the report'
         DC    CL44'HALT     Stop the system'
NHELP    EQU   (*-HELPTEXT)/L'HELPTEXT
*
* ---------------------------------------------------------------------
*  The boot block. INSTALL writes this to block 0 of the disk. An IPL
*  reads it into address 800, so it must run there, not here. That is
*  why its addresses are worked out from its own start.
* ---------------------------------------------------------------------
         DS    0D
BOOTBLK  DC    X'00080000',X'80000818'   IPL PSW: start just below
         DC    X'02000800',X'20000200'   Read all of block 0 into 800
         DC    XL8'00'                   Not used
         DROP  12,13
         USING BOOTBLK,15
         LA    15,X'800'
         MVC   PGMNEW(8),BTBADPSW
         L     1,IPLSID            Read from the disk we IPLed from
         SSCH  BTORB
         BNZ   BTFAIL
BTWAIT   TSCH  BTIRB
         BC    4,BTWAIT            Not finished yet
         BNZ   BTFAIL
         TM    BTIRB+8,X'F3'       Any unusual unit status?
         BNZ   BTFAIL
         CLI   BTIRB+9,0           Any channel error?
         BNE   BTFAIL
         TM    BTIRB+8,X'04'       Is the disk itself finished?
         BZ    BTWAIT
         LM    12,13,NUCADDR       Enter the nucleus
         BR    12
BTFAIL   LPSW  BTDSKPSW
         DS    0D
BTDSKPSW DC    X'000A0000',X'0000D15C'
BTBADPSW DC    X'000A0000',X'00000BAD'
BTPGM    DC    X'63',AL3(BTEXT-BOOTBLK+X'800'),X'40000010'
         DC    X'43',AL3(BTLOW-BOOTBLK+X'800'),X'40000008'
         DC    X'42',AL3(LOADER),X'40000200'
         DC    X'43',AL3(BTNUC-BOOTBLK+X'800'),X'40000008'
         DC    X'42',AL3(NUC),X'0000',AL2(NUCBLKS*512)
BTORB    DC    F'0',X'0000FF00',A(BTPGM-BOOTBLK+X'800')
BTEXT    DC    X'40000000',2F'0',F'63'      Blocks 0 to 63, no writing
BTLOW    DC    X'0600',H'1',F'1'            Read 1 block at block 1
BTNUC    DC    X'0600',AL2(NUCBLKS),F'2'    Read the rest from block 2
         ORG   BOOTBLK+512
         DROP  15
NUCEND   DS    0X
BTIRB    EQU   BOOTBLK+512         Just after the block, once at 800
NUCBLKS  EQU   (NUCEND-NUC+511)/512
NCARDS   EQU   (NUCEND-NUC+79)/80
*
*  One entry in the file list. A free entry is all zeros.
*
FILE     DSECT
FILENAME DS    CL16
FILESTRT DS    F                   Its first block
FILETYPE DS    X                   0 for text, 1 for a program
         DS    X
FILEBLKS DS    H                   How many blocks it has
FILEBYTS DS    F                   How many bytes are used
FILETIME DS    XL4                 When it was saved
FILELEN  EQU   *-FILE
NFILES   EQU   4096/FILELEN-1
*
*  The first 16 bytes of every program
*
PROGHDR  DSECT
PROGMARK DS    CL8                 PROGRAM1
PROGLEN  DS    F                   Its length, including these bytes
PROGSTRT DS    F                   Where it starts, from its first byte
         END   IMG
