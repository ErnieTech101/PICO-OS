         TITLE 'PICO/OS SYSCORE - VERSION 1.1'
* ---------------------------------------------------------------------
*  Original work. ESA/390, 31-bit. Runs on the bare machine.
*
*  How it starts
*     Card 1       24 IPL bytes, read into address 0
*     Cards 2-3    the loader, read into 200 by the IPL channel program
*     Cards 4-n    the core, read into 1000 by the loader
*
*  Or, once INSTALL has copied the system to disk
*     Block 0      24 IPL bytes and the disk loader, read into 800
*     Block 1      a copy of memory from 200
*     Blocks 2-55  the core, a copy of memory from 1000
*     Blocks 72-   the rest of it, up to block 129
*
*  Files
*     Blocks 56-71 the file list: a heading, then 127 entries of 64
*                  bytes. FILE, near the end, describes an entry.
*     Blocks 130-  the files. Each one is a single unbroken run of
*                  blocks. Each line in it is a length byte, then text.
*
*  The parts of the system
*     SYSCORE   the core: start-up, commands, programs, SVC services,
*               interrupts, errors and the log. Messages begin PCR.
*     CONSADM   Console Administration, PCN
*     MEMADM    Memory Administration, PMM
*     DSETADM   Data Set Administration, PDS: the disk and its files
*     PJL       the Pico Job Language, PJL
*     TERMADM   Terminal Administration, PTM: the 3270 screens
*     SYSTOOL   the system tools, PTL: programs such as COPY and SORT,
*               each with a source file of its own
*
*  File names
*     Up to 44 characters, in parts of 1 to 8 with a period between.
*     The first part is the owner, the last says what the file is:
*     DAVE.NOTES.TEXT, DAVE.DEMO.JOB, PICO1.SORT.PROG. GETNAME fills in
*     what the operator leaves out.
*
*  Who we are talking to
*     CURTERM is zero while we work for the operator's console, or the
*     address of a TERM entry while we work for a 3270. PRINT and READ
*     look at it, so the commands and programs need not care.
*
*  Jobs
*     SUBMIT goes through the job twice. Pass 1 only checks it. Pass 2
*     runs it: it collects one step's EXEC and DD statements, starts
*     the program, and carries on when the program has ended. While a
*     job is running, PROMPT leads to JOBHOOK, not to the operator.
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
*     R12  core base address
*     R13  the same plus 4096, since one base covers only 4096 bytes
*     R14  return address
*     R15  the same as R12 plus 8192
* ---------------------------------------------------------------------
IMG      START 0
DISKBUF  EQU   X'88000'            One disk block
FILELIST EQU   X'89000'            The file list, 8192 bytes
STEPTAB  EQU   X'8B000'            One STEP entry for each job step
DDTAB    EQU   X'8B800'            One DD entry for each DD statement
FILEBUF  EQU   X'10000'            The file being used, 32768 bytes
SUBSAVE  EQU   X'F000'             Programs that wait for a command:
*                                    registers, PSW, LASTID
USERMEM  EQU   X'20000'            Where programs run, 65536 bytes
USERARGS EQU   X'2FF80'            What was typed after the program name
USERBACK EQU   X'2FF70'            Holds an SVC 0, for BR 14 to reach
JOBBUF   EQU   X'30000'            The job being run, 32768 bytes
TERMTAB  EQU   X'90000'            One TERM entry for each 3270
TERMOUT  EQU   X'98000'            What we send to a 3270
TERMIN   EQU   X'99000'            What a 3270 sends to us
TERMCOL  EQU   X'94000'            TERMOUT again, with colors added
EDLINES  EQU   X'100000'           The editor: its lines,
EDTAB    EQU   X'200000'             their order,
EDFREE   EQU   X'210000'             the free ones,
EDTEMP   EQU   X'220000'             lines on their way,
EDSCR    EQU   X'9A000'              the screen as it came back,
EDDISP   EQU   X'9B000'              the numbers we showed,
EDWORK   EQU   X'9B200'              and a work area
LOGBUF   EQU   X'80000'            The system log, 32768 bytes
DDBUFS   EQU   X'40000'            Lines for the DD statements: 8 areas
*                                    of 32768 bytes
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
         LA    4,NCARDS            R4 = core cards still to read
         LA    2,CARDCCW           R2 = channel program for DOIO
NEXTCARD BAL   14,DOIO             Read one card
         BNZ   LOADFAIL
         L     5,CARDCCW           Move the read address up 80 bytes
         LA    0,80                (the command code is in the top
         AR    5,0                  byte, which this leaves alone)
         ST    5,CARDCCW
         BCT   4,NEXTCARD
         LM    12,13,COREADDR      Enter the core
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
COREADDR DC    A(CORE,CORE+4096)   For R12 and R13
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
FNAME    DS    CL44                The full name of a file
         DS    CL8                 Blanks, to end a scan or a compare
NAMEWORK DS    CL44                The name as it was typed
         DS    CL1
         DS    0D
USERPSW  DS    XL8                 The program's PSW and registers,
USERREGS DS    16F                   while the system works for it
ARGLEN   DS    F
ARGTEXT  DS    CL80                What was typed after its name
OLDENTRY DS    F                   The entry of a file being replaced
MEMCOPY  DS    XL16                Memory being displayed
         DS    X                   Spare byte for UNPK
JCAPS    DS    CL81                A job statement, in capitals
JTEXT    DS    CL81                The same, as it was typed
JNAME    DS    CL8                 The name on the statement
JWORD    DS    CL8                 A word from it
LASTID   DS    CL8                 The last message that was not an I
LOGWORK  DS    XL8
LOGREGS  DS    16F
PARMTEXT DS    CL80                The PARM text for this step
MSGLINE  DS    CL130               Where some messages are put together
TERMREGS DS    16F                 Registers while TERMADM works
WORKEND  DS    0X                  Must not pass 800
*
* ---------------------------------------------------------------------
*  Cards 4 onward: the core
* ---------------------------------------------------------------------
         ORG   IMG+X'1000'
CORE     DS    0H
         USING CORE,12,13
         LA    15,4095(,13)
         LA    15,1(,15)
         USING CORE+8192,15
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
         BAL   11,CLEARDD          No DD statements yet
         MVI   JOBON,0
         MVI   LOGON,0
         MVI   LOGDIRTY,0
         MVI   LOGHAVE,0
         MVI   HALTING,0
         MVI   CONATTN,0
         XC    CURTERM,CURTERM
         MVC   LASTID,BLANKS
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
         BAL   11,LOGLOAD          Bring back the system log
         L     1,BOOTSID           Say which device we came from
         STSCH SCHIB
         BNZ   CONFAIL
         UNPK  HEXWORK(5),SCHIB+6(3)
         TR    HEXWORK(4),HEXTAB-240
         MVC   LOADDEV,HEXWORK
         LA    2,LOADMSG
         LA    3,LOADLEN
         BAL   10,TELLABS
         CLC   DSKSID,ZERO
         BE    NOVOLUME
         L     9,ALIST             LOGLOAD has read this
         CLC   0(8,9),LISTMARK
         BNE   NOVOLUME
         MVC   FNAME,BLANKS80
         MVC   FNAME(6),16(9)
         LA    2,VOLREADY-MSGS
         LA    3,L'VOLREADY
         BAL   11,ADDNAME
         BAL   10,TELLABS
NOVOLUME LA    2,HINT-MSGS
         LA    3,L'HINT
         BAL   10,TELL
         LA    2,HINT2-MSGS
         LA    3,L'HINT2
         BAL   10,TELL
         L     7,AUSERADM          If there are no users yet, say how
         BAL   14,USRFIRST-USERADM(,7)   to add one
         LA    1,TERMINIT-TERMADM  Find the 3270s and greet them
         BAL   14,TERMGO
         L     1,ANETLOAD          Bring in the network messages
         BALR  14,1
*
* ---------------------------------------------------------------------
*  The command loop: prompt, read, look up, run, repeat
*
*  A command gets R4 = address of whatever follows its name, and
*  R5 = the length of that, which may be zero. It returns to PROMPT.
* ---------------------------------------------------------------------
PROMPT   CLI   ENDHOOK,0           Is there a REXX program to go back
         BE    PROMPT2               to, or something to print?
         L     1,ASUBBACK
         BR    1
PROMPT2  CLI   JOBON,0             Is a job running?
         BNE   JOBHOOK             Yes: go back to it
         CLI   LOGON,2             Did writing the log go wrong?
         BE    LOGLOST
         CLI   LOGDIRTY,0          Anything new in the log?
         BNE   LOGWRITE
         CLI   HALTING,0
         BNE   HALTNOW
         CLC   CURTERM,ZERO
         BE    PROMPTC
         LA    1,TERMASK-TERMADM   Ask the 3270 for a command
         BAL   14,TERMGO
         B     IDLE
PROMPTC  LA    2,PROMPTCH
         LA    3,L'PROMPTCH
         BAL   10,PRINT
*
*  Nothing to do. Sleep until someone types, on whichever device, and
*  from then on work for that one.
*
IDLE     CLI   CONATTN,0
         BNE   IDLECON
         L     9,ATERMTAB
         LA    4,MAXTERM
         USING TERM,9
IDLENEXT CLI   TREADY,0            Has someone just connected?
         BNE   IDLEHI
         CLI   TATTN,0             Has someone pressed a key?
         BNE   IDLETERM
         LA    9,TERMLEN(,9)
         BCT   4,IDLENEXT
         DROP  9
         SR    0,0                 Is there anything to do about the
         L     1,ANETCALL            telephone line?
         BALR  14,1
         CLI   NETDID,0
         BNE   IDLE                Yes, and that took time: look again
         CLI   NETWAKE,0
         BE    IDLESLP
         SCKC  NETALARM            Wake up for it, too
         LCTL  0,0,CR0TIMER
         LPSW  IDLETPSW
IDLESLP  LPSW  IDLEPSW
IDLEWAKE SSM   DISABLED
         LCTL  0,0,CR0NONE
         B     IDLE
IDLEHI   ST    9,CURTERM
         LA    1,TERMHI-TERMADM
         BAL   14,TERMGO
         B     PROMPT
IDLETERM ST    9,CURTERM
         LA    1,TERMCMD-TERMADM
         BAL   14,TERMGO
         B     GOTLINE
IDLECON  XC    CURTERM,CURTERM
         BAL   10,READ             R3 = number of characters typed
GOTLINE  L     1,AUSRLINE         Log on, or note it in the log
         BALR  14,1
GOTTEXT  LA    4,INBUF             R4 moves along the line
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
LOOKUP2  L     6,ACOMMAND
         LA    7,NCOMMAND
TRYCMD   CLC   VERB,0(6)
         BE    RUNCMD
         LA    6,12(,6)
         BCT   7,TRYCMD
UNKNOWN  L     1,AEXPUNKN          Say so, or whom it is for
         BR    1
RUNCMD   L     1,AUSRCMD           Are they allowed to?
         BR    1
*
* ---------------------------------------------------------------------
*  SYSCORE: the commands
* ---------------------------------------------------------------------
*  HELP: list the commands
*
CMDHELP  LTR   5,5                 HELP LIST is the same as EXPLAIN LIST
         BZ    HELPALL
         L     6,AEXPLAIN
         BR    6
HELPALL  L     4,AHELP
         LA    5,NHELP
         CLC   CURTERM,ZERO        The last few are for the console
         BE    HELPNEXT
         LA    5,NHELPT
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
         LA    2,TIMEUP-MSGS
         LA    3,L'TIMEUP
         BAL   10,TELL
         B     PROMPT
WAITHELP LA    2,WAITUSE-MSGS
         LA    3,L'WAITUSE
         BAL   10,TELL
         B     PROMPT
*
*  MEMADM: MEM address length. Show memory, 16 bytes to a line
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
         L     1,AREADABL
         TR    MEMTEXT,0(1)        Show a dot for what cannot be printed
         LA    2,MEMOUT
         LA    3,MEMOUTL
         BAL   10,PRINT
         LA    9,16(,9)
         BCT   7,MEMLINE
         B     PROMPT
NOMEMORY LA    2,NOMEMMSG-MSGS
         LA    3,L'NOMEMMSG
         BAL   10,TELL
         B     PROMPT
MEMHELP  LA    2,MEMUSE-MSGS
         LA    3,L'MEMUSE
         BAL   10,TELL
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
READHELP LA    2,READUSE-MSGS
         LA    3,L'READUSE
         BAL   10,TELL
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
         LA    2,WROTE-MSGS
         LA    3,L'WROTE
         BAL   10,TELL
         B     PROMPT
MOVETEXT MVC   0(0,9),0(4)
WRITHELP LA    2,WRITEUSE-MSGS
         LA    3,L'WRITEUSE
         BAL   10,TELL
         B     PROMPT
*
*  INSTALL: copy the running system to the disk, and list it there as
*  PICO1.CORE
*
*  Before milestone 18, files could begin at block 104, or even 72. The
*  core needs blocks 72 to 129 now, so files there move out first.
*
CMDINST  BAL   11,NEEDDISK
INSTAGN  BAL   11,READLIST
         CLC   0(8,9),LISTMARK
         BNE   INSTPUT             No file list, so no files
         USING FILE,9
         LA    4,NFILES
INSTNEXT LA    9,FILELEN(,9)
         CLI   FILENAME,0
         BE    INSTSKIP
         CLI   FILETYPE,2
         BE    INSTSKIP
         CLC   FILESTRT,FIRSTBLK
         BNL   INSTSKIP
         MVC   HOLDINFO(8),FILEBYTS  Its true length, and when saved
         MVI   LOCFILE,X'06'
         MVI   FMOVE,X'42'
         BAL   11,FILEIO
         MVC   FNAME,FILENAME
         MVC   NEWTYPE,FILETYPE
         ST    9,OLDENTRY
         LH    7,FILEBLKS          Keep all its blocks
         SLL   7,9
         BAL   11,PUTFILE
         L     9,OLDENTRY
         MVC   FILEBYTS(8),HOLDINFO
         BAL   11,WRITLIST
         B     INSTAGN
INSTSKIP BCT   4,INSTNEXT
         DROP  9
INSTPUT  LA    2,INSTPGM
         BAL   10,DISKIO
         CLI   IODONE,1
         BNE   DISKERR
         BAL   11,READLIST
         CLC   0(8,9),LISTMARK
         BNE   INSTDONE            No file list, which is fine
         MVC   FNAME,CORENAME
         BAL   11,FINDFILE
         LTR   9,9
         BNZ   INSTLIST
         BAL   11,FINDFREE
         LTR   9,9
         BZ    INSTDONE
         USING FILE,9
INSTLIST MVC   FILENAME,FNAME
         MVC   FILESTRT,ONE        It follows the boot block
         MVI   FILETYPE,2
         LA    1,COREBLKS+1
         STH   1,FILEBLKS
         SLL   1,9
         ST    1,FILEBYTS
         STCK  WORK
         MVC   FILETIME,WORK
         DROP  9
         BAL   11,WRITLIST
INSTDONE LA    2,INSTMSG-MSGS
         LA    3,L'INSTMSG
         BAL   10,TELL
         B     PROMPT
*
*  Shared by the disk commands
*
NEEDDISK CLC   DSKSID,ZERO         Is there a disk?
         BNER  11
         LA    2,NODSKMSG-MSGS
         LA    3,L'NODSKMSG
         BAL   10,TELL
         B     PROMPT
NOBLOCK  LA    2,NOBLKMSG-MSGS
         LA    3,L'NOBLKMSG
         BAL   10,TELL
         B     PROMPT
SYSBLOCK LA    2,SYSBLMSG-MSGS
         LA    3,L'SYSBLMSG
         BAL   10,TELL
         B     PROMPT
FILEBLK  LA    2,FILBLMSG-MSGS
         LA    3,L'FILBLMSG
         BAL   10,TELL
         B     PROMPT
DISKERR  LA    2,DSKERMSG-MSGS
         LA    3,L'DSKERMSG
         BAL   10,TELL
         B     PROMPT
*
* ---------------------------------------------------------------------
*  DSETADM: the file commands
* ---------------------------------------------------------------------
*  FORMAT YES: start a new, empty file list
*
CMDFORM  BAL   11,NEEDDISK
         OC    0(4,4),BLANKS       Capitals
         CLC   0(4,4),YES
         BNE   FORMWARN            Make sure it is really wanted
         BAL   11,NEWLIST
         BAL   11,WRITLIST
         LA    2,FORMMSG-MSGS
         LA    3,L'FORMMSG
         B     SAYDONE
FORMWARN LA    2,WARNMSG-MSGS
         LA    3,L'WARNMSG
         BAL   10,TELL
         LA    2,WARNMSG2-MSGS
         LA    3,L'WARNMSG2
         B     SAYDONE
*
*  NEWLIST: make an empty file list, in memory
*     Out:  R9 = its address. Uses R2 to R5. Returns through R11.
*
NEWLIST  L     2,ALIST
         L     3,LISTSIZE
         SR    5,5                 Clear the whole list
         MVCL  2,4
         L     9,ALIST
         MVC   0(8,9),LISTMARK
         MVC   8(8,9),COWNER
         MVC   VOLUME,FIRSTVOL
         MVC   16(6,9),VOLUME      Its volume serial, as in MVS
         MVI   24(9),1             The names follow milestone 10
         BR    11
*
*  SHOW name: print a file
*
CMDSHOW  MVC   DEFTYPE,TTEXT
         BAL   11,OPENLIST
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
SHOWPROG LA    2,ISPROG-MSGS
         LA    3,L'ISPROG
         B     SAYDONE
*
*  DELETE name
*
CMDDEL   MVC   DEFTYPE,TTEXT
         BAL   11,OPENLIST
         BAL   11,NEEDNAME
         L     9,AUSRWRIT
         BALR  9,9
         BAL   11,FINDFILE
         LTR   9,9
         BZ    NOFILE
         CLI   FILETYPE-FILE(9),2
         BNL   SYSFILE
         XC    0(FILELEN,9),0(9)   Its blocks are now free too
         BAL   11,WRITLIST
         LA    2,DELMSG-MSGS
         LA    3,L'DELMSG
         B     SAYNAME
*
*  SAVE name: take lines from the operator until one is just a period
*
CMDSAVE  MVI   NEWTYPE,0
         MVC   DEFTYPE,TTEXT
         BAL   11,OPENLIST
         BAL   11,NEEDNAME
         CLI   NAMEPROG,0          PROG is only for programs
         BNE   SAVEPROG
         L     9,AUSRWRIT
         BALR  9,9
         BAL   11,FINDFILE
         ST    9,OLDENTRY          Zero if this is a new file
         LTR   9,9
         BNZ   SAVEOLD
         BAL   11,FINDFREE         Is there room in the list?
         LTR   9,9
         BZ    LISTFULL
         B     SAVEASK
SAVEOLD  LA    2,REPLMSG-MSGS
         LA    3,L'REPLMSG
         BAL   10,TELL
SAVEASK  LA    2,SAVEMSG-MSGS
         LA    3,L'SAVEMSG
         BAL   10,TELL
         L     2,AFILEBUF
         L     3,FILEMAX
         SR    5,5                 Clear the buffer
         MVCL  2,4
         L     6,AFILEBUF          R6 = where the next line goes
         SR    7,7                 R7 = bytes so far
SAVELINE CLC   CURTERM,ZERO        A 3270 shows its own prompt
         BNE   SAVEREAD
         LA    2,LINECH
         LA    3,L'LINECH
         BAL   10,PRINT
SAVEREAD BAL   10,READ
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
SAVEBIG  LA    2,BIGMSG-MSGS       Keep what we have so far
         LA    3,L'BIGMSG
         BAL   10,TELL
SAVEEND  LTR   7,7
         BZ    SAVENONE
SAVEFIT  BAL   11,PUTFILE          LOAD joins in here
         LA    2,SAVEDMSG-MSGS
         LA    3,L'SAVEDMSG
         B     SAYNAME
SAVEPROG LA    2,PROGMSG-MSGS
         LA    3,L'PROGMSG
         B     SAYDONE
*
*  PUTFILE: write a file, and its entry in the list
*     In:   FILEBUF, R7 = bytes, FNAME, NEWTYPE, and OLDENTRY = the
*           entry it replaces, or zero
*     Out:  it only returns if it worked. Returns through R11.
*     Uses: R1 to R6, R8 to R10, R14
*
*  Find a run of free blocks: start at the first one, and move past
*  each file that is in the way
*
PUTFILE  ST    11,PUTRET
         L     9,AUSRWRIT
         BALR  9,9
         L     9,OLDENTRY
         LTR   9,9
         BZ    PUTBLKS
         CLI   FILETYPE-FILE(9),2
         BNL   SYSFILE
PUTBLKS  DS    0H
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
         L     11,PUTRET
         BR    11
SAVENONE LA    2,NONEMSG-MSGS
         LA    3,L'NONEMSG
         B     SAYDONE
DISKFULL LA    2,FULLMSG-MSGS
         LA    3,L'FULLMSG
         B     SAYDONE
SYSFILE  LA    2,SYSFLMSG-MSGS
         LA    3,L'SYSFLMSG
         B     SAYDONE
LISTFULL LA    2,LFULLMSG-MSGS
         LA    3,L'LFULLMSG
         B     SAYDONE
NOFILE   LA    2,NOFILMSG-MSGS
         LA    3,L'NOFILMSG
*
*  SAYDONE: print message R2 of MSGS. R3 = its length.
*  SAYNAME: the same, with FNAME after it
*  SAYLINE: print a message that is at address R2. Each of the three
*           then ends the command.
*
SAYNAME  BAL   11,ADDNAME
SAYLINE  BAL   10,TELLABS
         B     PROMPT
SAYDONE  BAL   10,TELL
         B     PROMPT
*
*  ADDNAME: put FNAME after a message
*     In:   R2 = the message, as an offset in MSGS, R3 = its length
*     Out:  R2 and R3 = the new message. Uses R1. Returns through R11.
*
ADDNAME  A     2,AMSGS
         MVC   MSGLINE,BLANKS80
         BCTR  3,0
         EX    3,MOVEMSG
         LA    1,MSGLINE+2(3)      One blank, then the name
         MVC   0(44,1),FNAME
         LA    1,44(,1)
ADDTRIM  BCTR  1,0                 Back up over the blanks after it
         CLI   0(1),C' '
         BE    ADDTRIM
         LA    3,1(,1)
         LA    2,MSGLINE
         SR    3,2
         BR    11
MOVEMSG  MVC   MSGLINE(0),0(2)
*
* ---------------------------------------------------------------------
*  SYSCORE: programs
* ---------------------------------------------------------------------
*  LOAD name: read a program from the card reader and save it. If the
*  name does not end in PROG, the cards are lines of text instead.
*
CMDLOAD  MVI   NEWTYPE,1
         MVC   DEFTYPE,TPROG
         BAL   11,OPENLIST
         BAL   11,NEEDNAME
         L     9,AUSRWRIT
         BALR  9,9
         BAL   11,FINDFILE
         ST    9,OLDENTRY
         LTR   9,9
         BNZ   LOADRDR
         BAL   11,FINDFREE
         LTR   9,9
         BZ    LISTFULL
LOADRDR  CLI   NAMEPROG,0
         BNE   LOADPROG
         MVI   NEWTYPE,0
         BAL   11,TEXTDECK
         B     SAVEFIT
LOADPROG BAL   11,OPENRDR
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
NORDR    LA    2,NORDRMSG-MSGS
         LA    3,L'NORDRMSG
         B     SAYDONE
NOCARDS  LA    2,NOCRDMSG-MSGS
         LA    3,L'NOCRDMSG
         B     SAYDONE
NOTPROG  LA    2,NOPRGMSG-MSGS
         LA    3,L'NOPRGMSG
         B     SAYDONE
*
*  OPENRDR: find the card reader. Returns through R11.
*
OPENRDR  LH    3,RDRDEV
         BAL   10,FINDDEV
         LTR   1,1
         BZ    NORDR
         ST    1,RDRSID
         BR    11
*
*  TEXTDECK: read text cards into FILEBUF, up to the end of the deck
*     Out:  R7 = bytes. Does not return if there are no cards.
*     Uses: R1 to R6, R8, R10, R14. Returns through R11.
*
TEXTDECK ST    11,DECKRET
         BAL   11,OPENRDR
         L     2,AFILEBUF
         L     3,FILEMAX
         SR    5,5                 Clear the buffer
         MVCL  2,4
         L     8,AFILEBUF          R8 = where the next line goes
         SR    7,7                 R7 = bytes so far
DECKCARD L     6,ADISKBUF          Read each card here first
         BAL   11,READCARD
         BNE   DECKEND
         LA    4,80                R4 = columns left to look at
         SR    3,3                 R3 = the last one that is not blank
         SR    5,5                 R5 = this column
DECKCOL  LA    5,1(,5)
         CLI   0(6),C' '
         BE    DECKNEXT
         BH    DECKCHAR
         MVI   0(6),C' '           A tab, or worse: make it a blank
         B     DECKNEXT
DECKCHAR LR    3,5
DECKNEXT LA    6,1(,6)
         BCT   4,DECKCOL
         LA    7,1(3,7)
         C     7,FILEMAX
         BH    DECKBIG
         STC   3,0(,8)
         L     6,ADISKBUF
         EX    3,DECKMOVE          Moves one too many, which is harmless
         LA    8,1(3,8)
         B     DECKCARD
DECKMOVE MVC   1(0,8),0(6)
DECKEND  L     1,ADECKERR          It returns if this is just the end
         BALR  14,1
         L     11,DECKRET
         LTR   7,7
         BNZR  11
         B     NOCARDS
DECKBIG  LA    2,DBIGMSG-MSGS
         LA    3,L'DBIGMSG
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
CMDRUN   MVC   DEFTYPE,TPROG
         BAL   11,OPENLIST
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
         BNZ   RUNGOT
         CLC   PARTS,ONE           Did we fill in the owner?
         BNE   NOFILE
         MVC   HOLDOWN,OWNER       Then see if the system has one
         MVC   OWNER,SYSOWNER
         BAL   11,FULLNAME
         MVC   OWNER,HOLDOWN
         BAL   11,FINDFILE
         LTR   9,9
         BNZ   RUNGOT
         BAL   11,FULLNAME         No: complain about the first name
         B     NOFILE
         USING FILE,9
RUNGOT   CLI   FILETYPE,1
         BNE   NOTPROG2
         L     1,AJOBFND
         BALR  14,1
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
         MVI   STEPRES,2           How it ends, unless we hear better
         LCTL  0,0,CR0KEY
         SSM   KEYON
         SSM   DISABLED
RESUME   LCTL  0,0,CR0PROG
         L     9,CURTERM           Did its terminal ask us to stop it
         LTR   9,9                   while we were busy?
         BZ    RESUME2
         CLI   TATTN-TERM(9),0
         BNE   PROGKEY
RESUME2  LM    0,15,USERREGS       Hand over to the program
         LPSW  USERPSW
MOVEARGS MVC   ARGTEXT(0),0(4)
NOTPROG2 LA    2,ISTEXT-MSGS
         LA    3,L'ISTEXT
         B     SAYDONE
*
*  A key was pressed at the terminal of a program that is running, or it
*  is a second since the last one. USERREGS and USERPSW hold the program.
*
PROGKEY  LA    1,TERMSTOP-TERMADM
         B     PROGTERM
PROGTIME LA    1,TERMOPEN-TERMADM
PROGTERM BAL   14,TERMGO           R3 = 1 to stop the program
         LTR   3,3
         BNZ   EXTSTOP
         B     RESUME
*
* ---------------------------------------------------------------------
*  SYSCORE: the services. SVCINT comes here with R0 and R1 as the program set
*  them. Each service ends by going to RESUME.
* ---------------------------------------------------------------------
*  SVC 0: the program has finished. R15 = its return code.
*
SVCEND   LCTL  0,0,CR0NONE
         L     3,USERREGS+60
         N     3,CODEMASK          Codes are 0 to 4095
         ST    3,STEPCODE
         MVI   STEPRES,1
         CLI   JOBON,0             A job shows them all at its end
         BNE   PROMPT
         LTR   3,3
         BZ    PROMPT              Zero means all went well
         CVD   3,WORK
         MVC   RCNUM,DIGITS
         ED    RCNUM,WORK+4
         LA    2,RCMSG
         LA    3,RCMSGL
         B     SAYLINE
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
*  SVC 4: get the next line from a DD statement
*  SVC 5: put a line to one
*     R1 = an area: 8 bytes with the DD name, then up to 130 of text.
*     R0 = the length of the line, set by the program for SVC 5 and by
*     us for SVC 4. We set R15 to 0 if it worked, 4 if there are no
*     more lines, or 8 if it cannot be done, and then we have already
*     told the operator why.
*
         USING DD,9
SVCGET   LA    7,138
         BAL   11,CHKUSER
         ST    6,DDAREA
         BAL   11,FINDDD
         LTR   9,9
         BZ    DDNONE
         CLI   DDSTATE,1
         BE    GETLINE
         BH    DDWRONG             It is being written
         CLI   DDKIND,3
         BE    GETOPEN
         CLI   DDKIND,2
         BNE   DDWRONG
*
*  The first time, bring in the whole file
*
         ST    9,DDHERE
         MVC   FNAME,DDDSN
         BAL   11,OPENLIST
         BAL   11,FINDFILE
         LTR   9,9
         BZ    DDNOFILE
         USING FILE,9
         CLI   FILETYPE,0          Only text has lines
         BNE   DDNOTEXT
         MVI   LOCFILE,X'06'
         MVI   FMOVE,X'42'
         BAL   11,FILEIO
         L     7,FILEBYTS
         USING DD,9
         L     9,DDHERE
         LR    3,7
         LR    5,7
         L     2,DDBUF
         L     4,AFILEBUF
         ST    2,DDCUR
         AR    7,2
         ST    7,DDEND
         MVCL  2,4
GETOPEN  MVI   DDSTATE,1
GETLINE  L     3,DDCUR
         C     3,DDEND
         BNL   GETEND
         SR    5,5
         IC    5,0(,3)             R5 = the length of the line
         LA    1,1(5,3)
         ST    1,DDCUR
         L     6,DDAREA
         MVC   8(130,6),BLANKS80
         C     5,LINEMAX
         BNH   GETFITS
         L     5,LINEMAX
GETFITS  ST    5,USERREGS
         LTR   5,5
         BZ    DDGOOD
         BCTR  5,0
         EX    5,GETMOVE
DDGOOD   SR    1,1
DDRETURN ST    1,USERREGS+60
         B     RESUME
GETEND   XC    USERREGS(4),USERREGS
         LA    1,4
         B     DDRETURN
GETMOVE  MVC   8(0,6),1(3)
*
SVCPUT   LR    5,0
         LTR   5,5
         BNM   PUTLONG
         SR    5,5
PUTLONG  C     5,LINEMAX
         BNH   PUTAREA
         L     5,LINEMAX
PUTAREA  LA    7,8(,5)
         BAL   11,CHKUSER          R6 = the area
         BAL   11,FINDDD
         LTR   9,9
         BZ    PUTNODD
         CLI   DDSTATE,1
         BE    DDWRONG             It is being read
         CLI   DDKIND,1
         BE    PUTCON
         CLI   DDKIND,3
         BE    DDWRONG
         CLI   DDSTATE,2
         BE    PUTLINE
         L     1,AJOBOPEN          The first time, find the place
         BALR  14,1
         MVI   DDSTATE,2
PUTLINE  L     3,DDCUR
         LA    1,1(5,3)
         LR    2,1
         S     2,DDBUF
         C     2,FILEMAX
         BH    PUTFULL
         ST    1,DDCUR
         STC   5,0(,3)
         LTR   5,5
         BZ    DDGOOD
         BCTR  5,0
         EX    5,PUTMOVE
         B     DDGOOD
PUTMOVE  MVC   1(0,3),8(6)
PUTNODD  CLC   0(8,6),TSYSOUT      SYSOUT needs no DD statement
         BNE   DDNONE
PUTCON   LA    2,8(,6)
         LTR   3,5
         BP    PUTCON2
         LA    2,BLANKS
         LA    3,1
PUTCON2  BAL   10,PRINT
         B     DDGOOD
*
DDNONE   LA    2,NODDMSG-MSGS
         LA    3,L'NODDMSG
         B     DDTELL
DDWRONG  LA    2,DDUSEMSG-MSGS
         LA    3,L'DDUSEMSG
         B     DDTELL
PUTFULL  CLI   DDKIND,4            Paper does not run out: print this
         BNE   PUTFULL2              much, and start again
         L     1,APRTFLSH
         BALR  14,1
         MVC   DDCUR,DDBUF
         B     PUTLINE
PUTFULL2 LA    2,DDBIGMSG-MSGS
         LA    3,L'DDBIGMSG
DDTELL   MVC   FNAME,BLANKS80      Say which one
         MVC   FNAME(8),0(6)
         OC    FNAME,BLANKS80
         CLI   FNAME,C' '
         BNE   DDTELL2
         MVI   FNAME,C'?'          It is all blank
         B     DDTELL2
DDNOTEXT LA    2,ISPROG-MSGS
         LA    3,L'ISPROG
         B     DDTELL2
DDNOFILE LA    2,NOFILMSG-MSGS
         LA    3,L'NOFILMSG
DDTELL2  BAL   11,ADDNAME
         BAL   10,TELLABS
         LA    1,8
         B     DDRETURN
*
*  FINDDD: find the DD statement whose name is at R6
*     Out:  R9 = its entry, or zero. Uses R4. Returns through R11.
*
FINDDD   L     9,ADDTAB
         LA    4,MAXDD
FINDDD1  CLI   DDKIND,0
         BE    FINDDD2
         CLC   DDNAME,0(6)
         BER   11
FINDDD2  LA    9,DDLEN(,9)
         BCT   4,FINDDD1
         SR    9,9
         BR    11
*
*  CLEARDD: forget all the DD statements
*     Uses: R1, R4, R9. Returns through R11.
*
CLEARDD  L     9,ADDTAB
         LA    4,MAXDD
         L     1,ADDBUFS           Each one has its own buffer
CLEARDD1 XC    0(DDLEN,9),0(9)
         ST    1,DDBUF
         A     1,FILEMAX
         LA    9,DDLEN(,9)
         BCT   4,CLEARDD1
         BR    11
         DROP  9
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
*  PJL: jobs
* ---------------------------------------------------------------------
*  SUBMIT name: run the job in a file. On the console, without a name,
*  it is the job in the card reader.
*
CMDSUB   MVC   DEFTYPE,TJOB
         BAL   11,OPENLIST
         BAL   11,GETNAME
         L     1,AJOBOPT           CHECK or EXPLAIN after the name?
         BALR  14,1
         LTR   8,8
         BZ    SUBCARDS
         BM    SUBBAD
         L     1,AJOBFILE          Theirs, or else one of PICO1
         BALR  14,1
         USING FILE,9
         CLI   FILETYPE,0
         BNE   SHOWPROG
         MVI   LOCFILE,X'06'
         MVI   FMOVE,X'42'
         BAL   11,FILEIO
         L     7,FILEBYTS
         DROP  9
         B     SUBCOPY
SUBNAME  LA    2,NAMEMSG-MSGS
         LA    3,L'NAMEMSG
         B     SAYDONE
SUBBAD   LA    2,NAMEBAD-MSGS
         LA    3,L'NAMEBAD
         B     SAYDONE
SUBCARDS CLC   CURTERM,ZERO        Only the console reads the cards
         BNE   SUBNAME
         BAL   11,TEXTDECK
SUBCOPY  L     2,AJOBBUF           Keep the job in a place of its own
         L     4,AFILEBUF
         LR    3,7
         LR    5,7
         AR    7,2
         ST    7,JOBEND
         MVCL  2,4
         MVI   JOBPASS,1
*
*  Start a pass through the job
*
JOBSTART MVC   JOBCUR,AJOBBUF
         XC    JOBLINE,JOBLINE
         XC    STEPNUM,STEPNUM
         MVI   SEENJOB,0
         MVI   JOBBAD,0
         MVI   STEPSET,0
*
*  Take the next statement. The // in front of it may be left out.
*
JOBLOOP  MVC   HEREPTR,JOBCUR      In case we must come back to it
         MVC   HERELINE,JOBLINE
         BAL   11,JOBCARD
         LTR   3,3
         BM    JOBOVER
         C     3,EIGHTY
         BH    JLONG
         CLC   JCAPS,BLANKS80      An empty line
         BE    JOBLOOP
         CLC   JCAPS(2),INSTREND   A stray end of data
         BE    JOBLOOP
         LA    4,JCAPS             R4 moves along the statement
         CLC   JCAPS(2),SLASHES
         BNE   JOBWORDS
         CLC   JCAPS+2(78),BLANKS80
         BE    JOBNULL             Just // ends the job
         LA    4,2(,4)
JOBWORDS CLI   0(4),C'*'           A comment
         BE    JOBLOOP
*
*  A name if there is one, then JOB, EXEC or DD
*
         MVC   JNAME,BLANKS
         SR    5,5                 R5 = the length of the name
         CLI   0(4),C' '
         BE    JOBUNNMD
         BAL   11,GETWORD
         MVC   JNAME,JWORD
         LR    5,8
         ST    4,JOBHOLD
         BAL   11,WHICHOP
         LR    6,7                 The first word may be the operation
         BAL   11,GETWORD
         BAL   11,WHICHOP
         LTR   7,7
         BNZ   JOBHAVE
         LTR   7,6
         BZ    JBADOP
         L     4,JOBHOLD           It is, so there is no name
         MVC   JNAME,BLANKS
         SR    5,5
         B     JOBHAVE
JOBUNNMD BAL   11,GETWORD
         BAL   11,WHICHOP
         LTR   7,7
         BZ    JBADOP
JOBHAVE  C     5,EIGHT
         BH    JBADNAME
         LA    1,JCAPS+80          Move on to the operands
JOBSKIP  CR    4,1
         BNL   JOBOPS
         CLI   0(4),C' '
         BNE   JOBOPS
         LA    4,1(,4)
         B     JOBSKIP
JOBOPS   C     7,TWO
         BE    JOBEXEC
         BH    JOBDD
*
*  JOB. Anything after it is ignored.
*
         CLI   SEENJOB,0
         BNE   JTWOJOBS
         CLI   JNAME,C' '
         BE    JNONAME
         MVI   SEENJOB,1
         MVC   JOBNAME,JNAME
         B     JOBLOOP
*
*  EXEC PGM=name,PARM='text'
*
JOBEXEC  CLI   SEENJOB,0
         BE    JNOJOB
         CLI   STEPSET,0           Is there a step waiting to run?
         BE    JOBEXEC1
         CLI   JOBPASS,1
         BE    JOBEXEC1
         MVC   JOBCUR,HEREPTR      Yes. Run it, then come back here.
         MVC   JOBLINE,HERELINE
         B     STEPRUN
JOBEXEC1 L     1,STEPNUM
         LA    1,1(,1)
         ST    1,STEPNUM
         C     1,STEPMAX
         BH    JMANYST
         LR    5,4                 CLEARDD uses R4
         BAL   11,CLEARDD
         LR    4,5
         MVI   STEPCMD,0
         MVI   STEPWHEN,0
         MVC   STEPPGM,BLANKS
         MVC   PARMTEXT,BLANKS80
         XC    PARMLEN,PARMLEN
         LA    2,JCAPS+80          R2 = the end of the line
EXECOPS  CLC   0(4,4),KPGM
         BE    EXECPGM
         CLC   0(5,4),KPARM
         BNE   EXECMORE
         CLI   STEPCMD,0
         BNE   JBADOPER
         LA    4,5(,4)
PARMGET  LA    1,PARMTEXT          R1 = where the next character goes
         SR    8,8                 R8 = how many so far
         CLI   0(4),C''''
         BNE   PARMWORD
PARMNEXT LA    4,1(,4)             Everything up to the next quote
         CR    4,2
         BNL   JNOQUOTE
         CLI   0(4),C''''
         BE    PARMQEND
         MVC   0(1,1),JTEXT-JCAPS(4)    As typed, not in capitals
         LA    1,1(,1)
         LA    8,1(,8)
         B     PARMNEXT
PARMQEND LA    4,1(,4)
         B     PARMDONE
PARMWORD CLI   0(4),C' '           Without quotes, up to a comma or
         BE    PARMDONE              blank
         CLI   0(4),C','
         BE    PARMDONE
         MVC   0(1,1),JTEXT-JCAPS(4)
         LA    1,1(,1)
         LA    8,1(,8)
         LA    4,1(,4)
         B     PARMWORD
PARMDONE ST    8,PARMLEN
         B     EXECNEXT
EXECMORE L     1,AJOBEXTR          WHEN= and CMD=
         BR    1
EXECPGM  CLI   STEPCMD,0
         BNE   JBADOPER
         LA    4,4(,4)
         MVC   STEPPGM,BLANKS
         LA    1,STEPPGM
         SR    8,8
PGMCHAR  CLI   0(4),C' '
         BE    PGMOVER
         CLI   0(4),C','
         BE    PGMOVER
         LA    8,1(,8)
         C     8,EIGHT
         BH    JBADPGM
         LR    3,4
         LR    5,1
         BAL   14,GOODCHAR
         BNE   JBADPGM
         LR    1,5
         MVC   0(1,1),0(4)
         LA    1,1(,1)
         LA    4,1(,4)
         B     PGMCHAR
PGMOVER  LTR   8,8
         BZ    JBADPGM
EXECNEXT CLI   0(4),C' '
         BE    EXECDONE
         CLI   0(4),C','
         BNE   JBADOPER
         LA    4,1(,4)
         B     EXECOPS
EXECDONE CLI   STEPPGM,C' '
         BE    JBADPGM
         MVI   STEPSET,1
         BAL   11,FINDSTEP2
         USING STEP,9
         CLI   JOBPASS,1
         BNE   JOBLOOP
         XC    0(STEPLEN,9),0(9)   Until it runs, the log says Skipped
         MVC   SPGM,STEPPGM
         MVC   SCMD,STEPCMD
         MVC   SNAME,JNAME
         CLI   JNAME,C' '
         BNE   JOBLOOP
         MVC   SNAME(4),KSTEP      No name: call it STEP and a number
         L     1,STEPNUM
         CVD   1,WORK
         UNPK  SNAME+4(2),WORK
         OI    SNAME+5,C'0'
         DROP  9
         B     JOBLOOP
*
*  DD DSN=name, or DD SYSOUT=* (or A), or DD * with lines of data after it
*
JOBDD    CLI   STEPSET,0
         BE    JNOSTEP
         CLI   JNAME,C' '
         BE    JNONAME
         LR    5,4
         LA    6,JNAME
         BAL   11,FINDDD
         LTR   9,9
         BNZ   JTWODDS
         L     9,ADDTAB
         LA    4,MAXDD
         USING DD,9
DDSLOT   CLI   DDKIND,0
         BE    DDFREE
         LA    9,DDLEN(,9)
         BCT   4,DDSLOT
         B     JMANYDDS
DDFREE   LR    4,5
         MVC   DDNAME,JNAME
         CLC   0(2,4),KSTAR
         BE    DDINSTR
         CLC   0(4,4),KDSN
         BE    DDFILE
         CLC   0(7,4),KSYSOUT      SYSOUT= and anything
         BE    DDCLASS
         CLC   0(7,4),TSYSOUT      or just SYSOUT
         BNE   JBADOPER
DDSYSOUT MVI   DDKIND,1
         B     JOBLOOP
DDCLASS  CLI   7(4),C'A'           SYSOUT=A means the printer
         BNE   DDSYSOUT
         L     1,APRTADM
         BALR  14,1
         LTR   3,3
         BZ    JNOPRT
         MVI   DDKIND,4
         B     JOBLOOP
DDFILE   LA    4,4(,4)
         L     1,AJOBDSN           R5 = its length
         BALR  14,1
         MVC   DEFTYPE,TTEXT
         BAL   11,GETNAME
         LTR   8,8
         BNP   JBADDSN
         CLI   NAMEPROG,0
         BNE   JPROGDSN
         L     1,AUSRDD            Is it theirs, or the system's?
         BALR  14,1
         LTR   3,3
         BZ    JNOTYOUR
         MVC   DDDSN,FNAME
         MVI   DDKIND,2
         B     JOBLOOP
DDINSTR  MVI   DDKIND,3
         MVC   DDCUR,JOBCUR
DDDATA   MVC   DDEND,JOBCUR        Step over the data
         MVC   HERELINE,JOBLINE
         BAL   11,JOBCARD
         LTR   3,3
         BM    JOBLOOP
         CLC   JCAPS(2),INSTREND   A /* ends it
         BE    JOBLOOP
         CLC   JCAPS(2),SLASHES    and so does the next statement
         BNE   DDDATA
         MVC   JOBCUR,DDEND
         MVC   JOBLINE,HERELINE
         B     JOBLOOP
         DROP  9
*
*  The end of a pass
*
JOBNULL  MVC   JOBCUR,JOBEND
JOBOVER  CLI   SEENJOB,0
         BE    JNOJOB
         CLI   STEPNUM+3,0
         BE    JEMPTY
         CLI   JOBPASS,1
         BNE   JOBOVER2
         MVC   STEPSALL,STEPNUM    For the log
         L     1,AJOBGO            This may be all we have to do
         BALR  14,1
         MVI   JOBPASS,2           It is all correct, so run it
         LA    2,TSTARTED
         BAL   11,JOBTIME
         B     JOBSTART
JOBOVER2 CLI   STEPSET,0           Run the last step
         BNE   STEPRUN
         B     JOBEXIT
*
*  Run a step
*
STEPRUN  MVI   STEPSET,0
         BAL   11,FINDSTEP2
         L     1,AJOBSTEP          It returns only if the step may run
         BALR  14,1
         USING STEP,9
         MVC   STEPMSGN,SNAME
         MVC   STEPMSGP,SPGM
         DROP  9
         LA    2,STEPMSG
         LA    3,STEPMSGL
         BAL   10,TELLABS
         MVI   JOBON,1             From here on, PROMPT leads to JOBHOOK
         MVI   STEPRES,4           How it ends, unless we hear better
         XC    STEPCODE,STEPCODE
         L     1,AJOBRUN           If it is a command, go and do it
         BALR  14,1
         BAL   11,OPENLIST
         MVC   DEFTYPE,TPROG
         LA    4,STEPPGM
         LA    5,8
         BAL   11,GETNAME
         MVC   ARGTEXT,PARMTEXT
         L     5,PARMLEN
         B     RUNFIND             The rest is just like RUN
*
*  The step has ended, in one way or another. If the program finished
*  by itself, save the files that it wrote.
*
JOBHOOK  LCTL  0,0,CR0NONE
         CLI   JOBON,1
         BNE   STEPBAD             We were already here: a save failed
         MVI   JOBON,2
         L     1,AJOBDONE
         BALR  14,1
         CLI   STEPRES,1
         BNE   STEPPRT
         L     9,ADDTAB
         LA    4,MAXDD
         USING DD,9
STEPSAVE STM   4,9,SAVEREGS
         CLI   DDKIND,2
         BNE   STEPNEXT
         CLI   DDSTATE,2
         BNE   STEPNEXT
         MVC   FNAME,DDDSN
         MVI   NEWTYPE,0
         L     4,DDBUF
         L     5,DDCUR
         SR    5,4                 Bytes written. The pad byte is zero.
         LR    7,5
         L     2,AFILEBUF
         L     3,FILEMAX
         MVCL  2,4
         BAL   11,OPENLIST
         BAL   11,FINDFILE
         ST    9,OLDENTRY
         LTR   9,9
         BNZ   STEPPUT
         BAL   11,FINDFREE
         LTR   9,9
         BZ    LISTFULL
STEPPUT  BAL   11,PUTFILE
         LA    2,SAVEDMSG-MSGS
         LA    3,L'SAVEDMSG
         BAL   11,ADDNAME
         BAL   10,TELLABS
STEPNEXT LM    4,9,SAVEREGS
         LA    9,DDLEN(,9)
         BCT   4,STEPSAVE
         DROP  9
         B     STEPPRT
STEPBAD  MVI   STEPRES,5
STEPPRT  L     1,APRTSTEP          Print what is for the printer
         BALR  14,1
*
*  Note the result. If it is a bad one, only steps with WHEN=FAILED or
*  WHEN=ALWAYS will run.
*
STEPNOTE MVI   JOBON,0
         BAL   11,FINDSTEP2
         USING STEP,9
         MVC   SRESULT,STEPRES
         MVC   SCODE,STEPCODE
         DROP  9
         L     1,AJOBRES
         BALR  14,1
         CLI   STEPRES,3           Did the operator stop it?
         BE    JOBEXIT
         CLI   STEPRES,1
         BNE   STEPNOTG
         CLC   STEPCODE,EIGHT
         BL    JOBLOOP
STEPNOTG MVI   JOBBAD,1            From now on, WHEN= matters
         B     JOBLOOP
*
*  The end of the job: print the log
*
JOBEXIT  BAL   11,CLEARDD
         L     1,AJOBLAST
         BALR  14,1
         LA    2,TENDED
         BAL   11,JOBTIME
         L     9,ASTEPTAB
         L     4,STEPSALL
         USING STEP,9
LOGNEXT  MVC   LOGNAME,SNAME
         MVC   LOGPGM,SPGM
         SR    1,1
         IC    1,SRESULT
         MH    1,RESSIZE
         LA    1,RESULTS(1)
         MVC   LOGID,0(1)
         MVC   LOGTEXT,4(1)
         LA    3,LOGLEN
         CLI   SRESULT,1
         BNE   LOGPRINT
         L     1,SCODE
         CVD   1,WORK
         MVC   LOGTEXT+11(6),FOURDIGS
         ED    LOGTEXT+11(6),WORK+5
         L     1,SCODE             The code gives the severity: I below
         MVI   LOGID+3,C'I'          4, W from 4, E from 8, S from 12
         C     1,FOUR
         BL    LOGPRINT
         MVI   LOGID+3,C'W'
         C     1,EIGHT
         BL    LOGPRINT
         MVI   LOGID+3,C'E'
         C     1,TWELVE
         BL    LOGPRINT
         MVI   LOGID+3,C'S'
LOGPRINT LA    2,LOGLINE
         BAL   10,TELLABS
         LA    9,STEPLEN(,9)
         BCT   4,LOGNEXT
         DROP  9
         B     PROMPT
*
*  JOBTIME: say that the job started or ended. R2 = which word.
*     Returns through R11
*
JOBTIME  MVC   JOBMSGW,0(2)
         MVC   JOBMSGI,9(2)
         MVC   JOBMSGN,JOBNAME
         ST    11,JOBRET
         STCK  WORK
         BAL   11,FMTTIME
         MVC   JOBMSGT,TYEAR
         LA    2,JOBMSG
         LA    3,JOBMSGL
         BAL   10,TELLABS
         L     11,JOBRET
         BR    11
*
*  FINDSTEP2: R9 = the log entry of step number STEPNUM. Uses R1.
*
FINDSTEP2 DS   0H
         L     1,STEPNUM
         BCTR  1,0
         MH    1,STEPSIZE
         L     9,ASTEPTAB
         AR    9,1
         BR    11
*
*  JOBCARD: take the next line of the job
*     Out:  JTEXT, and JCAPS in capitals; R3 = its length, or -1 at the
*           end of the job. Uses R1, R6. Returns through R11.
*
JOBCARD  L     3,MINUSONE
         L     6,JOBCUR
         C     6,JOBEND
         BNLR  11
         SR    3,3
         IC    3,0(,6)
         LA    1,1(3,6)
         ST    1,JOBCUR
         L     1,JOBLINE
         LA    1,1(,1)
         ST    1,JOBLINE
         MVC   JTEXT,BLANKS80
         LTR   1,3
         BZ    JOBCAPS
         C     1,EIGHTY            More will not fit; JOBLOOP objects
         BNH   JOBFITS
         L     1,EIGHTY
JOBFITS  BCTR  1,0
         EX    1,JOBMOVE
JOBCAPS  MVC   JCAPS,JTEXT
         OC    JCAPS,BLANKS80      Blanks are 40, which makes capitals
         BR    11
JOBMOVE  MVC   JTEXT(0),1(6)
*
*  GETWORD: copy the next word at R4 to JWORD
*     Out:  R8 = its length, which may be more than 8; R4 = just past
*           it. Uses R1, R2. Returns through R11.
*
GETWORD  MVC   JWORD,BLANKS
         LA    1,JWORD
         LA    2,JCAPS+80
         SR    8,8
WORDSKIP CR    4,2
         BNLR  11
         CLI   0(4),C' '
         BNE   WORDCHAR
         LA    4,1(,4)
         B     WORDSKIP
WORDCHAR LA    8,1(,8)
         C     8,EIGHT
         BH    WORDLONG
         MVC   0(1,1),0(4)
         LA    1,1(,1)
WORDLONG LA    4,1(,4)
         CLI   0(4),C' '
         BNE   WORDCHAR
         BR    11
*
*  WHICHOP: is JWORD an operation?
*     Out:  R7 = 1 for JOB, 2 for EXEC, 3 for DD, or zero
*     Returns through R11
*
WHICHOP  LA    7,1
         CLC   JWORD,TJOB
         BER   11
         LA    7,2
         CLC   JWORD,TEXEC
         BER   11
         LA    7,3
         CLC   JWORD,TDD
         BER   11
         SR    7,7
         BR    11
*
*  What can be wrong with a job. Only pass 1 can find any of these.
*
JBADOP   LA    2,MBADOP-JERRS
         B     JOBWRONG
JBADNAME LA    2,MBADNAME-JERRS
         B     JOBWRONG
JNONAME  LA    2,MNONAME-JERRS
         B     JOBWRONG
JTWOJOBS LA    2,MTWOJOBS-JERRS
         B     JOBWRONG
JNOJOB   LA    2,MNOJOB-JERRS
         B     JOBWRONG
JNOSTEP  LA    2,MNOSTEP-JERRS
         B     JOBWRONG
JEMPTY   LA    2,MEMPTY-JERRS
         B     JOBWRONG
JMANYST  LA    2,MMANYST-JERRS
         B     JOBWRONG
JMANYDDS LA    2,MMANYDDS-JERRS
         B     JOBWRONG
JTWODDS  LA    2,MTWODDS-JERRS
         B     JOBWRONG
JNOTYOUR LA    2,MNOTYOUR-JERRS
         B     JOBWRONG
JNOPRT   LA    2,MNOPRT-JERRS
         B     JOBWRONG
JBADOPER LA    2,MBADOPER-JERRS
         B     JOBWRONG
JBADPGM  LA    2,MBADPGM-JERRS
         B     JOBWRONG
JNOQUOTE LA    2,MNOQUOTE-JERRS
         B     JOBWRONG
JBADDSN  LA    2,MBADDSN-JERRS
         B     JOBWRONG
JPROGDSN LA    2,MPROGDSN-JERRS
         B     JOBWRONG
JLONG    LA    2,MLONG-JERRS
JOBWRONG A     2,AJERRS
         MVC   JERRNUM,0(2)
         MVC   JERRTEXT,3(2)
         BAL   11,CLEARDD
         L     1,JOBLINE
         CVD   1,WORK
         MVC   JERRLINE,FOURDIGS
         ED    JERRLINE,WORK+5
         LA    2,JERRMSG
         LA    3,JERRLEN
         BAL   10,TELLABS
         LA    2,NOTRUN-MSGS
         LA    3,L'NOTRUN
         B     SAYDONE
*
* ---------------------------------------------------------------------
*  DSETADM: subroutines for files. All return through R11.
* ---------------------------------------------------------------------
*  OPENLIST: read the file list, and make sure there is one
*     Out:  R9 = its address, OWNER = whose files we use
*
OPENLIST ST    11,OPENRET
         BAL   11,NEEDDISK
         BAL   11,READLIST
         L     11,OPENRET
         L     1,AUSROWN           Set OWNER
         BALR  14,1
         MVC   VOLUME,16(9)
         CLC   0(8,9),LISTMARK
         BER   11
         MVC   OWNER,FIRSTOWN
         LA    2,NOLSTMSG-MSGS
         LA    3,L'NOLSTMSG
         B     SAYDONE
*
*  READLIST and WRITLIST: read or write the file list
*     Out:  R9 = its address. Uses R1, R2, R10, R14.
*
READLIST ST    11,LISTRET
         MVI   LOCLIST,X'06'
         MVI   LMOVE,X'42'
         BAL   11,LISTIO
         L     11,LISTRET
         CLC   0(8,9),LISTMARK
         BNE   READOLD
         CLI   24(9),0             From milestone 9?
         BNER  11
         B     CONVSYS
READOLD  LA    1,2048(,9)          Up to milestone 8 the list began
         LA    1,2048(,1)            4096 bytes further on
         CLC   0(8,1),OLDMARK
         BE    CONVERT
         BR    11
WRITLIST MVI   LOCLIST,X'01'
         MVI   LMOVE,X'41'
LISTIO   LA    2,LISTPGM
         BAL   10,DISKIO
         CLI   IODONE,1
         BNE   DISKERR
         L     9,ALIST
         BR    11
*
*  CONVERT: READLIST comes here if the list is an old one, whose names
*  have no parts. NOTES becomes DAVE.NOTES.TEXT, and a program called
*  HELLO becomes DAVE.HELLO.PROG. The files themselves do not move.
*
CONVERT  STM   0,15,CONVREGS
         LR    4,1                 Move the old list out of the way
         LA    5,2048
         AR    5,5
         LR    3,5
         L     2,ADDBUFS
         MVCL  2,4
         MVC   OWNER,FIRSTOWN
         BAL   11,NEWLIST
         L     7,ADDBUFS
         USING OLDFILE,7
         USING FILE,9
         LA    8,NFILES
CONVFILE LA    7,OLDLEN(,7)
         LA    9,FILELEN(,9)
         CLI   OLDNAME,0
         BE    CONVNEXT
         MVC   FILESTRT,OLDSTRT
         MVC   FILETYPE,OLDTYPE
         MVC   FILEBLKS,OLDBLKS
         MVC   FILEBYTS,OLDBYTS
         MVC   FILETIME,OLDTIME
         MVC   FILENAME,BLANKS80
         LA    1,FILENAME
         LA    3,OWNER
         BAL   14,ADDPART
         LR    2,1                 R2 = where the next one goes
         LA    3,OLDNAME           R3 = the next old character
         LA    5,16
         SR    6,6                 R6 = characters in this part
CONVCHAR CLI   0(3),C' '
         BE    CONVTYPE
         CLI   0(3),C'.'
         BE    CONVPART
         C     6,EIGHT             Split a long name into parts
         BL    CONVFITS
         SR    6,6
CONVFITS LTR   6,6
         BNZ   CONVCOPY
         MVI   0(2),C'.'           Each part starts with a period
         LA    2,1(,2)
CONVCOPY LA    6,1(,6)
         MVC   0(1,2),0(3)
         BAL   14,GOODCHAR
         BE    CONVOK
         MVI   0(2),C'-'           Names cannot have this character now
CONVOK   LA    2,1(,2)
         B     CONVSTEP
CONVPART SR    6,6
CONVSTEP LA    3,1(,3)
         BCT   5,CONVCHAR
CONVTYPE MVI   0(2),C'.'
         LA    1,1(,2)
         LA    3,TTEXT
         CLI   FILETYPE,0
         BE    CONVLAST
         LA    3,TPROG
CONVLAST BAL   14,ADDPART
CONVNEXT BCT   8,CONVFILE
         DROP  7,9
         BAL   11,WRITLIST
         LA    2,CONVMSG-MSGS
         LA    3,L'CONVMSG
         BAL   10,TELL
         LM    0,15,CONVREGS
         BR    11
*
*  CONVSYS: READLIST comes here if the disk is from milestone 9. The
*  owner SYS becomes PICO1, and the volume gets its new name.
*
CONVSYS  STM   0,15,CONVREGS
         MVC   VOLUME,FIRSTVOL
         MVC   16(6,9),VOLUME
         MVI   24(9),1
         USING FILE,9
         LA    8,NFILES
CONVSYS1 LA    9,FILELEN(,9)
         CLC   FILENAME(4),OLDSYS
         BNE   CONVSYS2
         MVC   NAMEWORK(40),FILENAME+4
         MVC   FILENAME(6),PICO1DOT
         MVC   FILENAME+6(38),NAMEWORK
CONVSYS2 BCT   8,CONVSYS1
         DROP  9
         BAL   11,WRITLIST
         LA    2,CONV2MSG-MSGS
         LA    3,L'CONV2MSG
         BAL   10,TELL
         LM    0,15,CONVREGS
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
FINDFILE L     9,AUSRREAD          It only comes back if they may
         BALR  9,9
FINDFIL0 L     9,ALIST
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
*  GETNAME:  work out the full name of the file on the command line
*
*     One part      NOTES            we add the owner and the type
*     Two parts     NOTES.JOB        we add the owner
*     Three or more DAVE.NOTES.JOB   used just as it is
*
*  A name of two parts that begins with PICO1 is used as it is too:
*  PICO1.LOG and PICO1.CORE belong to the system.
*
*     In:   R4 = where to look, R5 = characters left, DEFTYPE = the
*           type to add
*     Out:  FNAME = the full name; NAMEWORK = the name as typed, in
*           capitals; PARTS = how many parts that had; NAMEPROG = 1 if
*           the full name ends in PROG; R8 = the length typed, zero if
*           there was no name, or -1 if it was not a valid one; R4 and
*           R5 have moved past it
*     Uses: R1, R2, R3, R6, R14. Returns through R11.
*
NEEDNAME ST    11,OPENRET
         BAL   11,GETNAME
         L     11,OPENRET
         LTR   8,8
         BPR   11
         LA    2,NAMEBAD-MSGS
         LA    3,L'NAMEBAD
         BM    SAYDONE
         LA    2,NAMEMSG-MSGS
         LA    3,L'NAMEMSG
         B     SAYDONE
GETNAME  MVC   NAMEWORK,BLANKS80
         LA    6,NAMEWORK          R6 = where the next one goes
         SR    8,8                 R8 = characters so far
NAMESKIP LTR   5,5
         BNPR  11                  End of the line
         CLI   0(4),C' '
         BNE   NAMEPART
         LA    4,1(,4)
         BCTR  5,0
         B     NAMESKIP
NAMEPART MVC   PARTS,ONE
         SR    2,2                 R2 = characters in this part
NAMECHAR LA    8,1(,8)
         C     8,NAMEMAX
         BH    NAMEWRNG
         MVC   0(1,6),0(4)
         OI    0(6),X'40'          Make it a capital
         CLI   0(6),C'.'
         BE    NAMEDOT
         LA    2,1(,2)
         C     2,EIGHT
         BH    NAMEWRNG
         LR    3,6
         BAL   14,GOODCHAR
         BNE   NAMEWRNG
         B     NAMESTEP
NAMEDOT  LTR   2,2                 A part cannot be empty
         BZ    NAMEWRNG
         SR    2,2
         L     1,PARTS
         LA    1,1(,1)
         ST    1,PARTS
NAMESTEP LA    6,1(,6)
         LA    4,1(,4)
         BCTR  5,0
         LTR   5,5
         BNP   NAMEOVER
         CLI   0(4),C' '
         BNE   NAMECHAR
NAMEOVER LTR   2,2
         BNZ   FULLNAME
NAMEWRNG L     8,MINUSONE
         BR    11
*
*  FULLNAME: make FNAME from OWNER, NAMEWORK, DEFTYPE and PARTS
*     Uses: R1, R2, R3, R14. Returns through R11.
*
FULLNAME MVC   FNAME(52),BLANKS80
         LA    1,FNAME             R1 = where the next part goes
         L     2,PARTS
         C     2,TWO
         BH    FULLTYPD
         BL    FULLOWN
         CLC   NAMEWORK(6),PICO1DOT
         BE    FULLASIS
FULLOWN  LA    3,OWNER
         BAL   14,ADDPART
         MVI   0(1),C'.'
         LA    1,1(,1)
FULLTYPD MVC   0(26,1),NAMEWORK    With an owner, it cannot be longer
         BNH   FULLEND
FULLASIS MVC   FNAME,NAMEWORK
FULLEND  LA    1,FNAME+44
FULLBACK BCTR  1,0                 Find the last character
         CLI   0(1),C' '
         BE    FULLBACK
         LA    1,1(,1)
         C     2,ONE
         BNE   FULLLAST
         MVI   0(1),C'.'
         LA    1,1(,1)
         LA    3,DEFTYPE
         BAL   14,ADDPART
FULLLAST BCTR  1,0                 Then the last period
         CLI   0(1),C'.'
         BNE   FULLLAST
         MVI   NAMEPROG,0
         CLC   1(8,1),TPROG
         BNER  11
         MVI   NAMEPROG,1
         BR    11
*
*  ADDPART: copy a word of up to 8 letters from R3 to R1
*     Out:  R1 = just past it. Uses R3. Returns through R14.
*
ADDPART  CLI   0(3),C' '
         BER   14
         MVC   0(1,1),0(3)
         LA    1,1(,1)
         LA    3,1(,3)
         B     ADDPART
*
*  GOODCHAR: may the character at R3 be in a name?
*     Out:  condition code "equal" if so. Uses R1. Returns through R14.
*
GOODCHAR LA    1,NAMECHRS
GOODNEXT CLC   0(1,3),0(1)
         BER   14
         LA    1,1(,1)
         CLI   0(1),0              The end of the choices?
         BNE   GOODNEXT
         LTR   1,1                 Yes: "not equal"
         BR    14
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
CMDHALT  MVI   HALTING,1           PROMPT writes the log, then sends us
         LA    2,GOODBYE-MSGS        to HALTNOW
         LA    3,L'GOODBYE
         BAL   10,TELL
         B     PROMPT
HALTNOW  LPSW  GOODPSW
*
NOCON    LPSW  NOCONPSW
CONFAIL  LPSW  CONPSW
*
* ---------------------------------------------------------------------
*  TELL:    print a message, and note it in the system log
*     In:   R2 = the message, as an offset in MSGS, R3 = its length
*  TELLABS: the same, but R2 = its address
*     Uses: R1, R2, R14. Both return through R10.
* ---------------------------------------------------------------------
TELL     A     2,AMSGS
TELLABS  BAL   14,LOGADD
         CLI   6(2),C'I'           Keep the number for EXPLAIN, unless
         BE    PRINT                 it is only information
         MVC   LASTID,0(2)
         B     PRINT
*
* ---------------------------------------------------------------------
*  SYSCORE: the system log
*
*  We build the log in memory, at LOGBUF. If anything is new, PROMPT
*  writes it all to PICO1.LOG before it asks for another command. That
*  file always has 64 blocks, so it can stay in one place.
* ---------------------------------------------------------------------
*  LOGADD: add a line to the log, with the date and time in front
*     In:   R2 = the text, R3 = its length. Changes no registers.
*           Returns through R14.
*
LOGADD   STM   0,15,LOGREGS
         CLI   LOGON,1
         BNE   LOGBACK
         MVC   LOGWORK,WORK        Our caller may need this
         STCK  WORK
         BAL   11,FMTTIME
         MVC   WORK,LOGWORK
         LM    2,3,LOGREGS+8
         C     3,LOGLONG
         BNH   LOGROOM
         L     3,LOGLONG
LOGROOM  L     6,LOGEND
         LA    1,16(3,6)
         S     1,ALOGBUF
         C     1,FILEMAX
         BNH   LOGPUT
*
*  It is full. Drop the oldest quarter, up to the end of a line.
*
         L     4,ALOGBUF
         LR    2,4                 R2 = where the rest goes
         LR    7,4
         A     7,LOGTRIMS
LOGDROP  SR    1,1
         IC    1,0(,4)
         LA    4,1(1,4)
         CR    4,7
         BL    LOGDROP
         LR    5,6                 R4 and R5 = what we keep
         SR    5,4
         LR    3,5
         LR    6,2
         AR    6,3                 R6 = the new end
         MVCL  2,4
         LM    2,3,LOGREGS+8
         C     3,LOGLONG
         BNH   LOGPUT
         L     3,LOGLONG
LOGPUT   LA    1,15(,3)
         STC   1,0(,6)
         MVC   1(5,6),TMONTH       Month and day
         MVI   6(6),C' '
         MVC   7(8,6),THOUR        The time
         MVI   15(6),C' '
         BCTR  3,0
         EX    3,LOGMOVE
         LA    6,17(3,6)
         ST    6,LOGEND
         MVI   LOGDIRTY,1
LOGBACK  LM    0,15,LOGREGS
         BR    14
LOGMOVE  MVC   16(0,6),0(2)
*
*  LOGLOAD: at the start, bring back the log from the disk
*     Uses: nearly every register. Returns through R11.
*
LOGLOAD  ST    11,LOGRET
         MVC   LOGEND,ALOGBUF
         CLC   DSKSID,ZERO
         BE    LOGSTART
         BAL   11,READLIST
         CLC   0(8,9),LISTMARK
         BNE   LOGSTART
         BAL   11,LOGFIND
         BNE   LOGSTART
         USING FILE,9
         MVI   LOCFILE,X'06'
         MVI   FMOVE,X'42'
         BAL   11,FILEIO
         L     5,FILEBYTS
         DROP  9
         LR    3,5
         L     4,AFILEBUF
         L     2,ALOGBUF
         LR    1,2
         AR    1,3
         ST    1,LOGEND
         MVCL  2,4
         MVI   LOGHAVE,1
LOGSTART MVI   LOGON,1
         L     11,LOGRET
         BR    11
*
*  LOGFIND: find the log in the file list
*     Out:  R9 = its entry, or zero; condition code "equal" if it is
*           there and has 64 blocks. Uses R4. Returns through R11.
*
LOGFIND  ST    11,OPENRET
         MVC   FNAME,LOGFILE
         BAL   11,FINDFILE
         L     11,OPENRET
         LTR   9,9
         BZ    LOGFIND2
         USING FILE,9
         CLC   FILEBLKS,LOGBLKS
         BR    11
         DROP  9
LOGFIND2 CLI   *,0                 Never equal
         BR    11
*
*  LOGWRITE: PROMPT comes here to write the log. While LOGON is 2, any
*  trouble leads back to PROMPT and then to LOGLOST.
*
LOGWRITE MVI   LOGDIRTY,0
         CLC   DSKSID,ZERO
         BE    PROMPT              No disk: it stays in memory
         MVI   LOGON,2
         BAL   11,READLIST
         CLC   0(8,9),LISTMARK
         BNE   LOGDONE             No file list yet: the same
         BAL   11,LOGFIND
         BE    LOGSAVE
         ST    9,OLDENTRY
         CLI   LOGHAVE,1           Was there one before?
         BNE   LOGNEW
         MVC   LOGEND,ALOGBUF      It was deleted, so start again
         MVI   LOGHAVE,0
         B     LOGDONE
LOGNEW   LTR   9,9
         BNZ   LOGNEW2
         BAL   11,FINDFREE
         LTR   9,9
         BZ    LISTFULL
LOGNEW2  L     7,FILEMAX           Take all 64 blocks at once
         MVI   NEWTYPE,0
         BAL   11,LOGCOPY
         BAL   11,PUTFILE
         MVI   LOGHAVE,1
         BAL   11,LOGFIND
LOGSAVE  BAL   11,LOGCOPY
         USING FILE,9
         MVI   LOCFILE,X'01'
         MVI   FMOVE,X'41'
         BAL   11,FILEIO
         L     1,LOGEND
         S     1,ALOGBUF
         ST    1,FILEBYTS
         STCK  WORK
         MVC   FILETIME,WORK
         DROP  9
         BAL   11,WRITLIST
LOGDONE  MVI   LOGON,1
         B     PROMPT
LOGLOST  MVI   LOGON,0
         LA    2,LOGMSG-MSGS
         LA    3,L'LOGMSG
         B     SAYDONE
*
*  LOGCOPY: copy the log to FILEBUF
*     Uses: R1 to R5. Returns through R11.
*
LOGCOPY  L     2,AFILEBUF
         L     3,FILEMAX
         L     4,ALOGBUF
         L     5,LOGEND
         SR    5,4                 Zeros fill the rest
         MVCL  2,4
         BR    11
*
*  LOG n: show the last n lines of the log, or 20
*
CMDLOG   MVC   RADIX,TEN
         BAL   11,GETNUM
         LTR   8,8
         BP    LOGCOUNT
         LH    7,TWENTY
LOGCOUNT L     6,ALOGBUF
         SR    5,5                 R5 = lines in the log
LOGLINES C     6,LOGEND
         BNL   LOGCNTED
         SR    3,3
         IC    3,0(,6)
         LA    6,1(3,6)
         LA    5,1(,5)
         B     LOGLINES
LOGCNTED SR    5,7                 R5 = lines to pass over
         L     6,ALOGBUF
         L     7,LOGEND
LOGPASS  LTR   5,5
         BNP   SHOWLINE            Then print the rest, just like SHOW
         SR    3,3
         IC    3,0(,6)
         LA    6,1(3,6)
         BCTR  5,0
         B     LOGPASS
*
* ---------------------------------------------------------------------
*  CONSADM: PRINT writes one line on the console
*     In:   R2 = address of the text, R3 = its length
*     Uses: R1, R2. Returns through R10.
* ---------------------------------------------------------------------
PRINT    CLC   CURTERM,ZERO
         BE    PRINTCON
         LA    1,TERMPUT-TERMADM
         BAL   14,TERMGO
         BR    10
PRINTCON ST    2,CONCCW            Text address goes in the CCW
         MVI   CONCCW,X'09'        Command: write, then new line
         STH   3,CONCCW+6          Length
         LA    2,CONCCW
         BAL   14,CONIO
         CLI   IODONE,1            1 means it worked
         BNE   CONFAIL
         BR    10
*
* ---------------------------------------------------------------------
*  CONSADM: READ waits for the operator to type a line
*     Out:  INBUF = the line, padded with blanks; R3 = its length
*     Uses: R1, R2. Returns through R10.
* ---------------------------------------------------------------------
READ     MVI   INBUF,C' '
         MVC   INBUF+1(87),INBUF   Fill the buffer with blanks
         CLC   CURTERM,ZERO
         BE    READCON
         LA    1,TERMGET-TERMADM
         BAL   14,TERMGO
         BR    10
READCON  LA    2,READCCW
         BAL   14,CONIO
         MVI   CONATTN,0           Whatever was typed, we have it now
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
         MVI   IODONE,0            Nothing has finished yet
CONSTART SSCH  ORB                 Start the device
         BZ    CONSTRTD
         BC    1,CONGONE           CC 3: the device has gone
         SSM   IOALLOW             It has something to tell us first,
         SSM   DISABLED              so let the handler note that, and
         B     CONSTART              try again
CONGONE  MVI   IODONE,2
         BR    14
CONSTRTD ST    1,IOSID             Tell the I/O handler what to expect
CONWAIT  CLI   IODONE,0            Has the I/O handler been called?
         BNER  14
         LPSW  WAITPSW             No: sleep until an I/O interrupt
AWAKE    SSM   DISABLED            Awake: shut interrupts off again
         B     CONWAIT
*
* ---------------------------------------------------------------------
*  TERMGO: call a routine of TERMADM
*     In:   R1 = the routine, as an offset in TERMADM
*     Out:  R3, if the routine has something to say there. No other
*           register changes. Returns through R14.
* ---------------------------------------------------------------------
TERMGO   STM   0,15,TERMREGS
         L     5,ATERMADM
         BAL   14,0(1,5)
         LM    0,15,TERMREGS
         BR    14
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
*  SYSCORE: the I/O interrupt handler: note the result and wake the sleeper
* ---------------------------------------------------------------------
IOINT    STM   0,15,IOSAVE
         LM    12,13,COREADDR
         LA    15,4095(,13)
         LA    15,1(,15)
         L     1,IPLSID            The hardware names the device here
         TSCH  IRB                 Collect its status
         BNZ   IORET               Nothing to collect
         C     1,IOSID             The one we are waiting for?
         BNE   IONEWS
         TM    IRB+8,X'80'         Did someone press a key as well?
         BO    IONEWS
IOEXPECT DS    0H
         MVC   IOSTAT,IRB+8        Keep the details for READ
         MVC   IORESID,IRB+10
         TM    IRB+8,X'73'         Any unusual unit status?
         BNZ   IOBAD
         CLI   IRB+9,0             Any channel error?
         BNE   IOBAD
         TM    IRB+8,X'04'         Is the device finished?
         BZ    IORET               Not yet: another interrupt follows
         MVI   IODONE,1
         XC    IOSID,IOSID
         B     IORET
IOBAD    MVI   IODONE,2
         XC    IOSID,IOSID
         B     IORET
*
*  Something we did not ask for: a key pressed at the console or at a
*  3270, or a 3270 that has just been connected. Make a note for IDLE.
*
IONEWS   C     1,CONSID
         BNE   IOTERM
         TM    IRB+8,X'80'
         BZ    IOMORE
         MVI   CONATTN,1
         B     IOMORE
IOTERM   C     1,NETSID            The telephone line?
         BNE   IOTERM0
         TM    IRB+8,X'04'         "Device end"? If not, it has not
         BZ    IORET                 finished yet
         MVC   NETSTAT,IRB+8
         MVI   NETDONE,1
         B     IORET
IOTERM0  L     9,ATERMTAB
         LA    4,MAXTERM
         USING TERM,9
IOTERM1  C     1,TSID
         BE    IOTERM2
         LA    9,TERMLEN(,9)
         BCT   4,IOTERM1
         B     IORET               None of ours
IOTERM2  TM    IRB+8,X'80'
         BO    IOTERM3
         TM    IRB+8,X'04'         "Device end" on its own: connected
         BZ    IORET
         MVI   TREADY,1
         TM    IOOLD+1,X'01'       Did they leave a program running?
         BZ    IORET
         C     9,CURTERM
         BNE   IORET
         L     1,AKEYLOST          Then stop it
         BR    1
IOTERM3  MVI   TATTN,1
         TM    IOOLD+1,X'01'       Is a program running?
         BZ    IOMORE
         C     9,CURTERM           From this terminal? Then see which
         BNE   IOMORE
         MVC   USERREGS(64),IOSAVE
         MVC   USERPSW,IOOLD
         B     PROGKEY
         DROP  9
IOMORE   C     1,IOSID             Was there an answer for us, too?
         BNE   IORET
         TM    IRB+8,X'7F'
         BNZ   IOEXPECT
IORET    NI    IOOLD+1,X'FD'       Turn off the wait bit in the old PSW
         LM    0,15,IOSAVE
         LPSW  IOOLD               Carry on from where we were
*
* ---------------------------------------------------------------------
*  SYSCORE: the error handlers. Each one notes what happened, then all three
*  share one report. The report uses DOIO, which does not rely on
*  interrupts, since we cannot trust much after a failure.
* ---------------------------------------------------------------------
PGMINT   STM   0,15,REGSAVE
         LM    12,13,COREADDR
         LA    15,4095(,13)
         LA    15,1(,15)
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
         L     4,ANAMES
         MVC   TNAME,0(4)          Start with the "other" entry
         CLI   PGMCODE,0
         BNE   REPORT
         SR    5,5
         IC    5,PGMCODE+1
         CLI   PGMCODE+1,X'0B'
         BH    REPORT
         MH    5,NAMESIZE
         AR    5,4
         MVC   TNAME,0(5)
         B     REPORT
*
SVCINT   STM   0,15,REGSAVE
         LM    12,13,COREADDR
         LA    15,4095(,13)
         LA    15,1(,15)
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
         LM    12,13,COREADDR
         LA    15,4095(,13)
         LA    15,1(,15)
         CLC   EXTCODE,KEYINT      Is it the operator's key?
         BE    EXTKEY
         CLC   EXTCODE,TIMERINT    Is it our alarm?
         BNE   EXTBAD
         TM    EXTOLD+1,X'01'      During a program?
         BZ    EXTALARM
         MVC   USERREGS(64),REGSAVE
         MVC   USERPSW,EXTOLD
         B     PROGTIME
EXTALARM MVI   ALARM,1
         NI    EXTOLD,X'FE'        Go back with external interrupts off
         NI    EXTOLD+1,X'FD'        and no longer waiting
         LM    0,15,REGSAVE
         LPSW  EXTOLD
EXTKEY   TM    EXTOLD+1,X'03'      Is a program running, or are we
         BNZ   EXTSTOP               waiting for a key at a 3270?
         NI    EXTOLD,X'FE'        No: ignore it
         LM    0,15,REGSAVE
         LPSW  EXTOLD
EXTSTOP  LCTL  0,0,CR0NONE
         MVI   STEPRES,3
         LA    2,STOPMSG-MSGS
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
         L     2,AFAILED           The system failed: say so, and halt
         LA    3,L'FAILED            with code 0BAD
         BAL   10,PANIC
         LPSW  BADPSW
PROGDEAD LCTL  0,0,CR0NONE
         MVC   PGMNEW(8),NEWPSWS+16   Ready for the next one
         LA    2,DEADMSG-MSGS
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
IDLEPSW  DC    X'020A0000',A(IDLEWAKE+X'80000000')  The same, for IDLE
IDLETPSW DC    X'030A0000',A(IDLEWAKE+X'80000000')  And with an alarm
*
*  What we share with NETADM, in this order. See NET there.
*
NETALARM DC    XL8'00'             When to call it, if NETWAKE is 1
NETSID   DC    F'0'                The telephone line, zero if none
NETSTAT  DC    XL2'00'             How its work ended
NETWAKE  DC    X'00'
NETDID   DC    X'00'               1 if NETADM did something
NETDONE  DC    X'00'               1 when the line has finished
         DS    0D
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
LMOVE    DC    X'42',AL3(FILELIST),X'00002000'
FILEPGM  DC    X'63',AL3(DXDATA),X'40000010'
         DC    X'43',AL3(LOCFILE),X'40000008'
FMOVE    DC    X'42',AL3(FILEBUF),X'00000000'
INSTPGM  DC    X'63',AL3(DXDATA),X'40000010'
         DC    X'43',AL3(LOCCORE),X'40000008'
         DC    X'41',AL3(CORE),X'4000',AL2(PART1*512)
         DC    X'43',AL3(LOCCORE2),X'40000008'
         DC    X'41',AL3(CORE+PART1*512),X'4000',AL2(PART2*512)
         DC    X'43',AL3(LOCLOW),X'40000008'
         DC    X'41',AL3(LOADER),X'40000200'
         DC    X'43',AL3(LOCBOOT),X'40000008'
         DC    X'41',AL3(BOOTBLK),X'00000200'      Boot block last
CONCCW   DC    X'09000000',X'20000000'
READCCW  DC    X'0A',AL3(INBUF),X'20000050'   Read up to 80 characters
CR0TIMER DC    X'00000800'         Only the alarm may interrupt
CR0NONE  DC    F'0'
CR0KEY   DC    X'00000040'         Only the interrupt key may interrupt
CR0PROG  DC    X'00000840'         That key, or the alarm
PROGPSW  DC    X'03890000'         Key 8, problem state, interrupts on
USERLOW  DC    A(USERMEM)
USERHIGH DC    A(USERMEM+65536)
AARGS    DC    A(USERARGS)
ABACK    DC    A(USERBACK)
AHELP    DC    A(HELPTEXT)
ACOMMAND DC    A(COMMANDS)
AMSGS    DC    A(MSGS)
ANAMES   DC    A(NAMES)
AREADABL DC    A(READABLE)
CODEMASK DC    X'00000FFF'
LINEMAX  DC    F'130'
EIGHTY   DC    F'80'
TIMEAREA DC    F'0'
RDRSID   DC    F'0'
         DS    0D
CARDPGM  DC    X'02000000',X'20000050'   Read a card
LASTSVC  DC    A((SERVEND-SERVICES)/4-1)
SERVICES DC    A(SVCEND,SVCPRINT,SVCREAD,SVCTIME,SVCGET,SVCPUT)
         DC    A(SVCCMD,SVCFILE,SVCPAPER,SVCTELL)
SERVEND  DS    0F
RECOVER  DC    F'0'                Where to go after a program check
ANOMEM   DC    A(NOMEMORY+X'80000000')
ZERO     DC    F'0'
ADECKERR DC    A(DECKERR)
AKEYLOST DC    A(KEYLOST)
AFAILED  DC    A(FAILED)
AEXPLAIN DC    A(CMDEXPL)
AEXPUNKN DC    A(EXPUNKN)
ASUBSAVE DC    A(SUBSAVE)
ASUBBACK DC    A(SUBBACK)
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
CURTERM  DC    F'0'                Who we work for: zero, the console
LASTOWN  DC    F'0'                Whose last message is in LASTID, and
LASTCON  DC    CL8' '                where that of the console waits
ATERMTAB DC    A(TERMTAB)
ATERMADM DC    A(TERMADM)
IOSID    DC    F'0'                The device we are waiting for
DSKSIZE  DC    F'0'
SYSLAST  DC    F'129'              The last block kept for the system
ADISKBUF DC    A(DISKBUF)
DXDATA   DC    XL12'00'            From block 0, writing allowed
DXLAST   DC    F'0'                  to here
LOCDATA  DS    0F
LOCOP    DC    X'06',X'00',H'1'    Operation, and one block
LOCBLOCK DC    F'0'                Which block
LOCLIST  DC    X'0600',H'16',F'56'  The 16 blocks of the file list
LOCFILE  DC    X'0600',H'0',F'0'   Filled in by FILEIO
FIRSTBLK DC    F'130'              Where files may begin
ALIST    DC    A(FILELIST)
AFILEBUF DC    A(FILEBUF)
FILEMAX  DC    F'32768'
ONE      DC    F'1'
OPENRET  DC    F'0'
TWO      DC    F'2'
FOUR     DC    F'4'
TWELVE   DC    F'12'
NAMEMAX  DC    F'44'
ALOGBUF  DC    A(LOGBUF)
LOGEND   DC    F'0'                Just past the last line in the log
LOGRET   DC    F'0'
LOGTRIMS DC    F'8192'             How much to drop when it is full
LOGLONG  DC    F'100'              The longest text for the log
PARTS    DC    F'0'                Parts in the name typed
LISTSIZE DC    F'8192'
LISTRET  DC    F'0'
PUTRET   DC    F'0'
DECKRET  DC    F'0'
JOBRET   DC    F'0'
CONVREGS DC    16F'0'
SAVEREGS DC    6F'0'
ADDTAB   DC    A(DDTAB)
APRTADM  DC    A(PRTADM)
AJOBADM  DC    A(JOBADM)
AJOBFILE DC    A(JOBFILE)
AJOBOPT  DC    A(JOBOPT)
AJOBEXTR DC    A(JOBEXTRA)
AJOBDSN  DC    A(JOBDSN)
AJOBGO   DC    A(JOBGO)
AJOBSTEP DC    A(JOBSTEP)
AJOBRUN  DC    A(JOBRUN)
AJOBFND  DC    A(JOBFOUND)
AJOBOPEN DC    A(JOBOPEN)
AJOBDONE DC    A(JOBDONE)
AJOBRES  DC    A(JOBRES)
AJOBLAST DC    A(JOBLAST)
AUSERADM DC    A(USERADM)
ANETCALL DC    A(NETCALL)
ANETLOAD DC    A(NETLOAD)
AINFOADM DC    A(INFOADM)
ANAMEADM DC    A(NAMEADM)
AMSGADM  DC    A(MSGADM)
AUSRLINE DC    A(USRLINE)
AUSRCMD  DC    A(USRCMD)
AUSROWN  DC    A(USROWN)
AUSRREAD DC    A(USRREAD)
AUSRWRIT DC    A(USRWRITE)
AUSRDD   DC    A(USRDD)
APRTFLSH DC    A(PRTFLUSH)
APRTSTEP DC    A(PRTSTEP)
ADDBUFS  DC    A(DDBUFS)
AJOBBUF  DC    A(JOBBUF)
ASTEPTAB DC    A(STEPTAB)
AJERRS   DC    A(JERRS)
DDAREA   DC    F'0'                The area the program gave us
DDHERE   DC    F'0'
JOBCUR   DC    F'0'                The next line of the job
JOBEND   DC    F'0'                Just past the last one
JOBLINE  DC    F'0'                The number of this line
HEREPTR  DC    F'0'                JOBCUR and JOBLINE before this one
HERELINE DC    F'0'
JOBHOLD  DC    F'0'
STEPNUM  DC    F'0'                The number of this step
STEPSALL DC    F'0'                How many the job has
STEPMAX  DC    A(MAXSTEP)
STEPCODE DC    F'0'                The return code of the last program
PARMLEN  DC    F'0'
STEPSIZE DC    AL2(STEPLEN)
RESSIZE  DC    AL2(L'RESULTS)
LOGBLKS  DC    H'64'
TWENTY   DC    H'20'
JOBON    DC    X'00'               1 a step is running, 2 it has ended
JOBPASS  DC    X'00'               1 checking the job, 2 running it
SEENJOB  DC    X'00'               1 after the JOB statement
STEPSET  DC    X'00'               1 if a step is ready to run
STEPCMD  DC    X'00'               1 if it is a command, not a program
STEPWHEN DC    X'00'               0 WHEN=OK, 1 FAILED, 2 ALWAYS
JOBBAD   DC    X'00'               1 once a step has failed
JOBMODE  DC    X'00'               1 just checking, 2 explaining
STEPRES  DC    X'00'               How the last program ended: a line
*                                    number in RESULTS
LOGON    DC    X'00'               1 keeping a log, 2 writing it now
LOGDIRTY DC    X'00'               1 if the disk lacks the last lines
LOGHAVE  DC    X'00'               1 if there is a log on the disk
ENDHOOK  DC    X'00'               1 if PROMPT must go to SUBBACK
SUBLEVEL DC    X'00'               Programs waiting for a command
HALTING  DC    X'00'               1 after HALT
GUESTON  DC    X'00'               1 if there is a guest: see USRGST
LOGCMD   DC    C'> '
LOGFILE  DC    CL44'PICO1.LOG'
CORENAME DC    CL44'PICO1.CORE'
EXPLFILE DC    CL44'PICO1.MESSAGES.TEXT'
PICO1DOT DC    C'PICO1.'
OLDSYS   DC    C'SYS.'
NAMEPROG DC    X'00'               1 if FNAME ends in PROG
JOBNAME  DC    CL8' '
STEPPGM  DC    CL8' '
VOLUME   DC    CL6'PICRES'         The volume serial of our disk
FIRSTVOL DC    CL6'PICRES'         What a new disk gets
OWNER    DC    CL8'DAVE'           Whose files we use
         DC    C' '                ADDPART stops here
FIRSTOWN DC    CL8'DAVE'           Who that is on a new disk
SYSOWNER DC    CL8'PICO1'           Where RUN looks for programs next
HOLDOWN  DC    CL8' '
COWNER   DC    CL8'DAVE'           The owner that the console uses
EDUSER   DC    CL8' '              Whose text the editor has
DEFTYPE  DC    CL8' '              The type to give a short name
         DC    C' '
NAMECHRS DC    C'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789$#@-',X'00'
TJOB     DC    CL8'JOB'
TEXEC    DC    CL8'EXEC'
TDD      DC    CL8'DD'
TSYSOUT  DC    CL8'SYSOUT'
KSYSOUT  DC    C'SYSOUT='
KDSN     DC    C'DSN='
KSTAR    DC    C'* '
KPGM     DC    C'PGM='
KPARM    DC    C'PARM='
KSTEP    DC    C'STEP'
SLASHES  DC    C'//'
INSTREND DC    C'/*'
FOURDIGS DC    X'402020202120'
LISTHERE DC    F'0'
HOLDINFO DC    2F'0'
LISTREGS DC    4F'0'
LOCBOOT  DC    X'0100',H'1',F'0'   Write 1 block at block 0
LOCLOW   DC    X'0100',H'1',F'1'   Write 1 block at block 1
LOCCORE  DC    X'0100',AL2(PART1),F'2'  The core, from block 2
LOCCORE2 DC    X'0100',AL2(PART2),F'72'  The rest, from 72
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
IOALLOW  DC    X'02'               I/O interrupts allowed
CONATTN  DC    X'00'               1 if a console line is waiting
EDSTATE  DC    X'00'               The editor: 1 in use, 2 saving
EDLEFT   DC    X'00'               1 if it still has an old text, 2 if
*                                    that was not saved
KEYON    DC    X'01'               External interrupts allowed
INUSER   DC    X'00'               1 if a program failed, not us
NEWTYPE  DC    X'00'               Type of the file being saved
HEXTAB   DC    C'0123456789ABCDEF'
HELLO    DC    C'PICO/OS  Personal Interactive Control Operating System'
PROMPTCH DC    C'>'
BLANKS   DC    CL16' '
LOADMSG  DC    C'PCR001I VERSION 1.1, LOADED FROM DEVICE '
LOADDEV  DC    CL4' '
LOADLEN  EQU   *-LOADMSG
DIGITS   DC    X'4020202020202120'
DISKMSG  DC    C'PDS035I DISK 0120 HAS'
DISKNUM  DC    CL8' '
         DC    C' BLOCKS OF 512 BYTES'
DISKMSGL EQU   *-DISKMSG
OLDMARK  DC    CL8'FILES 01'       How it looked before milestone 9
LISTMARK DC    CL8'FILES 02'       Marks a disk that has a file list
YES      DC    CL4'YES'
LISTLINE DS    0C
LSIZE    DC    CL8' '
         DC    C'  '
LTIME    DC    CL20' '
         DC    C'  '
LNAME    DC    CL44' '
LISTLINL EQU   *-LISTLINE
TTEXT    DC    CL8'TEXT'
TPROG    DC    CL8'PROG'
TOTALS   DC    C'Files:'
LCOUNT   DC    CL8' '
         DC    C'   Free blocks:'
LFREE    DC    CL8' '
TOTALSL  EQU   *-TOTALS
PROGWORD DC    CL8'PROGRAM1'       Every program starts with this
RCMSG    DC    C'PCR008I RETURN CODE'
RCNUM    DC    CL8' '
RCMSGL   EQU   *-RCMSG
BLANKS80 DC    CL130' '
LINECH   DC    C':'
JOBMSG   DC    C'PJL00'
JOBMSGI  DC    C' '
         DC    C'I JOB '
JOBMSGN  DC    CL8' '
         DC    C' '
JOBMSGW  DC    CL9' '
JOBMSGT  DC    CL20' '
JOBMSGL  EQU   *-JOBMSG
TSTARTED DC    CL9'STARTED',C'1'
TENDED   DC    CL9'ENDED',C'2'
STEPMSG  DC    C'PJL003I STEP '
STEPMSGN DC    CL8' '
         DC    C' RUNS '
STEPMSGP DC    CL8' '
STEPMSGL EQU   *-STEPMSG
LOGLINE  DC    C'PJL'
LOGID    DC    CL4' '
         DC    C' '
LOGNAME  DC    CL8' '
         DC    CL2' '
LOGPGM   DC    CL8' '
         DC    CL2' '
LOGTEXT  DC    CL24' '
LOGLEN   EQU   *-LOGLINE
RESULTS  DC    CL28'011WSKIPPED'
         DC    CL28'010IRETURN CODE'
         DC    CL28'012ESTOPPED BY AN ERROR'
         DC    CL28'013WSTOPPED ON REQUEST'
         DC    CL28'014ECOULD NOT START'
         DC    CL28'015EITS OUTPUT WAS NOT SAVED'
JERRMSG  DC    C'PJL'
JERRNUM  DC    CL3' '
         DC    C'E LINE'
JERRLINE DC    CL6' '
         DC    C': '
JERRTEXT DC    CL52' '
JERRLEN  EQU   *-JERRMSG
VOLMSG   DC    C'Volume '
VOLNAME  DC    CL6' '
VOLMSGL  EQU   *-VOLMSG
         DS    0F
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
HEADING  DC    C'PCR900S '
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
*
*  The names of the program checks. PGMINT uses ANAMES.
*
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
*  The commands. LOOKUP finds this table through ACOMMAND.
*
         DS    0F
*  A command with the mark X'80' works only on the console.
*
COMMANDS DC    CL8'HELP',A(CMDHELP)
         DC    CL8'ECHO',A(CMDECHO)
         DC    CL8'TIME',A(CMDTIME)
         DC    CL8'WAIT',A(CMDWAIT)
         DC    CL8'MEM',X'80',AL3(CMDMEM)
         DC    CL8'LIST',A(CMDLIST)
         DC    CL8'SHOW',A(CMDSHOW)
         DC    CL8'SAVE',A(CMDSAVE)
         DC    CL8'EDIT',A(CMDEDIT)
         DC    CL8'PRINT',A(CMDPRT)
         DC    CL8'DELETE',A(CMDDEL)
         DC    CL8'RENAME',A(CMDREN)
         DC    CL8'LISTDS',A(CMDLDS)
         DC    CL8'PERMIT',A(CMDPERM)
         DC    CL8'SEND',A(CMDSEND)
         DC    CL8'COPY',A(CMDCOPY)
         DC    CL8'APPEND',A(CMDAPP)
         DC    CL8'LOAD',X'80',AL3(CMDLOAD)
         DC    CL8'RUN',A(CMDRUN)
         DC    CL8'REXX',A(CMDREXX)
         DC    CL8'SUBMIT',A(CMDSUB)
         DC    CL8'LISTBC',A(CMDLBC)
         DC    CL8'NETWORK',X'80',AL3(CMDNET)
         DC    CL8'USER',A(CMDUSER)
         DC    CL8'PROFILE',A(CMDPROF)
         DC    CL8'SYSSTAT',A(CMDSTAT)
         DC    CL8'EXPLAIN',A(CMDEXPL)
         DC    CL8'LOG',X'80',AL3(CMDLOG)
         DC    CL8'FORMAT',X'80',AL3(CMDFORM)
         DC    CL8'DISK',A(CMDDISK)
         DC    CL8'READ',X'80',AL3(CMDREAD)
         DC    CL8'WRITE',X'80',AL3(CMDWRITE)
         DC    CL8'INSTALL',X'80',AL3(CMDINST)
         DC    CL8'CRASH',X'80',AL3(CMDCRASH)
         DC    CL8'PASSWORD',A(CMDPASS)
         DC    CL8'LOGOFF',A(CMDLOFF)
         DC    CL8'HALT',X'80',AL3(CMDHALT)
         DC    CL8'ADDUSER',X'80',AL3(CMDADDU)
         DC    CL8'DELUSER',X'80',AL3(CMDDELU)
         DC    CL8'USERS',X'80',AL3(CMDUSERS)
NCOMMAND EQU   (*-COMMANDS)/12
*
*  The help text. It is out of reach of R12 and R13, so HELP finds it
*  through AHELP.
*
HELPTEXT DC    CL64'APPEND   Add a file to another: APPEND from to'
         DC    CL64'COPY     Copy a file: COPY old new'
         DC    CL64'DELETE   Delete a file: DELETE filename'
         DC    CL64'DISK     Show the disk usage'
         DC    CL64'ECHO     Repeat the text you type after it'
         DC    CL64'EDIT     Edit a file in a 3270 session: EDIT filename'
         DC    CL64'EXPLAIN  Explain a word: EXPLAIN TOPICS'
         DC    CL64'HELP     HELP for this list, or HELP command'
         DC    CL64'LIST     List the files: LIST or LIST pattern, i.e. LIST *.TEXT'
         DC    CL64'LISTBC   List the messages from the network'
         DC    CL64'LISTDS   Describe a file: LISTDS filename'
         DC    CL64'LOGOFF   Leave the 3270 session. Return to login screen'
         DC    CL64'PASSWORD Choose a new password'
         DC    CL64'PERMIT   Share a file: PERMIT filename user READ'
         DC    CL64'PRINT    Print to the virtual 1403 printer: PRINT filename'
         DC    CL64'PROFILE  Show your user profile and information'
         DC    CL64'RENAME   Rename a file: RENAME old new'
         DC    CL64'REXX     Run a REXX program: REXX filename text'
         DC    CL64'RUN      Run a program: RUN filename text'
         DC    CL64'SAVE     Type in a new file: SAVE filename'
         DC    CL64'SEND     Send a message: SEND user ''text'''
         DC    CL64'SHOW     Show a file on the screen: SHOW filename'
         DC    CL64'SUBMIT   Run a job: SUBMIT filename'
         DC    CL64'SYSSTAT  Show system stats'
         DC    CL64'TIME     Show the day, date and time'
         DC    CL64'USER     Show or set the owner of your files'
         DC    CL64'WAIT     Sleep: WAIT seconds (1 to 60)'
HELPCON  DC    CL64'These work only on the console:'
         DC    CL64'ADDUSER  Add a user: ADDUSER name'
         DC    CL64'CRASH    Hit a bug, to show the report'
         DC    CL64'DELUSER  Remove a user: DELUSER name'
         DC    CL64'FORMAT   Prepare the disk for files'
         DC    CL64'HALT     Stop the system'
         DC    CL64'INSTALL  Copy the system to disk'
         DC    CL64'LOAD     Read a file from a card deck: LOAD filename'
         DC    CL64'LOG      Show the end of the log: LOG lines'
         DC    CL64'MEM      Show memory: MEM address length'
         DC    CL64'NETWORK  Show it, or NETWORK ON, OFF, NOW'
         DC    CL64'READ     Show a disk block: READ block'
         DC    CL64'USERS    Show who may log on, and who is on'
         DC    CL64'WRITE    Fill a block: WRITE block text'
         DC    CL64'These go to Hercules, without the slash:'
         DC    CL64'ipl 120  Start PICO/OS from its disk'
         DC    CL64'ipl 00c  Start it from its card deck'
         DC    CL64'devinit  Fill the reader: EXPLAIN DEVINIT'
         DC    CL64'ext      Stop a program or a job'
         DC    CL64'quit     Leave Hercules, after HALT'
NHELPT   EQU   (HELPCON-HELPTEXT)/L'HELPTEXT
NHELP    EQU   (*-HELPTEXT)/L'HELPTEXT
*
*  The messages. These too are out of reach, so a message is known by
*  its distance from MSGS, and TELL adds the address of MSGS to that.
*
*     Prefix  PCR SYSCORE   PMM MEMADM   PCN CONSADM   PDS DSETADM
*             PJL job language           PTL SYSTOOL   PTM TERMADM
*             PED EDITADM          PUS USERADM   PNM NETADM
*     Letter  I information  W warning  E error  S severe
*
*  EXPLAIN looks the number up in PICO1.MESSAGES.TEXT.
*
MSGS     DS    0C
NETGONE  DC    C'PNM011E THIS DISK HAS NO PICO1.NETADM.PROG'
NOTKNOWN DC    C'PCR002E THAT IS NOT A COMMAND. TYPE /HELP FOR A LIST'
GOODBYE  DC    C'PCR003I GOODBYE. THE CODE 600D MEANS THAT ALL IS WELL'
TIMEUP   DC    C'PCR004I TIME IS UP'
WAITUSE  DC    C'PCR005E USE WAIT WITH 1 TO 60 SECONDS, LIKE /WAIT 5'
INSTMSG  DC    C'PCR006I THE CORE IS ON THE DISK. YOU CAN IPL 120'
ISTEXT   DC    C'PCR007E THAT FILE IS NOT A PROGRAM'
STOPMSG  DC    C'PCR009W THE PROGRAM WAS STOPPED'
DEADMSG  DC    C'PCR010E PROGRAM STOPPED. PICO/OS IS STILL RUNNING'
LOGMSG   DC    C'PCR011W THE SYSTEM LOG IS NOT BEING KEPT'
FAILED   DC    C'PCR901S PICO/OS FAILED, AND STOPS WITH CODE 0BAD. IPL AGAIN'
NOEXPLM  DC    C'PCR013E THERE IS NO EXPLANATION OF'
MEMUSE   DC    C'PMM001E USE MEM WITH HEX NUMBERS, LIKE /MEM 0 80'
NOMEMMSG DC    C'PMM002E THERE IS NO MEMORY AT THAT ADDRESS'
HINT     DC    C'PCN001I WITH A / IT GOES TO PICO/OS, LIKE:  /HELP'
HINT2    DC    C'PCN002I WITHOUT / IT GOES TO HERCULES, LIKE:  IPL 120'
VOLREADY DC    C'PDS001I THE DISK IS READY. ITS VOLUME IS'
NODSKMSG DC    C'PDS002E THERE IS NO USABLE DISK AT 0120'
DSKERMSG DC    C'PDS003S THE DISK REPORTED AN ERROR'
NOLSTMSG DC    C'PDS004E THE DISK HAS NO FILE LIST. TYPE /FORMAT YES'
WARNMSG  DC    C'PDS005W FORMAT ERASES EVERY FILE, BUT NOT THE CORE'
WARNMSG2 DC    C'PDS006I TO GO AHEAD, TYPE /FORMAT YES'
FORMMSG  DC    C'PDS007I THE DISK IS READY FOR FILES'
SAVEDMSG DC    C'PDS008I SAVED'
DELMSG   DC    C'PDS009I DELETED'
NOFILMSG DC    C'PDS010E THERE IS NO FILE'
NAMEMSG  DC    C'PDS011E GIVE A FILE NAME, LIKE NOTES OR A.B.TEXT'
NAMEBAD  DC    C'PDS012E THAT IS NOT A VALID FILE NAME'
PROGMSG  DC    C'PDS013E PROG IS ONLY FOR PROGRAMS. USE /LOAD'
ISPROG   DC    C'PDS014E THAT FILE IS NOT TEXT'
SYSFLMSG DC    C'PDS015E THAT FILE BELONGS TO THE SYSTEM'
NONEMSG  DC    C'PDS016W NO TEXT, SO NOTHING WAS SAVED'
BIGMSG   DC    C'PDS017W FILE FULL. SAVING ALL BUT THAT LAST LINE'
FULLMSG  DC    C'PDS018E NOT ENOUGH FREE SPACE ON THE DISK'
LFULLMSG DC    C'PDS019E THE FILE LIST IS FULL. DELETE A FILE FIRST'
SAVEMSG  DC    C'PDS020I TYPE YOUR TEXT. END WITH A LINE OF JUST /.'
REPLMSG  DC    C'PDS021W THIS WILL REPLACE THE FILE OF THAT NAME'
NORDRMSG DC    C'PDS022E THERE IS NO CARD READER AT 000C'
NOCRDMSG DC    C'PDS023E THE CARD READER IS EMPTY OR RAN OUT'
NOPRGMSG DC    C'PDS024E THESE CARDS ARE NOT A PROGRAM'
DBIGMSG  DC    C'PDS025E TOO MANY CARDS. FILES HOLD 32768 BYTES'
USERMSG  DC    C'PDS026I YOUR FILES BEGIN WITH'
USERUSE  DC    C'PDS027E USE USER WITH ONE NAME, LIKE /USER DAVE'
CONVMSG  DC    C'PDS028I FILES NOW HAVE FULL NAMES. TYPE /LIST'
WROTE    DC    C'PDS029I BLOCK WRITTEN'
READUSE  DC    C'PDS030E USE READ WITH A BLOCK, LIKE /READ 100'
WRITEUSE DC    C'PDS031E USE WRITE LIKE THIS: /WRITE 100 HELLO'
NOBLKMSG DC    C'PDS032E NO SUCH BLOCK. /DISK SHOWS THE SIZE'
SYSBLMSG DC    C'PDS033E BLOCKS 0 TO 129 ARE KEPT FOR THE SYSTEM'
FILBLMSG DC    C'PDS034E THAT BLOCK BELONGS TO A FILE'
DISKMSG2 DC    C'PDS036I BLOCKS 0 TO 129 ARE KEPT FOR THE SYSTEM'
CONV2MSG DC    C'PDS037I SYSTEM FILES ARE NOW PICO1, VOLUME PICRES'
TERMMSG  DC    C'PTM001I THIS IS TERMINAL'
GUESTMSG DC    C'PTM012I NEW HERE? LOG ON AS guest, PASSWORD guest'
TERMHINT DC    C'PTM002I TO LOG ON, TYPE YOUR NAME AND PRESS ENTER'
LOSTMSG  DC    C'PTM003W TERMINAL LEFT, SO ITS WORK WAS STOPPED'
MUSE     DC    C'PED001E USE EDIT LIKE THIS: EDIT NOTES'
M3270    DC    C'PED002E EDIT NEEDS A 3270 SCREEN'
MSOMEONE DC    C'PUS017W SOMEONE ELSE HAS UNSAVED TEXT HERE. EDIT AGAIN DROPS IT'
MWAITING DC    C'PED003W TEXT NOT SAVED YET. EDIT GOES BACK TO'
MLONGLN  DC    C'PED004E IT HAS A LINE OF MORE THAN 80 CHARACTERS'
MMANY    DC    C'PED023E A TEXT CAN HAVE AT MOST 10000 LINES'
MNOMEM   DC    C'PED024E EDIT NEEDS A MACHINE WITH 4 MB OF MEMORY'
OFFMSG   DC    C'PTM004I LOGGED OFF. YOU CAN CLOSE THE TERMINAL NOW'
OFFUSE   DC    C'PTM005E LOGOFF IS FOR A 3270. HERE, USE /HALT'
PFMSG    DC    C'PTM006I PF1 TO PF12 ARE THE KEYS F1 TO F12 ON YOUR PC'
NOTRUN   DC    C'PJL004E NOTHING WAS RUN'
NODDMSG  DC    C'PJL005E THERE IS NO DD STATEMENT CALLED'
DDUSEMSG DC    C'PJL006E THE PROGRAM CANNOT USE THIS DD THAT WAY:'
DDBIGMSG DC    C'PJL007E THE FILE IS FULL AT 32768 BYTES FOR DD'
*
*  What can be wrong with a job. Also out of reach, so JOBWRONG finds
*  these through AJERRS.
*
JERRS    DS    0C                  Each has a number, then the text
MBADOP   DC    CL55'021THIS IS NOT A JOB, EXEC OR DD STATEMENT'
MBADNAME DC    CL55'022THE NAME CAN HAVE AT MOST 8 CHARACTERS'
MNONAME  DC    CL55'023THIS STATEMENT NEEDS A NAME'
MTWOJOBS DC    CL55'024THERE CAN BE ONLY ONE JOB STATEMENT'
MNOJOB   DC    CL55'025A JOB MUST BEGIN WITH A JOB STATEMENT'
MNOSTEP  DC    CL55'026A DD STATEMENT MUST COME AFTER AN EXEC'
MEMPTY   DC    CL55'027THIS JOB HAS NO EXEC STATEMENT'
MMANYST  DC    CL55'028A JOB CAN HAVE AT MOST 50 STEPS'
MMANYDDS DC    CL55'029A STEP CAN HAVE AT MOST 8 DD STATEMENTS'
MTWODDS  DC    CL55'030THIS STEP ALREADY HAS A DD OF THAT NAME'
MBADOPER DC    CL55'031WHAT COMES AFTER EXEC OR DD IS NOT VALID'
MBADPGM  DC    CL55'032EXEC NEEDS PGM= OR CMD=, AND A NAME'
MNOQUOTE DC    CL55'033THE QUOTE AFTER PARM= OR CMD= HAS NO PARTNER'
MBADDSN  DC    CL55'034THAT IS NOT A VALID FILE NAME'
MPROGDSN DC    CL55'035A DD STATEMENT CANNOT USE A PROG FILE'
MLONG    DC    CL55'036A STATEMENT CAN HAVE AT MOST 80 CHARACTERS'
MNOPRT   DC    CL55'037SYSOUT=A NEEDS A PRINTER AT 000E'
MNOTJOB  DC    CL55'039THAT COMMAND CANNOT BE USED IN A JOB'
MNOTYOUR DC    CL55'038THAT FILE BELONGS TO SOMEONE ELSE'
*
* ---------------------------------------------------------------------
*  TERMADM: Terminal Administration, the 3270 screens
*
*  A module of its own, with R5 as its base. The core calls it through
*  TERMGO, which saves all the registers. It may use the core's own
*  routines and constants, through R12, R13 and R15.
*
*  The screen has 24 lines of 80, or more if the terminal can show
*  them. SIZE finds out. With 24, they are:
*     1       a title
*     2       a rule
*     3-22    the text, from TROWS
*     23      where the operator types
*     24      what the keys do, or what we are doing
*
*  What we send to a 3270 is text mixed with orders:
*     1D x    start a field: x says if one can type in it, and how
*             bright it is
*     11 xx   go to a place on the screen
*     13      put the cursor here
*
*  Subroutines in here return through R10. If they call others, they
*  first store R10 in a place of their own.
* ---------------------------------------------------------------------
         DS    0D
TERMADM  DS    0H
         USING TERMADM,5
         USING TERM,9
*
*  TERMINIT: find every 3270 and greet it
*
TERMINIT ST    14,TERMRET
         MVI   EDSTATE,0
         MVI   EDLEFT,0
         L     9,ATERMTAB
         LA    7,TERMDEVS
         LA    8,MAXTERM
INITNEXT XC    0(256,9),0(9)
         MVC   TLAST,BLANKS80
         MVC   TUSER(9),BLANKS
         MVC   TLASTID,BLANKS
         MVC   TNROWS,HNROWS
         LH    3,0(,7)
         BAL   10,FINDDEV
         ST    1,TSID
         LTR   1,1
         BZ    INITSKIP
         UNPK  HEXWORK(5),0(3,7)
         TR    HEXWORK(4),HEXTAB-240
         MVC   TNUMBER,HEXWORK
         ST    9,CURTERM
         STM   7,8,INITREGS
         BAL   10,WELCOME
         BAL   10,SHOWASK          This finds out if anyone is there
         CLI   TCONN,1
         BNE   INITLOG
         BAL   10,SIZE
         BAL   10,WELCOME          Again, for the size it really has
         BAL   10,SHOWASK
INITLOG  BAL   10,LOGTERM
         L     9,CURTERM
         LM    7,8,INITREGS
INITSKIP LA    9,TERMLEN(,9)
         LA    7,2(,7)
         BCT   8,INITNEXT
         XC    CURTERM,CURTERM     The console gets the first prompt
         L     14,TERMRET
         BR    14
*
*  TERMHI: someone has just connected. Show the welcome screen; PROMPT
*  adds the rest.
*
TERMHI   ST    14,TERMRET
         L     9,CURTERM
         MVI   TREADY,0
         MVI   TATTN,0
         MVI   TCONN,1
         BAL   10,OUT
         BAL   10,SIZE
         BAL   10,WELCOME
         BAL   10,LOGTERM
         L     14,TERMRET
         BR    14
*
*  LOGOFF: clear the terminal for whoever comes next. This is a command,
*  so it does not come through TERMGO, and finds its base in R6.
*
         USING CMDLOFF,6
CMDLOFF  CLC   CURTERM,ZERO
         BE    LOFFCON
         LA    2,OFFMSG-MSGS       For the log only
         A     2,AMSGS
         LA    3,L'OFFMSG
         BAL   14,LOGADD
         L     9,CURTERM
         LA    1,TERMOFF-TERMADM
         BAL   14,TERMGO
         B     PROMPT
LOFFCON  LA    2,OFFUSE-MSGS
         LA    3,L'OFFUSE
         B     SAYDONE
         DROP  6
OUT      MVI   TON,0               Nobody is logged on here now
         MVI   TLOG,0
         MVC   TUSER,BLANKS
         MVC   TLAST,BLANKS80
         BR    10
TERMOFF  ST    14,TERMRET
         BAL   10,OUT
         BAL   10,WELCOME
         L     7,AMSGS
         LA    7,OFFMSG-MSGS(,7)
         LA    3,L'OFFMSG
         BAL   10,ADDROW
         L     14,TERMRET
         BR    14
*
*  TERMASK: ask for a command
*
TERMASK  ST    14,TERMRET
         L     9,CURTERM
         CLI   EDSTATE,1           Did something stop the editor?
         BL    TASKSHOW
         BH    TASKSAVE
         MVI   EDSTATE,0           Yes. Its text is still there.
         MVI   EDLEFT,2
         CLC   EDUSER,TUSER        Tell them, if it is theirs
         BNE   TASKSHOW
         L     7,AEDLOST
         LA    3,L'EDLOST
         MVI   ATTR,BRIGHT
         BAL   10,ADDROW
         B     TASKSHOW
TASKSAVE L     6,AEDFAIL           It could not save. Let it say so.
         BR    6
TASKSHOW LH    1,THINT             Is this the logon screen? Then say
         LTR   1,1                   what we want, below the logo
         BZ    TASKASK
         LH    6,TROW
         STH   1,TROW
         MVI   ATTR,PLAIN
         L     7,AMSGS
         LA    7,TERMHINT-MSGS(,7)
         LA    3,L'TERMHINT
         CLI   TLOG,0
         BNE   TASKPASS
         BAL   10,ADDROW
         CLI   GUESTON,0           Newcomers can be a guest
         BE    TASKDONE
         L     7,AMSGS
         LA    7,GUESTMSG-MSGS(,7)
         LA    3,L'GUESTMSG
         BAL   10,ADDROW
         B     TASKDONE
TASKPASS LA    7,ECHO              A password: say whose
         MVC   ECHO(6),TASKUSER
         MVC   ECHO+6(9),TUSER     A blank comes after it
         LA    1,ECHO+6
         LA    3,6                 R3 = the length of it all
TASKLEN  CLI   0(1),C' '
         BE    TASKHINT
         LA    1,1(,1)
         LA    3,1(,3)
         B     TASKLEN
TASKHINT BAL   10,ADDROW
TASKDONE STH   6,TROW
TASKASK  BAL   10,SHOWASK
         L     14,TERMRET
         BR    14
*
*  TERMCMD: a key was pressed, so collect the command
*     Out:  INBUF, and R3 = its length
*
TERMCMD  ST    14,TERMRET
         MVI   INBUF,C' '
         MVC   INBUF+1(87),INBUF
         LCTL  0,0,CR0KEY          Forget any earlier press of the
         SSM   KEYON                 operator's interrupt key
         SSM   DISABLED
         BAL   10,GETKEY
         SR    3,3
         CLI   TLOG,0              A password is not repeated on the
         BNE   CMDLOG1               screen, nor kept for PF12
         CLI   TON,1
         BE    CMDCLEAR
         CLI   KEY,KEYENTER        A name
         BNE   CMDLOG3
         BAL   10,GETTEXT
         B     CMDLOG3
CMDLOG1  CLI   KEY,KEYPF3
         BNE   CMDLOG2
         MVI   TLOG,0
         B     CMDLOG3
CMDLOG2  CLI   KEY,KEYENTER
         BNE   CMDLOG3
         BAL   10,GETTEXT
         L     1,ATERMIN           Forget it here, too
         XC    0(256,1),0(1)
CMDLOG3  ST    3,TERMREGS+12
         CLI   TON,1
         BE    CMDEXIT
         BAL   10,WELCOME          Without any earlier message
CMDEXIT  L     14,TERMRET
         BR    14
CMDCLEAR CLI   KEY,KEYPF4
         BE    CMDWIPE
         CLI   KEY,KEYCLEAR        Some keyboards have this one, too
         BNE   CMDPF1
CMDWIPE  DS    0H
         BAL   10,WIPE
         B     CMDGOT
CMDPF1   CLI   KEY,KEYPF1
         BNE   CMDPF12
         MVC   INBUF(4),HELPWORD
         LA    3,4
         B     CMDGOT
CMDPF12  CLI   KEY,KEYPF12
         BNE   CMDENTER
         MVI   TFILL,1             TERMASK will put it on the screen
         B     CMDGOT
CMDENTER CLI   KEY,KEYENTER
         BNE   CMDGOT              Any other key does nothing
         BAL   10,GETTEXT
         LTR   3,3
         BZ    CMDGOT
         CLI   INBUF,C'/'          The console needs a slash. If one is
         BNE   CMDKEEP               typed here too, never mind.
         MVC   INBUF(80),INBUF+1
         BCTR  3,0
CMDKEEP  MVC   TLAST,INBUF
CMDGOT   ST    3,TERMREGS+12
         LTR   3,3
         BZ    CMDEXIT
         MVC   ECHO,BLANKS80
         MVI   ECHO,C'>'
         MVC   ECHO+2(77),INBUF
         BAL   10,PUTECHO
         BAL   10,SHOWRUN
         L     14,TERMRET
         BR    14
*
*  TERMGET: a command or a program wants a line of text
*     Out:  INBUF, already blank, and R3 = the length
*
TERMGET  ST    14,TERMRET
GETAGAIN L     9,CURTERM
         XC    TLINES,TLINES
         MVI   TSKIP,0
         LA    1,LEGTEXT
         BAL   10,SHOWWAIT
         BAL   10,GETKEY
         CLI   KEY,KEYPF3          PF3 is the same as a period
         BNE   GETCLEAR
         MVI   INBUF,C'.'
         LA    3,1
         B     GETGOT
GETCLEAR CLI   KEY,KEYPF4
         BE    GETWIPE
         CLI   KEY,KEYCLEAR
         BNE   GETENTER
GETWIPE  DS    0H
         BAL   10,WIPE
         B     GETAGAIN
GETENTER CLI   KEY,KEYENTER
         BNE   GETAGAIN
         BAL   10,GETTEXT
         C     3,TWO               Forgive /. and /50 too, but not //,
         BL    GETGOT                which begins a job statement
         CLI   INBUF,C'/'
         BNE   GETGOT
         CLI   INBUF+1,C'.'
         BE    GETSLASH
         CLI   INBUF+1,C'0'
         BL    GETGOT
GETSLASH MVC   INBUF(80),INBUF+1
         BCTR  3,0
GETGOT   ST    3,TERMREGS+12
         MVC   ECHO,BLANKS80
         MVI   ECHO,C':'
         MVC   ECHO+2(77),INBUF
         BAL   10,PUTECHO
         BAL   10,SHOWRUN
         L     14,TERMRET
         BR    14
*
*  TERMPUT: show a line of text. R2 = the text, R3 = its length.
*
TERMPUT  ST    14,TERMRET
         L     9,CURTERM
         CLI   EDSTATE,2           The editor shows messages itself
         BNE   PUTSCRN
         L     1,AEDMSG
         MVC   0(79,1),BLANKS80
         C     3,ROWTEXT
         BNH   PUTEDIT
         L     3,ROWTEXT
PUTEDIT  BCTR  3,0
         EX    3,PUTEDMVC
         BR    14
PUTEDMVC MVC   0(0,1),0(2)
PUTSCRN  CLI   TON,1               Just logged on? Then the logo goes
         BNE   PUTSCRN2
         CLI   THINT+1,0
         BE    PUTSCRN2
         BAL   10,WIPE
PUTSCRN2 DS    0H
         CLI   TSKIP,0             Has the operator seen enough?
         BNE   PUTEXIT
         MVI   ATTR,PLAIN          Warnings and errors are bright
         C     3,EIGHT
         BL    PUTSTART
         CLI   0(2),C'P'
         BNE   PUTSTART
         CLI   3(2),C'0'
         BL    PUTSTART
         CLI   6(2),C'W'
         BE    PUTLIT
         CLI   6(2),C'E'
         BE    PUTLIT
         CLI   6(2),C'S'
         BNE   PUTSTART
PUTLIT   MVI   ATTR,BRIGHT
PUTSTART LR    7,2                 R7 = the text that is left
         LR    8,3                 R8 = how much
PUTPART  LH    1,TLINES
         CH    1,TNROWS            A screenful since someone typed?
         BL    PUTROOM
         STM   7,8,PUTREGS
         BAL   10,MORE
         LM    7,8,PUTREGS
         CLI   TSKIP,0
         BNE   PUTEXIT
PUTROOM  LR    3,8
         C     3,ROWTEXT
         BNH   PUTFITS
         L     3,ROWTEXT           A long line takes two or more
PUTFITS  STM   7,8,PUTREGS
         BAL   10,ADDROW
         BAL   10,SENDROW
         LM    7,8,PUTREGS
         A     7,ROWTEXT
         S     8,ROWTEXT
         BP    PUTPART
PUTEXIT  L     14,TERMRET
         BR    14
*
*  MORE: the screen is full. Wait until the operator has read it.
*
MORE     ST    10,MORERET
         CLI   TCONN,0             Nobody there, so do not wait
         BE    MOREGO
         LA    1,LEGMORE
         BAL   10,SHOWWAIT
         BAL   10,GETKEY
         CLI   KEY,KEYPF3
         BNE   MOREGO
         MVI   TSKIP,1
MOREGO   BAL   10,WIPE
         BAL   10,SHOWRUN
         L     10,MORERET
         BR    10
*
*  PUTECHO: add ECHO to the text, bright, without sending it yet
*
PUTECHO  MVI   ATTR,BRIGHT
         LA    7,ECHO
         L     3,ROWTEXT
*                                  and carry on into ADDROW
*  ADDROW: add a line to TROWS. If they are all in use, move them up.
*     In:   R7 = text, R3 = length, 1 to 79, ATTR
*     Out:  R4 = the line; MOVED = 1 if the others moved up
*     Uses: R0 to R3, R8
*
ADDROW   MVI   MOVED,0
         LH    1,TROW
         CH    1,TNROWS
         BL    ADDPLACE
         MVI   MOVED,1
         LR    8,3                 MVCL uses R0 to R3
         LH    1,TNROWS
         BCTR  1,0
         MH    1,H80
         LA    0,TROWS
         LA    2,TROWS+80
         LR    3,1
         MVCL  0,2
         LR    3,8
         LH    1,TNROWS
         BCTR  1,0
ADDPLACE LR    4,1
         LA    1,1(,1)
         STH   1,TROW
         MH    4,H80
         LA    4,TROWS(4)
         MVC   0(1,4),ATTR
         MVC   1(79,4),BLANKS80
         LA    1,1(,4)             R1 = where the text goes
         CLI   THINT+1,0           On the logon screen, center it
         BE    ADDLEFT
         LA    8,78
         SR    8,3
         BNP   ADDLEFT
         SRL   8,1
         AR    1,8
ADDLEFT  BCTR  3,0
         EX    3,ADDMOVE
         LA    1,1(,4)             Anything below a blank would be an
         LA    2,79                  order to the 3270, so hide it
ADDCHECK CLI   0(1),C' '
         BNL   ADDFINE
         MVI   0(1),C'.'
ADDFINE  LA    1,1(,1)
         BCT   2,ADDCHECK
         LH    1,TLINES
         LA    1,1(,1)
         STH   1,TLINES
         BR    10
ADDMOVE  MVC   0(0,1),0(7)
*
*  SENDROW: show the line that ADDROW added
*     In:   R4 = the line, MOVED
*
SENDROW  ST    10,SENDRET
         CLI   TCONN,0
         BE    SENDEXIT
         CLI   HALTING,0           The last words need a new last line
         BNE   SENDALL
         CLI   MOVED,1
         BNE   SENDONE
SENDALL  BAL   10,SHOWRUN          They have all moved
         B     SENDEXIT
SENDONE  L     6,ATERMOUT
         MVI   0(6),KEEPLOCK
         LH    1,TROW
         LA    1,1(,1)             TROW is one more than ours, and two
         MH    1,H80                 lines come before the text
         LA    6,1(,6)
         BAL   10,GOTO
         MVI   0(6),X'1D'
         MVC   1(80,6),0(4)
         LA    6,81(,6)
         MVI   OUTCCW,X'01'        Write, and leave the rest alone
         BAL   10,SEND
SENDEXIT L     10,SENDRET
         BR    10
*
*  SHOWASK, SHOWWAIT, SHOWRUN: draw the whole screen
*     SHOWASK   ready for a command
*     SHOWWAIT  ready for something else. R1 = the last line.
*     SHOWRUN   busy, with the keyboard locked
*
SHOWASK  XC    TLINES,TLINES
         MVI   TSKIP,0
         LA    1,LEGASK
         CLI   TLOG,0
         BNE   SHOWPASS
         CLI   TON,1
         BE    SHOWWAIT
         LA    1,LEGNAME
         B     SHOWWAIT
SHOWPASS SR    1,1                 TLOG is 1 to 4
         IC    1,TLOG
         BCTR  1,0
         MH    1,H79
         LA    1,LEGPASS(1)
SHOWWAIT ST    1,TLEGEND
         MVI   TATTN,0             Forget keys pressed before this
         MVI   OPEN,UNLOCK
         B     SHOW
SHOWRUN  L     1,ALEGRUN
         CLI   HALTING,0
         BE    SHOWRUN2
         L     1,ALEGHALT
SHOWRUN2 DS    0H
         ST    1,TLEGEND
         MVI   OPEN,KEEPLOCK
SHOW     ST    10,SHOWRET
         MVI   FULL,0
         MVC   HOLDWORK,WORK
         STCK  WORK
         BAL   11,FMTTIME
         MVC   WORK,HOLDWORK
         L     9,CURTERM
         MVC   HEADTERM,TNUMBER
         MVC   HEADUSER,BLANKS
         CLI   TON,1
         BNE   SHOWHEAD
         MVC   HEADUSER,TUSER
SHOWHEAD DS    0H
         MVC   HEADVOL,VOLUME
         MVC   HEADTIME,TYEAR      Date and time, without the seconds
         L     6,ATERMOUT
         MVC   0(1,6),OPEN
         MVI   1(6),X'1D'          Line 1
         MVI   2(6),BRIGHT
         MVC   3(79,6),HEAD
         MVI   82(6),X'1D'         Line 2
         MVI   83(6),PLAIN
         MVI   84(6),C'-'
         MVC   85(78,6),84(6)
         LA    6,163(,6)
         LA    4,TROWS
         LH    1,TNROWS
SHOWROW  MVI   0(6),X'1D'          Lines 3 to 22
         MVC   1(80,6),0(4)
         LA    6,81(,6)
         LA    4,80(,4)
         BCT   1,SHOWROW
         MVC   0(5,6),INFIELD      Line 23
         CLI   TLOG,0
         BE    SHOWFLD
         MVI   4(6),HIDDEN         A password does not show
SHOWFLD  DS    0H
         LA    6,5(,6)
         CLI   TFILL,1
         BNE   SHOWLEG
         MVI   TFILL,0
         MVC   0(77,6),TLAST
         LA    6,77(,6)
SHOWTRIM BCTR  6,0                 Without the blanks after it
         CLI   0(6),C' '
         BE    SHOWTRIM
         LA    6,1(,6)
SHOWLEG  LH    1,TNROWS            Line 24
         LA    1,3(,1)
         MH    1,H80
         BAL   10,GOTO
         MVI   0(6),X'1D'
         MVI   1(6),PLAIN
         L     1,TLEGEND
         MVC   2(79,6),0(1)
         LA    6,81(,6)
         LH    1,TNROWS
         LA    1,2(,1)
         MH    1,H80
         LA    1,3(,1)
         BAL   10,GOTO
         MVI   0(6),X'13'          The cursor
         LA    6,1(,6)
         BAL   10,SENDALL2
         L     10,SHOWRET
         BR    10
*
*  SENDALL2: send a whole new screen, the large one if we use that
*
SENDALL2 MVI   OUTCCW,X'05'        Erase, then write
         CLC   TNROWS,HNROWS
         BE    SEND
         MVI   OUTCCW,X'0D'        The same, on the large screen
         B     SEND
*
*  GOTO: add the order to go to a place. R1 = the place, counted from
*  zero at the top left. The 3270 wants it as two characters, 6 bits
*  in each.
*     Uses: R0, R1. R6 moves along.
*
GOTO     MVI   0(6),X'11'
         LR    0,1
         SRL   0,6
         STC   0,1(,6)
         N     1,LOWSIX
         STC   1,2(,6)
         TR    1(2,6),SIXBITS
         LA    6,3(,6)
         BR    10
*
*  SEND: send what is in TERMOUT, up to R6
*     Out:  TCONN = 1 if there was someone to see it
*     Uses: R1, R2, R6, R14
*
*  The orders in TERMOUT say only where a field starts, and if one can
*  type in it. If the terminal has colors, SEND makes a copy in TERMCOL
*  that also gives each field its color: white if it is bright or one
*  can type in it, and cyan for the rest.
*
SEND     CLI   TREADY,0            Someone else may be there now
         BNE   SENDNONE
         L     1,ATERMOUT
         LR    2,1
         CLI   TCOLOR,0
         BE    SENDPLAI
         L     2,ATERMCOL
SENDCOL1 CR    1,6
         BNL   SENDCOL4
         CLI   0(1),X'1D'          Does a field start here?
         BE    SENDCOL2
         MVC   0(1,2),0(1)
         LA    1,1(,1)
         LA    2,1(,2)
         B     SENDCOL1
SENDCOL2 MVC   0(6,2),CYAN         The same field, but with a color
         MVC   3(1,2),1(1)
         CLI   1(1),NUMHERE        The editor's line numbers
         BE    SENDCOL3
         TM    1(1),X'20'
         BZ    *+12                One can type here
         TM    1(1),X'08'
         BZ    *+8
         MVI   5(2),X'F7'          White
SENDCOL3 LA    1,2(,1)
         LA    2,6(,2)
         B     SENDCOL1
SENDCOL4 LR    6,2
         L     2,ATERMCOL
SENDPLAI SR    6,2
         STH   6,OUTCCW+6
         STCM  2,7,OUTCCW+1
         LA    2,OUTCCW
         L     1,TSID
         BAL   14,STARTIO
         MVI   TCONN,1
         CLI   IODONE,1
         BER   10
SENDNONE MVI   TCONN,0
         BR    10
*
*  GETKEY: wait for a key, and collect what was typed
*     Out:  KEY, and the text in TERMIN with its length in INLEN
*     Uses: R1 to R3, R6 to R9, R14
*
GETKEY   ST    10,KEYRET
         L     9,CURTERM
KEYWAIT  CLI   TATTN,0
         BNE   KEYREAD
         CLI   TREADY,0            Did they leave and come back?
         BE    KEYSLEEP
         B     KEYLOST             It may be someone else now
KEYSLEEP LCTL  0,0,CR0KEY         Sleep. The operator's interrupt key may
         LPSW  KEYPSW                stop the work: see EXTKEY
KEYAWAKE SSM   DISABLED
         CLI   TATTN,0             Read the key first: a write would make
         BNE   KEYREAD               the terminal forget it
         CLI   CONATTN,0           Is the console waiting for us?
         BE    KEYWAIT
         L     6,ATERMOUT          Then make sure that this terminal is
         MVI   0(6),UNLOCK           still there: send it nothing
         MVI   OUTCCW,X'01'
         LA    6,1(,6)
         BAL   10,SEND
         CLI   TCONN,1
         BE    KEYWAIT
*
*  They left in the middle of something. Give that up, and let the
*  console have its turn.
*
KEYLOST  XC    CURTERM,CURTERM
         XC    LASTOWN,LASTOWN
         MVI   STEPRES,3
         LCTL  0,0,CR0NONE
         LA    2,LOSTMSG-MSGS
         LA    3,L'LOSTMSG
         B     SAYDONE
KEYREAD  MVI   TATTN,0
         STCK  STOPWORK            Pressing a key locks the keyboard. See
         L     1,STOPWORK            TERMOPEN for what happens then.
         LA    1,1(,1)
         ST    1,STOPWORK
         SCKC  STOPWORK
         L     1,ATERMIN
         XC    0(256,1),0(1)
         LA    2,INCCW
         CLI   FULL,0
         BE    KEYSTART
         LA    2,ALLCCW            The editor wants the whole screen
KEYSTART L     1,TSID
         BAL   14,STARTIO
         LA    1,4095
         LA    1,1(,1)
         SH    1,IORESID
         ST    1,INLEN
         L     1,ATERMIN
         MVC   KEY,0(1)
         CLI   IODONE,1
         BE    KEYEXIT
         MVI   TCONN,0             They left
KEYNONE  MVI   KEY,X'60'
KEYEXIT  L     10,KEYRET
         BR    10
*
*  TERMSTOP: a key was pressed while a program is running
*     Out:  R3 = 1 if it says stop, and otherwise 0
*  TERMOPEN: a program has been running for a second. Unlock the keyboard,
*  so that there is a way to stop it.
*     Out:  R3 = 0
*
TERMSTOP ST    14,TERMRET
         BAL   10,GETKEY
         LA    3,1
         ST    3,TERMREGS+12
         CLI   KEY,KEYPF3
         BE    STOPEXIT
         CLI   KEY,KEYPA1
         BE    STOPEXIT
         B     STOPOPEN
TERMOPEN ST    14,TERMRET
STOPOPEN SR    3,3
         ST    3,TERMREGS+12
         SCKC  NEVER               No more alarms until the next key
         L     9,CURTERM
         LTR   9,9
         BZ    STOPEXIT            The console needs no unlocking
         L     6,ATERMOUT
         MVI   0(6),UNLOCK
         MVI   OUTCCW,X'01'        Write nothing but that
         LA    6,1(,6)
         BAL   10,SEND
STOPEXIT L     14,TERMRET
         BR    14
*
*  TERMFULL: show a screen that the editor has made in TERMOUT, and
*  wait for a key
*     In:   R6 = just past the end of it
*     Out:  R3 = how much came back. In TERMIN: the key, two characters
*           for the place of the cursor, and the whole screen.
*
TERMFULL ST    14,TERMRET
         L     9,CURTERM
         MVI   TATTN,0
         BAL   10,SENDALL2
         MVI   FULL,1
         BAL   10,GETKEY
         MVI   FULL,0
         L     1,ATERMIN
         MVC   0(1,1),KEY
         L     3,INLEN
         ST    3,TERMREGS+12
         L     14,TERMRET
         BR    14
*
*  SIZE: ask the terminal how many lines it can show, and if it has
*  colors
*     Out:  TNROWS, TCOLOR
*     Uses: R0 to R3, R14
*
SIZE     ST    10,SIZERET
         MVC   TNROWS,HNROWS
         MVI   TCOLOR,0
         MVI   TATTN,0
         LA    2,ASKCCW
         L     1,TSID
         BAL   14,STARTIO
         CLI   IODONE,1
         BNE   SIZEEXIT            It does not know the question
         STCK  ASKTIME
         L     3,ASKTIME
         LA    3,2(,3)             This counts seconds, more or less
SIZEWAIT SSM   IOALLOW
         SSM   DISABLED
         CLI   TATTN,0
         BNE   SIZEREAD
         STCK  ASKTIME
         C     3,ASKTIME
         BH    SIZEWAIT
         B     SIZEEXIT            No answer
SIZEREAD MVI   TATTN,0
         LA    2,INCCW
         L     1,TSID
         BAL   14,STARTIO
         CLI   IODONE,1
         BNE   SIZEEXIT
         LA    3,4095
         LA    3,1(,3)
         SH    3,IORESID           R3 = characters left
         L     1,ATERMIN           R1 = where we are
         CLI   0(1),X'88'          An answer, or just a key?
         BNE   SIZEEXIT
         LA    1,1(,1)
         BCTR  3,0
*
*  The answer has several parts. Each begins with its length, then 81
*  and what it is about. 81 again is the size of the screen, and 86 is
*  about colors.
*
SIZEPART C     3,TWELVE
         BL    SIZEEXIT
         CLC   2(2,1),SIZEMARK
         BE    SIZEGOT
         CLC   2(2,1),COLRMARK
         BNE   SIZENEXT
         MVI   TCOLOR,1
SIZENEXT MVC   HALFWORK,0(1)
         LH    0,HALFWORK
         LTR   0,0
         BNP   SIZEEXIT
         AR    1,0
         SR    3,0
         B     SIZEPART
SIZEGOT  MVC   HALFWORK,6(1)       Characters in a line
         CLC   HALFWORK,H80
         BNE   SIZENEXT
         MVC   HALFWORK,8(1)       Lines
         LH    2,HALFWORK
         S     2,FOUR
         CH    2,HNROWS
         BNH   SIZENEXT
         CH    2,HMAXROWS
         BNH   SIZESET
         LH    2,HMAXROWS
SIZESET  STH   2,TNROWS
         B     SIZENEXT
SIZEEXIT CLC   TROW,TNROWS
         BNH   SIZEOVER
         BAL   10,WIPE             There is less room now
SIZEOVER L     10,SIZERET
         BR    10
*
*  GETTEXT: take the text out of what GETKEY collected
*     The 3270 sends the key, two characters for the place of the
*     cursor, an order and place (11 xx), and then the text itself.
*     Out:  INBUF, padded with blanks, and R3 = its length
*     Uses: R1, R2
*
GETTEXT  MVI   INBUF,C' '
         MVC   INBUF+1(87),INBUF
         L     3,INLEN
         S     3,SIX
         BNP   TEXTNONE
         L     1,ATERMIN
         BCTR  3,0
         EX    3,TEXTMOVE
         LA    1,INBUF
         LA    2,80
TEXTNEXT CLI   0(1),C' '
         BNL   TEXTGOOD
         MVI   0(1),C' '
TEXTGOOD LA    1,1(,1)
         BCT   2,TEXTNEXT
         LA    3,80                Leave off the blanks at the end
TEXTTRIM BCTR  1,0
         CLI   0(1),C' '
         BNER  10
         BCT   3,TEXTTRIM
         BR    10
TEXTNONE SR    3,3
         BR    10
TEXTMOVE MVC   INBUF(0),6(1)
*
*  WIPE: clear the text
*     Uses: R1, R7
*
WIPE     XC    TROW,TROW
         XC    THINT,THINT
         XC    TLINES,TLINES
         LA    1,TROWS
         LA    7,MAXROWS
WIPEROW  MVI   0(1),PLAIN
         MVC   1(79,1),BLANKS80
         LA    1,80(,1)
         BCT   7,WIPEROW
         BR    10
*
*  WELCOME: the first screen
*
WELCOME  ST    10,WELRET
         BAL   10,WIPE
         MVI   ATTR,PLAIN
         LH    1,TNROWS            Leave half of the free lines above
         LA    0,NLOGO+3
         SR    1,0
         SRL   1,1
         STH   1,TROW
         MVI   THINT+1,1           This is the logon screen
         L     7,ALOGO
         LA    8,NLOGO
WELNEXT  STM   7,8,PUTREGS
         LA    3,L'LOGO
         BAL   10,ADDROW
         LM    7,8,PUTREGS
         LA    7,L'LOGO(,7)
         BCT   8,WELNEXT
         BAL   11,TERMNAME
         LR    7,2
         BAL   10,ADDROW
         LH    1,TROW              TASKSHOW fills this line. Messages
         STH   1,THINT               come below it, after a line for
         LA    1,3(,1)             the guest and an empty one.
         STH   1,TROW
         L     10,WELRET
         BR    10
*
*  TERMNAME: R2 and R3 = the message with the terminal's number in it
*
TERMNAME ST    11,NAMERET
         MVC   FNAME,BLANKS80
         MVC   FNAME(4),TNUMBER
         LA    2,TERMMSG-MSGS
         LA    3,L'TERMMSG
         BAL   11,ADDNAME
         L     11,NAMERET
         BR    11
*
*  LOGTERM: note in the log that a terminal is here, if it is
*
LOGTERM  L     9,CURTERM
         CLI   TCONN,1
         BNER  10
         BAL   11,TERMNAME
         BAL   14,LOGADD
         BR    10
         DROP  9
*
KEYENTER EQU   X'7D'               What the keys send
KEYCLEAR EQU   X'6D'
KEYPF1   EQU   X'F1'
KEYPF3   EQU   X'F3'
KEYPF4   EQU   X'F4'
KEYPA1   EQU   X'6C'
KEYPF12  EQU   X'7C'
PLAIN    EQU   X'F0'               Attributes: no typing here,
BRIGHT   EQU   X'F8'                 and the same but bright
HIDDEN   EQU   X'4D'               Typing allowed, but not to be seen
KEEPLOCK EQU   X'C1'               Keep the keyboard locked,
UNLOCK   EQU   X'C2'                 or unlock it
         DS    0D
KEYPSW   DC    X'030A0000',A(KEYAWAKE+X'80000000')  Sleep, all allowed
OUTCCW   DC    X'05',AL3(TERMOUT),X'20000000'
INCCW    DC    X'06',AL3(TERMIN),X'20001000'   Read what was typed
ALLCCW   DC    X'02',AL3(TERMIN),X'20001000'   Read the whole screen
ASKCCW   DC    X'11',AL3(ASKSIZE),X'20000005'  Ask about it
ASKSIZE  DC    X'000501FF02'
CYAN     DC    X'2902C0F042F5'     Start a field, with two properties
SIZEMARK DC    X'8181'
COLRMARK DC    X'8186'
FULL     DC    X'00'               1 if the editor has the screen
         DS    0D
ASKTIME  DC    XL8'00'
STOPWORK DC    XL8'00'
NEVER    DC    8X'FF'
SIZERET  DC    F'0'
AEDLOST  DC    A(EDLOST)
AEDMSG   DC    A(EDMSG)
AEDFAIL  DC    A(EDFAIL)
HALFWORK DC    H'0'
HMAXROWS DC    AL2(MAXROWS)
INITREGS DC    2F'0'
PUTREGS  DC    2F'0'
TERMRET  DC    F'0'
MORERET  DC    F'0'
SENDRET  DC    F'0'
SHOWRET  DC    F'0'
KEYRET   DC    F'0'
NAMERET  DC    F'0'
WELRET   DC    F'0'
ATERMOUT DC    A(TERMOUT)
ATERMCOL DC    A(TERMCOL)
ALOGO    DC    A(LOGO)
ALEGRUN  DC    A(LEGRUN)
ALEGHALT DC    A(LEGHALT)
ATERMIN  DC    A(TERMIN)
INLEN    DC    F'0'
ROWTEXT  DC    F'79'
SIX      DC    F'6'
LOWSIX   DC    X'0000003F'
HOLDWORK DC    XL8'00'
HNROWS   DC    AL2(NROWS)
H80      DC    H'80'
H79      DC    H'79'
TERMDEVS DC    X'0200020102020203'  The device numbers of the 3270s
KEY      DC    X'00'
ATTR     DC    X'00'
OPEN     DC    X'00'
MOVED    DC    X'00'
INFIELD  DC    X'1DF86E1DC1'       A bright >, then a place to type
HELPWORD DC    C'HELP'
TASKUSER DC    C'USER: '
ECHO     DC    CL80' '
SIXBITS  DC    X'40C1C2C3C4C5C6C7C8C94A4B4C4D4E4F'
         DC    X'50D1D2D3D4D5D6D7D8D95A5B5C5D5E5F'
         DC    X'6061E2E3E4E5E6E7E8E96A6B6C6D6E6F'
         DC    X'F0F1F2F3F4F5F6F7F8F97A7B7C7D7E7F'
HEAD     DC    CL80' '
         ORG   HEAD
         DC    C' PICO/OS     Terminal '
HEADTERM DC    CL4' '
         DC    C'     Volume '
HEADVOL  DC    CL6' '
         DC    C'    '
HEADUSER DC    CL8' '
         ORG   HEAD+61
HEADTIME DC    CL17' '
         ORG   HEAD+80
LEGASK   DC    CL36' Enter = Run command   PF1 = Help'
         DC    CL43'PF4 = Clear screen   PF12 = Last command'
LEGNAME  DC    CL79' Type your user name, then press Enter'
LEGPASS  DC    CL79' Type your password. It does not show.    PF3 = Cancel'
         DC    CL79' Type a new password. It does not show.    PF3 = Cancel'
         DC    CL79' Type the same password once more.    PF3 = Cancel'
         DC    CL79' Type your old password. It does not show.    PF3 = Cancel'
LEGTEXT  DC    CL79' Enter = Send this line    PF3 = End'
LEGMORE  DC    CL79' MORE...    Enter = Go on    PF3 = Skip the rest'
LEGHALT  DC    CL79' PICO/OS has stopped. IPL it again to go on.'
LEGRUN   DC    CL79' Running.   PF3 = Stop the program'
LOGO     DS    0CL61
         DC    CL61'        PPPP   III   CCC   OOO      /   OOO    SSSS'
         DC    CL61'        P   P   I   C   C O   O    /   O   O  S'
         DC    CL61'        PPPP    I   C     O   O   /    O   O   SSS'
         DC    CL61'        P       I   C   C O   O  /     O   O      S'
         DC    CL61'        P      III   CCC   OOO  /       OOO   SSSS'
         DC    CL61' '
         DC    CL61'Personal Interactive Control Operating System for IBM ESA/390'
         DC    CL61'            PIE: the PICO Interactive Environment'
         DC    CL61' '
NLOGO    EQU   (*-LOGO)/L'LOGO
         DROP  5
*
* ---------------------------------------------------------------------
*  EDITADM: Edit Administration, the full-screen editor
*
*  R5 and R4 are the bases, 4096 bytes apart. The text is in
*  memory as lines of 80 characters at EDLINES, each with a few notes in
*  front (see EDLINE). EDTAB holds the address of every line, in the
*  order of the text, so that moving a line only means moving its
*  address. Entry 0 is the marker "Top of text", and the entry after
*  the last line is "End of text".
*
*  The screen, when it has 24 lines:
*     1       the name of the file, and which lines we see
*     2       a rule, or a message
*     3-22    the text, with line numbers that one can type over
*     23      where to type commands
*     24      the keys
*
*  Subroutines return through R10, and the small ones that those use
*  through R14 or R11.
* ---------------------------------------------------------------------
*
*  EDIT name. We come here from the command table, so R6 is our address.
*  The core's own routines need R4 to R6 for now, so R7 is the base.
*
         DS    0D
CMDEDIT  LR    7,6
         USING CMDEDIT,7
         CLC   CURTERM,ZERO
         BE    ED3270
EDSKIP   LTR   5,5                 Is there a name?
         BNP   EDNONAME
         CLI   0(4),C' '
         BNE   EDNAMED
         LA    4,1(,4)
         BCTR  5,0
         B     EDSKIP
EDNONAME CLC   EDUSER,OWNER        Someone else's text is not for them
         BNE   EDNOTXT
         CLI   EDLEFT,0            No. Go on with the last text?
         BNE   EDRESUME
EDNOTXT  LA    2,MUSE-MSGS
         LA    3,L'MUSE
         B     SAYDONE
ED3270   LA    2,M3270-MSGS
         LA    3,L'M3270
         B     SAYDONE
EDRESUME LM    4,5,EDBASES
         USING EDITADM,5
         USING EDITADM+4096,4
         MVC   EDMSG,BLANKS80
         BAL   10,EDSIZE
         MVI   EDSTATE,1
         B     EDLOOP
EDNAMED  CLI   EDLEFT,2            Is there a text that was not saved?
         BNE   EDOPEN
         MVI   EDLEFT,1            Warn just once
         CLC   EDUSER,OWNER
         BNE   EDOTHER
         LM    4,5,EDBASES
         MVC   FNAME,EDNAME
         LA    2,MWAITING-MSGS
         LA    3,L'MWAITING
         B     SAYNAME
EDOTHER  LA    2,MSOMEONE-MSGS
         LA    3,L'MSOMEONE
         B     SAYDONE
EDOPEN   MVC   DEFTYPE,TTEXT
         BAL   11,OPENLIST
         BAL   11,NEEDNAME
         CLI   NAMEPROG,0
         BNE   SAVEPROG
         CLC   FNAME,LOGFILE       The system writes that one itself
         BE    SYSFILE
         MVC   RECOVER,EDNOMEM     Is there enough memory? If not, the
         L     1,EDMEMEND            machine sends us to EDNOROOM
         IC    0,0(,1)
         XC    RECOVER,RECOVER
         BAL   11,FINDFILE
         MVI   EDLEFT,0
         MVC   EDUSER,OWNER
         LM    4,5,EDBASES
         MVC   EDNAME,FNAME
         LTR   9,9
         BZ    EDEMPTY
         USING FILE,9
         CLI   FILETYPE,2
         BE    SYSFILE
         CLI   FILETYPE,0
         BNE   SHOWPROG
         MVI   LOCFILE,X'06'
         MVI   FMOVE,X'42'
         BAL   11,FILEIO
         BAL   10,EDCLEAR
         L     6,AFILEBUF          R6 = the next line of the file
         LR    8,6
         A     8,FILEBYTS          R8 = its end
         DROP  9
EDREAD   CR    6,8
         BNL   EDREADY
         SR    3,3
         IC    3,0(,6)             The length byte
         C     3,EIGHTY
         BH    EDLONG
         L     1,NLINES
         C     1,EDMOST
         BNL   EDMANY
         BAL   14,EDNEW
         L     9,NLINES            Put it at the end
         LA    9,1(,9)
         ST    9,NLINES
         SLL   9,2
         A     9,ATAB
         ST    2,0(,9)
         USING EDLINE,2
         LTR   1,3
         BZ    EDREADN
         BCTR  1,0
         EX    1,EDREADMV
         DROP  2
EDREADN  LA    6,1(3,6)
         B     EDREAD
EDREADMV MVC   LTEXT-EDLINE(0,2),1(6)
EDREADY  BAL   14,EDEND
         LA    1,1                 Begin at the first line
         ST    1,TOPLINE
         ST    1,CURLINE
         MVI   EDSTATE,1
         B     EDLOOP
EDEMPTY  BAL   10,EDCLEAR
         BAL   14,EDEND
         SR    1,1
         BAL   11,EDINS1    One line to start with
         MVC   EDMSG(L'MNEW),MNEW
         MVI   EDSTATE,1
         B     EDLOOP
EDLONG   LA    2,MLONGLN-MSGS
         LA    3,L'MLONGLN
         B     SAYDONE
EDMANY   LA    2,MMANY-MSGS
         LA    3,L'MMANY
         B     SAYDONE
EDNOROOM DS    0H
         LA    2,MNOMEM-MSGS
         LA    3,L'MNOMEM
         B     SAYDONE
         DS    0F
EDBASES  DC    A(EDITADM+4096),A(EDITADM)
EDNOMEM  DC    A(EDNOROOM+X'80000000')
EDMEMEND DC    A(EDTEMP+X'10000')
         DROP  4,5,7
*
*  From here on R5 and R4 are the bases
*
         DS    0D
EDITADM  DS    0H
         USING EDITADM,5
         USING EDITADM+4096,4
*
*  The main loop: show the screen, wait for a key, do what it asks
*
EDLOOP   BAL   10,EDDRAW
         L     1,ATIN
         MVC   EDKEY,0(1)
         CLI   EDKEY,KEYCLEAR      The screen is empty: show it again
         BE    EDLOOP
         CLI   EDKEY,X'60'         So too if they left and came back
         BE    EDLOOP
         MVC   EDMSG,BLANKS80
         MVC   CURLINE,MINUSONE
         BAL   10,EDTAKE           Take in what was typed
         BAL   10,EDNOTECU         Remember the cursor's place
         BAL   10,EDFRESH          See to lines that were inserted
         MVI   EDSTOP,0
         BAL   10,EDMARKS          Do the line commands
         CLI   EDKEY,KEYENTER
         BE    EDCMD
         CLI   EDKEY,KEYPF1
         BE    EDHELP
         CLI   EDKEY,KEYPF12
         BE    EDJUMP
         CLI   EDSTOP,2            A mistake? Then nothing else.
         BE    EDLOOP
         CLI   EDKEY,KEYPF3
         BE    EDENDCMD
         CLI   EDKEY,X'F5'
         BE    EDAGAIN
         CLI   EDKEY,X'F6'
         BE    EDCHNEXT
         CLI   EDKEY,X'F7'
         BE    EDUP
         CLI   EDKEY,X'F8'
         BE    EDDOWN
         CLI   EDKEY,X'7A'         PF10
         BE    EDLEFTC
         CLI   EDKEY,X'7B'         PF11
         BE    EDRIGHT
         B     EDLOOP
EDUP     L     1,TOPLINE           Leave one line of the old screen
         SH    1,EDROWS
         LA    1,1(,1)
         ST    1,TOPLINE
         B     EDLOOP
EDDOWN   L     1,TOPLINE
         AH    1,EDROWS
         BCTR  1,0
         ST    1,TOPLINE
         B     EDLOOP
EDLEFTC  MVC   EDCOL,ZERO
         B     EDLOOP
EDRIGHT  MVC   EDCOL,EIGHT
         B     EDLOOP
*
*  PF12: from the text to the command line, and back to the same place
*
EDJUMP   MVC   CURLINE,MINUSONE
         LH    1,EDROWS
         LA    1,2(,1)
         MH    1,EDH80             R1 = where the command line begins
         C     1,EDCUR
         MVC   EDCUR,MINUSONE
         BH    EDLOOP              From the text: go to the command line
         L     1,TOPLINE           The first line of text we can see
         LTR   1,1
         BNZ   *+8
         LA    1,1
         MVC   CURLINE,NLINES
         C     1,NLINES
         BH    EDJUMP1             No lines at all: stay here
         ST    1,CURLINE
         L     1,EDLASTC           Where were they last?
         LTR   1,1
         BM    EDLOOP
         SR    0,0
         D     0,EIGHTY            R1 = which row
         BCTR  1,0
         BCTR  1,0
         A     1,TOPLINE           R1 = which line
         LTR   1,1
         BNP   EDLOOP
         C     1,NLINES
         BH    EDLOOP              That one is gone: the first will do
         MVC   EDCUR,EDLASTC
EDJUMP1  MVC   CURLINE,MINUSONE
         B     EDLOOP
*
*  A command on the command line
*
EDCMD    LA    1,EDLINEIN          Step over blanks, and over a slash
         LA    2,L'EDLINEIN
EDCMD1   CLI   0(1),C' '
         BE    EDCMD2
         CLI   0(1),C'/'
         BNE   EDCMD3
EDCMD2   LA    1,1(,1)
         BCT   2,EDCMD1
         B     EDLOOP              Nothing there
EDCMD3   LR    8,1                 R8 = the command, R9 = what is left
         LR    9,2
         TM    0(8),X'F0'          A number means: go to that line
         BO    EDNUMBER
         MVC   EDVERB,BLANKS80
         LA    3,EDVERB
         LA    6,8
EDCMD4   CLI   0(8),C' '
         BE    EDCMD5
         LTR   6,6
         BZ    EDUNKN
         MVC   0(1,3),0(8)
         OI    0(3),X'40'          In capitals
         LA    3,1(,3)
         BCTR  6,0
         LA    8,1(,8)
         BCT   9,EDCMD4
EDCMD5   LA    1,EDCMDS
         LA    2,NEDCMDS
EDCMD6   CLC   EDVERB,0(1)
         BE    EDCMD7
         LA    1,L'EDCMDS(,1)
         BCT   2,EDCMD6
EDUNKN   LA    2,MUNKN             Leave it there to be corrected
         LA    3,L'MUNKN
EDSAY    BAL   14,EDSETMSG
         B     EDLOOP
EDCMD7   CLI   EDSTOP,2            After a mistake only these work:
         BNE   EDCMD8                RESET, CANCEL, HELP
         LA    2,EDCMDS+3*L'EDCMDS
         CR    1,2
         BNL   EDLOOP
EDCMD8   LH    1,8(,1)
         B     EDITADM(1)
EDNUMBER CLI   EDSTOP,2
         BE    EDLOOP
         SR    1,1
         LA    3,6
EDNUM1   CLI   0(8),C'0'
         BL    EDNUM2
         MH    1,TENH
         SR    2,2
         IC    2,0(,8)
         N     2,EDDIGIT
         AR    1,2
         LA    8,1(,8)
         BCTR  9,0
         BCT   3,EDNUM1
EDNUM2   C     1,NLINES
         BNH   EDNUM3
         L     1,NLINES
EDNUM3   ST    1,TOPLINE
         B     EDDONE
EDTOP    MVC   TOPLINE,ZERO
         B     EDDONE
EDBOTTOM MVC   TOPLINE,NLINES      EDDRAW moves it back if need be
         L     1,NLINES
         SH    1,EDROWS
         LA    1,2(,1)
         ST    1,TOPLINE
EDDONE   MVC   EDLINEIN,BLANKS80   It is done, so wipe it
         MVC   EDCUR,MINUSONE      The cursor goes to its start
         B     EDLOOP
EDRESET  L     6,ATAB              Forget all line commands
         L     7,NLINES
         LA    7,2(,7)
         USING EDLINE,2
EDRESET1 L     2,0(,6)
         MVI   LMARK,0
         LA    6,4(,6)
         BCT   7,EDRESET1
         DROP  2
         MVC   EDMSG,BLANKS80
         B     EDDONE
*
*  HELP: a screen of its own, until a key is pressed. The text is an
*  ordinary file.
*
EDHELP   MVI   EDSTATE,2           If this goes wrong, go on at EDFAIL
         MVC   FNAME,EDHFILE
         BAL   11,OPENLIST
         BAL   11,FINDFILE
         LR    2,9
         L     4,EDBASES2
         LTR   9,2
         BZ    EDHNONE
         MVI   LOCFILE,X'06'
         MVI   FMOVE,X'42'
         BAL   11,FILEIO
         MVI   EDSTATE,1
         L     7,AFILEBUF          R7 = the next line
         L     8,FILEBYTS-FILE(9)
         AR    8,7                 R8 = the end
         L     6,ATOUT
         MVI   0(6),X'C3'
         LA    6,1(,6)
         LH    11,EDROWS
         LA    11,4(,11)           R11 = room on the screen
         SR    9,9                 R9 = the place on the screen
EDHELP1  CR    7,8
         BNL   EDHELP3
         LR    1,9
         BAL   10,EDGOTO
         MVI   0(6),X'1D'
         MVI   1(6),PLAIN
         LA    6,2(,6)
         SR    3,3
         IC    3,0(,7)
         LTR   1,3
         BZ    EDHELP2
         C     3,F72               Longer ones do not fit
         BNH   *+8
         LA    1,72
         BCTR  1,0
         EX    1,EDHMOVE
         LA    6,1(1,6)
EDHELP2  LA    7,1(3,7)
         LA    9,80(,9)
         BCT   11,EDHELP1
EDHELP3  BAL   14,EDSHOW
         B     EDDONE
EDHMOVE  MVC   0(0,6),1(7)
EDHNONE  MVI   EDSTATE,1
         LA    2,MNOHELP
         LA    3,L'MNOHELP
         B     EDSAYX
*
*  SAVE, END and CANCEL
*
EDSAVCMD CLI   EDSTOP,0
         BNE   EDLOOP
         MVI   EDENDING,0
         B     EDWRITE
EDENDCMD CLI   EDSTOP,0            Line commands that are not finished?
         BNE   EDLOOP
         MVI   EDENDING,1
         CLI   EDCHNG,0
         BNE   EDWRITE
         MVI   EDLEFT,0
         LA    2,MSAME
         LA    3,L'MSAME
EDEXIT   MVI   EDSTATE,0
         BAL   10,PRINT
         B     PROMPT
EDCANCEL MVI   EDLEFT,0
         MVC   EDLINEIN,BLANKS80   Or EDIT alone would find it there
         LA    2,MSAME
         LA    3,L'MSAME
         CLI   EDCHNG,0
         BE    EDEXIT
         MVI   EDLEFT,1
         LA    2,MCANCEL
         LA    3,L'MCANCEL
         B     EDEXIT
*
*  Put the lines together in FILEBUF, without the blanks at their ends
*
EDWRITE  L     2,AFILEBUF          Clear it first
         L     3,FILEMAX
         SR    6,6
         SR    7,7
         MVCL  2,6
         L     6,ATAB
         L     8,NLINES
         L     9,AFILEBUF          R9 = where the next one goes
         LTR   8,8
         BZ    EDWRITE4
         USING EDLINE,2
EDWRITE1 LA    6,4(,6)
         L     2,0(,6)
         LA    1,LTEXT
         BAL   14,EDTRIM
         LA    1,1(3,9)            Would it still fit?
         S     1,AFILEBUF
         C     1,FILEMAX
         BH    EDTOOBIG
         STC   3,0(,9)
         LTR   1,3
         BZ    EDWRITE3
         BCTR  1,0
         EX    1,EDWRITMV
EDWRITE3 LA    9,1(3,9)
         BCT   8,EDWRITE1
         DROP  2
EDWRITE4 S     9,AFILEBUF
         ST    9,EDBYTES
         MVI   EDSTATE,2           Messages now come to EDMSG, and if it
*                                    fails we go on at EDFAIL
         BZ    SAVENONE            Nothing at all
         MVC   FNAME,EDNAME
         BAL   11,OPENLIST
         BAL   11,FINDFILE
         ST    9,OLDENTRY
         LTR   9,9
         BNZ   EDWRITE5
         BAL   11,FINDFREE
         LTR   9,9
         BZ    LISTFULL
EDWRITE5 L     4,EDBASES2
         L     7,EDBYTES
         MVI   NEWTYPE,0
         BAL   11,PUTFILE
         LA    2,SAVEDMSG-MSGS
         LA    3,L'SAVEDMSG
         BAL   11,ADDNAME
         BAL   10,TELLABS
         BALR  6,0
         USING *,6
         LM    4,5,EDBASES2
         DROP  6
         MVI   EDSTATE,1
         MVI   EDCHNG,0
         CLI   EDENDING,0
         BE    EDDONE
         MVI   EDLEFT,0
         LA    2,EDMSG
         LA    3,L'EDMSG
         B     EDEXIT
EDWRITMV MVC   1(0,9),LTEXT-EDLINE(2)
EDTOOBIG LA    2,MBIG
         LA    3,L'MBIG
         B     EDSAYX
         DS    0F
EDBASES2 DC    A(EDITADM+4096),A(EDITADM)
*
*  EDFAIL: saving went wrong. TERMASK sends us here, and the reason is
*  in EDMSG. R6 is our address.
*
         USING EDFAIL,6
EDFAIL   L     4,EDFBASE
         L     5,EDFBASE+4
         DROP  6
         MVI   EDSTATE,1
         B     EDLOOP
         DS    0F
EDFBASE  DC    A(EDITADM+4096),A(EDITADM)
*
*  EDTAKE: take in the screen as the operator left it
*
*  First spread it out in EDSCR, one byte for each place on the screen.
*  Where a field starts there is its attribute, which ends in a 1 if
*  the operator typed in it.
*
EDTAKE   ST    10,EDRET
         L     6,ASCR
         L     7,EDSCRLEN
         SR    0,0
         SR    1,1
         LR    2,6
         LR    3,7
         MVCL  2,0
         L     1,ATIN
         LR    2,1
         A     2,EDINLEN           R2 = the end of what came back
         BAL   14,EDCURSOR
         LA    1,3(,1)
         LR    3,6
         AR    3,7                 R3 = the end of the room
EDTAKE1  CR    1,2
         BNL   EDTAKE3
         CR    6,3
         BNL   EDTAKE3
         CLI   0(1),X'1D'
         BNE   EDTAKE2
         LA    1,1(,1)
EDTAKE2  MVC   0(1,6),0(1)
         LA    1,1(,1)
         LA    6,1(,6)
         B     EDTAKE1
*
*  Then go through the lines
*
EDTAKE3  L     6,ASCR
         LA    6,160(,6)           R6 = this line on the screen
         L     7,TOPLINE           R7 = its number
         LH    8,EDROWS            R8 = lines still to do
         L     9,ADISP             R9 = the line number as we showed it
EDTAKE4  L     1,NLINES
         LA    1,1(,1)
         CR    7,1
         BH    EDTAKE9
         LR    1,7
         BAL   14,EDADDR
         USING EDLINE,2
         TM    0(6),X'01'          Did they type over the number?
         BZ    EDTAKE5
         BAL   10,EDPARSE
EDTAKE5  TM    7(6),X'01'          Or in the text?
         BZ    EDTAKE8
         LTR   7,7                 The markers have no text
         BZ    EDTAKE8
         C     7,NLINES
         BH    EDTAKE8
         LA    1,8(,6)
         LA    3,72
EDTAKE6  CLI   0(1),C' '           An empty place becomes a blank
         BNL   EDTAKE7
         MVI   0(1),C' '
EDTAKE7  LA    1,1(,1)
         BCT   3,EDTAKE6
         CLI   LNEW,0
         BE    *+8
         MVI   LNEW,2              It is in use now
         LA    1,LTEXT
         A     1,EDCOL
         CLC   0(72,1),8(6)
         BE    EDTAKE8
         MVC   0(72,1),8(6)
         MVI   EDCHNG,1
         DROP  2
EDTAKE8  LA    7,1(,7)
         LA    6,80(,6)
         LA    9,6(,9)
         BCT   8,EDTAKE4
EDTAKE9  LH    1,EDROWS            And last the command line
         LA    1,2(,1)
         MH    1,EDH80
         A     1,ASCR
         MVC   EDLINEIN,3(1)
         LA    1,EDLINEIN
         LA    3,L'EDLINEIN
EDTAKEA  CLI   0(1),C' '
         BNL   *+8
         MVI   0(1),C' '
         LA    1,1(,1)
         BCT   3,EDTAKEA
         L     10,EDRET
         BR    10
*
*  EDPARSE: understand a line command
*     In:   R2 = the line, R6 = it on the screen, R9 = the line number
*           we showed there, and EDCUR = the cursor
*     Uses: R0, R1, R3, R11. Returns through R10.
*
*  They type over the number, so what follows may be the rest of that.
*  A digit counts if it differs from the one we showed, or if it is to
*  the left of the cursor, or of another digit that counts.
*
         USING EDLINE,2
EDPARSE  MVI   LMARK,0
         MVC   LCMD,BLANKS80
         XC    LCNT,LCNT
         LR    11,6                R11 = end of what counts
         LA    3,6
EDPARS1  LR    1,6
         AR    1,3
         IC    0,0(,1)
         LR    14,9
         AR    14,3
         BCTR  14,0
         CLM   0,1,0(14)
         BNE   EDPARS2
         BCT   3,EDPARS1
         LR    1,6
EDPARS2  LA    11,1(,1)
         L     1,EDCUR             The cursor, if it is in here
         A     1,ASCR
         LR    3,1
         SR    3,6
         C     3,SEVENF
         BNL   EDPARS3
         CR    1,11
         BNH   EDPARS3
         LR    11,1
EDPARS3  LA    1,1(,6)             Now find the letters
EDPARS4  CR    1,11
         BNLR  10                  There are none: no command
         CLI   0(1),C'9'
         BH    EDPARS5
         CLI   0(1),C'0'
         BNL   EDPARS5
         CLI   0(1),X'81'
         BNL   EDPARS6
EDPARS5  LA    1,1(,1)
         B     EDPARS4
EDPARS6  MVI   LMARK,1
         MVC   LCMD(1),0(1)
         LA    1,1(,1)
         CR    1,11
         BNL   EDPARS7
         CLI   0(1),X'81'
         BL    EDPARS7
         CLI   0(1),C'0'
         BNL   EDPARS7
         MVC   LCMD+1(1),0(1)
         LA    1,1(,1)
EDPARS7  OC    LCMD,BLANKS80       In capitals
         SR    3,3
EDPARS8  CR    1,11
         BNL   EDPARS9
         CLI   0(1),C'0'
         BL    EDPARS9
         CLI   0(1),C'9'
         BH    EDPARS9
         MH    3,TENH
         SR    0,0
         IC    0,0(,1)
         N     0,EDDIGIT
         AR    3,0
         LA    1,1(,1)
         B     EDPARS8
EDPARS9  ST    3,LCNT
         BR    10
         DROP  2
*
*  EDCURSOR: work out where the cursor was: EDCUR = its place
*     In:   R1 = what came back. Uses R0, R3. Returns through R14.
*
EDCURSOR SR    3,3
         IC    3,1(,1)
         N     3,LOW6
         SLL   3,6
         SR    0,0
         IC    0,2(,1)
         N     0,LOW6
         AR    3,0
         ST    3,EDCUR
         BR    14
*
*  EDNOTECU: if the cursor was in the text, remember where
*     Uses: R1, R2. Returns through R10.
*
EDNOTECU L     2,EDCUR
         C     2,TWOROWS
         BLR   10
         LH    1,EDROWS
         LA    1,2(,1)
         MH    1,EDH80
         CR    2,1
         BNLR  10
         ST    2,EDLASTC
         BR    10
*
*  EDFRESH: a line that was inserted and has text now is a normal one.
*  If it is still empty, it goes away again, unless they only looked at
*  another part. After the last one that was filled in comes another,
*  so that one can go on typing.
*
EDFRESH  ST    10,EDRET
         SR    0,0
         ST    0,EDCONT            Zero: we need not add a line
         L     7,NLINES
EDFRESH1 LTR   7,7
         BNP   EDFRESH8
         LR    1,7
         BAL   14,EDADDR
         USING EDLINE,2
         CLI   LNEW,0
         BE    EDFRESH7
         CLI   LNEW,2
         BE    EDFRESH3
         CLI   EDKEY,X'F7'         PF7 and PF8, PF10 and PF11
         BE    EDFRESH7
         CLI   EDKEY,X'F8'
         BE    EDFRESH7
         CLI   EDKEY,X'7A'
         BE    EDFRESH7
         CLI   EDKEY,X'7B'
         BE    EDFRESH7
         CLI   EDKEY,KEYPF12
         BE    EDFRESH7
         CLI   LMARK,0             Did they give it a line command?
         BNE   EDFRESH2
         LR    1,7
         LR    2,7
         BAL   11,EDDEL
         MVC   EDCUR,MINUSONE      Done typing: on to the command line
         L     1,EDCONT
         LTR   1,1
         BZ    EDFRESH7
         BCTR  1,0
         ST    1,EDCONT
         B     EDFRESH7
EDFRESH2 MVI   LNEW,0
         B     EDFRESH7
EDFRESH3 MVI   LNEW,0
         MVI   EDCHNG,1
         CLI   EDKEY,KEYENTER
         BNE   EDFRESH7
         LR    1,7                 Is the cursor in this line?
         S     1,TOPLINE
         LA    1,2(,1)
         MH    1,EDH80
         L     3,EDCUR
         SR    3,1
         BM    EDFRESH7
         C     3,EIGHTY
         BNL   EDFRESH7
         ST    7,EDCONT
EDFRESH7 BCT   7,EDFRESH1
EDFRESH8 L     1,EDCONT
         LTR   1,1
         BNZ   EDFRESH9
         CLC   NLINES,ZERO         A text without lines gets one, too
         BNE   EDFRESHX
         CLI   EDKEY,KEYENTER
         BNE   EDFRESHX
EDFRESH9 BAL   11,EDINS1
EDFRESHX L     10,EDRET
         BR    10
         DROP  2
*
*  EDINS1: insert one empty line after line R1, and put the cursor
*  there, below the first letter of the line above
*     Uses: R0 to R3, R6 to R8, R14. Returns through R11.
*
EDINS1   LA    8,1
EDINSN   ST    11,EDRET2           The same, for R8 lines
         ST    1,EDHERE
         BAL   14,EDGAP            Make room in the table
         L     6,EDHERE
         LA    6,1(,6)
         ST    6,CURLINE
         SLL   6,2
         A     6,ATAB
EDINS2   BAL   14,EDNEW
         USING EDLINE,2
         MVI   LNEW,1
         DROP  2
         ST    2,0(,6)
         LA    6,4(,6)
         BCT   8,EDINS2
         XC    CURCOL,CURCOL
         L     1,EDHERE
         LTR   1,1
         BZ    EDINS4
         BAL   14,EDADDR
         LA    1,LTEXT-EDLINE(,2)
         A     1,EDCOL
         LA    2,71
         LR    3,1
EDINS3   CLI   0(1),C' '
         BNE   EDINS5
         LA    1,1(,1)
         BCT   2,EDINS3
EDINS4   L     11,EDRET2
         BR    11
EDINS5   SR    1,3
         ST    1,CURCOL
         B     EDINS4
*
*  EDMARKS: carry out the line commands. After each one the lines have
*  other numbers, so start looking from the top again.
*
EDMARKS  ST    10,EDRET
EDMARK0  XC    EDBLK1(EDBLKLEN),EDBLK1
         MVC   EDDEST,MINUSONE
         SR    7,7                 R7 = the line, R6 = its entry
         L     6,ATAB
EDMARK1  L     2,0(,6)
         USING EDLINE,2
         CLI   LMARK,0
         BNE   EDMARK3
EDMARK2  LA    6,4(,6)
         LA    7,1(,7)
         L     1,NLINES
         LA    1,1(,1)
         CR    7,1
         BNH   EDMARK1
         B     EDMARK9
EDMARK3  L     8,LCNT              R8 = how many, at least 1
         LTR   8,8
         BNZ   *+8
         LA    8,1
         CLC   LCMD,LI
         BE    EDMI
         CLC   LCMD,LA
         BE    EDMA
         CLC   LCMD,LB
         BE    EDMB
         LTR   7,7                 The rest needs a real line
         BZ    EDMNOT
         C     7,NLINES
         BH    EDMNOT
         CLC   LCMD,LD
         BE    EDMD
         CLC   LCMD,LR
         BE    EDMR
         CLC   LCMD,LC
         BE    EDMSRC
         CLC   LCMD,LM
         BE    EDMSRC
         LA    3,EDBLK1            Two of the same make a block
         CLC   LCMD,LDD
         BE    EDMBLK
         LA    3,EDBLK2
         CLC   LCMD,LRR
         BE    EDMBLK
         LA    3,EDBLK3
         CLC   LCMD,LCC
         BE    EDMBLK
         LA    3,EDBLK4
         CLC   LCMD,LMM
         BE    EDMBLK
         LA    2,MBADLC
         LA    3,L'MBADLC
         B     EDMERR
EDMNOT   LA    2,MNOTHERE
         LA    3,L'MNOTHERE
EDMERR   ST    7,CURLINE           Put the cursor there. The command
         MVI   CURNUM,1              stays, so it can be corrected
         BAL   14,EDSETMSG
         MVI   EDSTOP,2
         B     EDMARKX
*
EDMI     C     7,NLINES            I: insert lines
         BH    EDMNOT
         MVI   LMARK,0
         BAL   14,EDROOM
         LR    1,7
         BAL   11,EDINSN
         B     EDMARK0
EDMD     MVI   LMARK,0             D: delete them
         LR    1,7
         LA    2,0(8,7)
         BCTR  2,0
EDMDEL   C     2,NLINES
         BNH   *+8
         L     2,NLINES
         ST    1,CURLINE
         MVI   CURNUM,0
         MVI   EDCHNG,1
         BAL   11,EDDEL
         B     EDMARK0
EDMR     MVI   LMARK,0             R: repeat a line
         BAL   14,EDROOM
         LR    9,7
EDMREP   BAL   11,EDCOPY           Lines R7 to R9, after R9
         BCT   8,EDMREP
         B     EDMARK0
EDMA     C     7,NLINES            A: after this line
         BH    EDMNOT
         LR    1,7
         B     EDMDEST
EDMB     LTR   1,7                 B: before it
         BZ    EDMNOT
         BCTR  1,0
EDMDEST  CLC   EDDEST,MINUSONE
         BNE   EDMTWO
         ST    1,EDDEST
         B     EDMARK2
EDMSRC   CLC   EDSRC1,ZERO         C or M: take these lines
         BNE   EDMTWO
         ST    7,EDSRC1
         LA    1,0(8,7)
         BCTR  1,0
         C     1,NLINES
         BNH   *+8
         L     1,NLINES
         ST    1,EDSRC2
         MVC   EDSRCT,LCMD
         B     EDMARK2
EDMBLK   L     1,0(,3)             The first or the second end?
         LTR   1,1
         BNZ   EDMBLK2
         ST    7,0(,3)
         MVC   4(4,3),LCNT         A number with RR counts
         B     EDMARK2
EDMBLK2  LR    9,7                 Lines R7 to R9
         LR    7,1
         CLC   LCMD,LDD
         BNE   EDMBLK3
         LR    1,7
         LR    2,9
         B     EDMDEL
EDMBLK3  CLC   LCMD,LRR
         BNE   EDMBLK4
         O     8,4(,3)             The number may be at either end
         CLC   LCNT,ZERO
         BNE   EDMBLK5
         L     8,4(,3)
         LTR   8,8
         BNZ   EDMBLK6
         LA    8,1
         B     EDMBLK6
EDMBLK5  L     8,LCNT
EDMBLK6  MVI   LMARK,0
         LR    1,7
         BAL   14,EDADDR
         MVI   LMARK,0
         LR    1,9                 Is there room for all of them?
         SR    1,7
         LA    1,1(,1)
         LR    3,8
         MR    2,1
         LR    1,3
         BAL   14,EDROOM1
         B     EDMREP
EDMBLK4  CLC   EDSRC1,ZERO
         BNE   EDMTWO
         ST    7,EDSRC1
         ST    9,EDSRC2
         MVC   EDSRCT,LCMD
         XC    0(8,3),0(3)
         LR    7,9                 Go on after the second one
         B     EDMARK2
EDMTWO   LA    2,MTWO
         LA    3,L'MTWO
         B     EDMERR
*
*  We have seen them all. Is there something to copy or move?
*
EDMARK9  L     7,EDSRC1
         LTR   7,7
         BZ    EDMARKP
         L     1,EDDEST
         LTR   1,1
         BM    EDMARKP
         L     9,EDSRC2
         LR    8,9
         SR    8,7
         LA    8,1(,8)             R8 = how many
         CLI   EDSRCT,C'M'
         BE    EDMMOVE
         BAL   14,EDROOM
         BAL   10,EDUNMARK
         L     3,EDDEST
         BAL   11,EDCOPY3
         B     EDMARK0
EDMMOVE  CR    1,7                 Not into the middle of themselves
         BL    EDMMOVE1
         CR    1,9
         BNL   EDMMOVE1
         LA    2,MITSELF
         LA    3,L'MITSELF
         B     EDMERR
EDMMOVE1 BAL   10,EDUNMARK
         MVI   EDCHNG,1
         BAL   14,EDGRAB           Remember their addresses
         L     1,EDDEST
         LA    3,1(,1)
         ST    3,CURLINE
         MVI   CURNUM,0
         BAL   14,EDGAP
         L     3,EDDEST
         BAL   14,EDDROP           Put them there
         L     1,EDSRC1            And take them out here, which may
         L     2,EDSRC2              have moved down
         C     1,EDDEST
         BNH   EDMMOVE2
         AR    1,8
         AR    2,8
         B     EDMMOVE3
EDMMOVE2 L     3,CURLINE
         SR    3,8
         ST    3,CURLINE
EDMMOVE3 BAL   14,EDCLOSE
         B     EDMARK0
*
*  Something is still missing: say what, and leave the marks
*
EDMARKP  LA    2,MOTHER
         LA    3,L'MOTHER
         LA    1,EDBLK1
         LA    8,4
EDMARKP1 CLC   0(4,1),ZERO
         BNE   EDMARKP2
         LA    1,8(,1)
         BCT   8,EDMARKP1
         LA    2,MPLACE
         LA    3,L'MPLACE
         LTR   7,7
         BNZ   EDMARKP2
         CLC   EDDEST,MINUSONE
         BE    EDMARKX
EDMARKP2 MVI   EDSTOP,1
         BAL   14,EDSETMSG
EDMARKX  L     10,EDRET
         BR    10
*
*  EDUNMARK: wipe the commands of a copy or move. Uses R1, R2, R14.
*
EDUNMARK LR    1,7
         BAL   14,EDADDR
         MVI   LMARK,0
         LR    1,9
         BAL   14,EDADDR
         MVI   LMARK,0
         L     1,EDDEST            The A or B is on this line or on
         BAL   14,EDADDR             the one after it
         CLC   LCMD,LA
         BNE   *+8
         MVI   LMARK,0
         L     1,EDDEST
         LA    1,1(,1)
         BAL   14,EDADDR
         CLC   LCMD,LB
         BNE   *+8
         MVI   LMARK,0
         BR    10
         DROP  2
*
*  EDROOM: is there room for R8 more lines? If not, say so and stop.
*  EDROOM1: the same for R1 lines, after R2 = 0
*     Uses: R1, R2, R3. Returns through R14.
*
EDROOM   LR    1,8
EDROOM1  A     1,NLINES
         C     1,EDLIMIT
         BNHR  14
         LA    2,MFULL
         LA    3,L'MFULL
         B     EDMERR
*
*  EDCOPY: copy lines R7 to R9, and put them after line R9
*  EDCOPY3: the same, but put them after line R3
*     Uses: R0 to R3, R6, R14. Returns through R11.
*
EDCOPY   LR    3,9
EDCOPY3  ST    11,EDRET2
         ST    3,EDHERE
         ST    8,EDHOLD8
         MVI   EDCHNG,1
         LR    8,9
         SR    8,7
         LA    8,1(,8)
         LA    3,1(,3)
         ST    3,CURLINE
         MVI   CURNUM,0
         BAL   14,EDGRAB
         L     1,EDHERE
         BAL   14,EDGAP
         L     6,ATEMP             Make a new line for each
         LR    3,8
EDCOPY4  BAL   14,EDNEW
         L     1,0(,6)
         MVC   LTEXT-EDLINE(80,2),LTEXT-EDLINE(1)
         ST    2,0(,6)
         LA    6,4(,6)
         BCT   3,EDCOPY4
         L     3,EDHERE
         BAL   14,EDDROP
         L     8,EDHOLD8
         L     11,EDRET2
         BR    11
*
*  EDGRAB: copy the entries of lines R7 on, R8 of them, to EDTEMP
*  EDDROP: copy them from there to the places after line R3
*     Uses: R0 to R2, R6. Return through R14.
*
EDGRAB   LR    1,7
         SLL   1,2
         A     1,ATAB
         L     2,ATEMP
         B     EDGRAB1
EDDROP   LA    2,1(,3)
         SLL   2,2
         A     2,ATAB
         L     1,ATEMP
EDGRAB1  LR    6,8
EDGRAB2  L     0,0(,1)
         ST    0,0(,2)
         LA    1,4(,1)
         LA    2,4(,2)
         BCT   6,EDGRAB2
         BR    14
*
*  EDGAP: open a gap of R8 entries after line R1
*     Uses: R0 to R3. Returns through R14.
*
EDGAP    L     2,NLINES
         LA    2,1(,2)             The end marker moves as well
         LR    3,2
         SR    3,1                 R3 = how many have to move
         SLL   2,2
         A     2,ATAB              R2 = the last one
         LR    1,8
         SLL   1,2                 R1 = how far
EDGAP1   L     0,0(,2)
         ST    0,0(1,2)
         S     2,FOUR
         BCT   3,EDGAP1
         A     8,NLINES
         ST    8,NLINES
         SRL   1,2
         LR    8,1
         BR    14
*
*  EDDEL: delete lines R1 to R2
*  EDCLOSE: take them out of the table, but keep the lines themselves
*     Uses: R0 to R3, R6. EDDEL returns through R11, EDCLOSE through R14.
*
EDDEL    LR    6,1
EDDEL1   CR    6,2
         BH    EDDEL2
         LR    3,6
         SLL   3,2
         A     3,ATAB
         L     0,0(,3)             This line is free again
         L     3,NFREE
         LA    3,1(,3)
         ST    3,NFREE
         BCTR  3,0
         SLL   3,2
         A     3,AFREE
         ST    0,0(,3)
         LA    6,1(,6)
         B     EDDEL1
EDDEL2   BAL   14,EDCLOSE
         BR    11
EDCLOSE  L     3,NLINES
         LA    3,1(,3)
         SR    3,2                 R3 = how many come after them
         LR    6,2
         SR    6,1
         LA    6,1(,6)
         L     0,NLINES
         SR    0,6
         ST    0,NLINES
         SLL   1,2
         A     1,ATAB
         SLL   2,2
         A     2,ATAB
EDCLOSE1 L     0,4(,2)
         ST    0,0(,1)
         LA    1,4(,1)
         LA    2,4(,2)
         BCT   3,EDCLOSE1
         BR    14
*
*  EDADDR: R2 = the address of line R1. Returns through R14.
*
EDADDR   LR    2,1
         SLL   2,2
         A     2,ATAB
         L     2,0(,2)
         BR    14
*
*  EDNEW: R2 = the address of a new, blank line
*     Uses: R1. Returns through R14.
*
EDNEW    L     1,NFREE
         BCTR  1,0
         ST    1,NFREE
         SLL   1,2
         A     1,AFREE
         L     2,0(,1)
         XC    0(8,2),0(2)
         MVC   LTEXT-EDLINE(80,2),BLANKS80
         BR    14
*
*  EDCLEAR: forget the old text
*     Uses: R0 to R3, R14. Returns through R10.
*  EDEND: put the end marker in place. Uses R1 to R3.
*
EDCLEAR  L     1,ALINES
         L     2,AFREE
         L     3,EDSLOTS
         ST    3,NFREE
EDCLEAR1 ST    1,0(,2)
         LA    1,EDLINEL(,1)
         LA    2,4(,2)
         BCT   3,EDCLEAR1
         XC    NLINES(EDZERO),NLINES
         MVC   EDLINEIN,BLANKS80
         MVC   EDMSG,BLANKS80
         MVI   EDCHNG,0
         BAL   14,EDNEW
         L     1,ATAB
         ST    2,0(,1)             The top marker
EDSIZE   L     1,CURTERM
         MVC   EDROWS,TNROWS-TERM(1)
         MVC   EDLASTC,MINUSONE
         MVC   EDCUR,MINUSONE
         BR    10
EDEND    LR    3,14
         BAL   14,EDNEW
         L     1,NLINES
         LA    1,1(,1)
         SLL   1,2
         A     1,ATAB
         ST    2,0(,1)
         BR    3
*
*  EDTRIM: R3 = the length of the 80 characters at R1, without the
*  blanks at the end. Uses R1. Returns through R14.
*
EDTRIM   LA    3,80
         LA    1,79(,1)
EDTRIM1  CLI   0(1),C' '
         BNER  14
         BCTR  1,0
         BCT   3,EDTRIM1
         BR    14
*
*  EDSETMSG: show the message at R2, R3 long. Returns through R14.
*
EDSETMSG MVC   EDMSG,BLANKS80
         BCTR  3,0
         EX    3,EDSETMVC
         BR    14
EDSETMVC MVC   EDMSG(0),0(2)
*
*  FIND and CHANGE
*
*  FIND looks for the text without minding capitals. EDFLINE and
*  EDFCOL say where to begin, and then where it was found.
*
EDFIND   BAL   10,EDPLACE
         BAL   14,EDBLSKIP
         BZ    EDFUSE
         CLI   0(8),C''''
         BE    EDFIND1
         CLI   0(8),C'"'
         BE    EDFIND1
         LA    1,EDLINEIN+L'EDLINEIN-80   Without quotes: all of it
         LR    1,8
         LR    3,9
         AR    1,3
EDFIND0  BCTR  1,0
         CLI   0(1),C' '
         BNE   EDFIND2
         BCT   3,EDFIND0
EDFIND1  LA    11,EDFROM
         BAL   10,EDWORD
         BZ    EDFUSE
         B     EDFIND3
EDFIND2  C     3,FORTY
         BH    EDFUSE
         ST    3,EDFROM
         BCTR  3,0
         MVC   EDFROM+4(40),BLANKS80
         EX    3,EDFMOVE
EDFIND3  OC    EDFROM+4(40),BLANKS80
         BAL   10,EDSEEK
         BNZ   EDFNONE
EDFSHOW  BAL   10,EDSEEN
         B     EDDONE
EDFMOVE  MVC   EDFROM+4(0),0(8)
EDFUSE   LA    2,MFUSE
         LA    3,L'MFUSE
         B     EDSAY
EDFNONE  LA    2,MNONE
         LA    3,L'MNONE
EDSAYX   BAL   14,EDSETMSG         Say it, but do not leave the command,
         B     EDDONE                or the next Enter would do it again
EDAGAIN  CLC   EDFROM,ZERO         PF5: the next one
         BE    EDFUSE
         CLI   EDFHIT,0            Not the same one again
         BE    EDAGAIN1
         L     1,EDFCOL
         LA    1,1(,1)
         ST    1,EDFCOL
EDAGAIN1 BAL   10,EDSEEK
         BNZ   EDFNONE
         B     EDFSHOW
*
EDCHANGE BAL   10,EDPLACE
         LA    11,EDFROM
         BAL   10,EDWORD
         BZ    EDFUSE
         OC    EDFROM+4(40),BLANKS80
         LA    11,EDTO
         MVI   EDQUOTED,0
         BAL   10,EDWORD
         BNZ   EDCHANG1
         CLI   EDQUOTED,1          Only quotes may be empty
         BNE   EDFUSE
EDCHANG1 MVI   EDTOSET,1
         BAL   14,EDBLSKIP
         BZ    EDCHNEXT
         MVC   EDVERB(3),0(8)
         OC    EDVERB(3),BLANKS80
         CLC   EDVERB(3),EDALL
         BNE   EDFUSE
*
*  ... ALL: every one, from the first line to the last
*
         XC    EDTIMES(8),EDTIMES
         MVC   EDFLINE,ONE
         XC    EDFCOL,EDFCOL
EDCHALL  MVI   EDWRAP,1            Do not start again at the top
         BAL   10,EDSEEK2
         BNZ   EDCHALL9
         BAL   10,EDSWAP
         BZ    EDCHALL2
         L     1,EDSKIPS           It does not fit: step over it
         LA    1,1(,1)
         ST    1,EDSKIPS
         L     1,EDFCOL
         A     1,EDFROM
         ST    1,EDFCOL
         B     EDCHALL
EDCHALL2 L     1,EDTIMES
         LA    1,1(,1)
         ST    1,EDTIMES
         B     EDCHALL
EDCHALL9 MVI   EDFHIT,0
         CLC   EDTIMES(8),ZERO8
         BE    EDFNONE
         LA    2,MTIMES
         LA    3,L'MTIMES
         BAL   14,EDSETMSG
         L     1,EDTIMES
         CVD   1,EDDEC
         MVC   EDMSG+16(6),EDPAT
         ED    EDMSG+16(6),EDDEC+5
         CLC   EDSKIPS,ZERO
         BE    EDDONE
         MVI   EDMSG+6,C'W'
         MVC   EDMSG+L'MTIMES(L'MSKIPS),MSKIPS
         L     1,EDSKIPS
         CVD   1,EDDEC
         MVC   EDMSG+L'MTIMES(6),EDPAT
         ED    EDMSG+L'MTIMES(6),EDDEC+5
         B     EDDONE
*
EDCHNEXT CLI   EDTOSET,0           PF6: change this one or the next
         BE    EDFUSE
         BAL   10,EDSEEK
         BNZ   EDFNONE
         BAL   10,EDSWAP
         BNZ   EDCHLONG
         MVI   EDFHIT,0
         BAL   10,EDSEEN
         B     EDDONE
EDCHLONG BAL   10,EDSEEN
         LA    2,MTOOLONG
         LA    3,L'MTOOLONG
         B     EDSAYX
*
*  EDPLACE: start looking at the first line on the screen
*
EDPLACE  L     1,TOPLINE
         LTR   1,1
         BNZ   *+8
         LA    1,1
         ST    1,EDFLINE
         XC    EDFCOL,EDFCOL
         BR    10
*
*  EDSEEN: show the line we found, with the cursor on the spot
*
EDSEEN   L     1,EDFLINE
         ST    1,CURLINE
         MVI   CURNUM,0
         L     2,EDFCOL
         C     2,F72               Is it to the right of what we see?
         BL    EDSEEN1
         MVC   EDCOL,EIGHT
         B     EDSEEN2
EDSEEN1  C     2,EDCOL
         BNL   EDSEEN2
         XC    EDCOL,EDCOL
EDSEEN2  S     2,EDCOL
         C     2,F71
         BNH   *+8
         LA    2,71
         ST    2,CURCOL
         C     1,TOPLINE           Is the line on the screen?
         BL    EDSEEN3
         LR    2,1
         S     2,TOPLINE
         CH    2,EDROWS
         BLR   10
EDSEEN3  S     1,FOUR              No. Put it near the top.
         ST    1,TOPLINE
         BR    10
*
*  EDSEEK: look for EDFROM, at first from EDFLINE and EDFCOL
*     Out:  condition code zero if found
*     Uses: R0 to R3, R6 to R9, R14. Returns through R10.
*
EDSEEK   MVI   EDWRAP,0
EDSEEK2  L     7,EDFLINE
         L     8,EDFCOL
         L     6,NLINES            R6 = lines to look at: all, and the
         LA    6,1(,6)               first one twice
EDSEEK3  C     7,NLINES
         BNH   EDSEEK4
         CLI   EDWRAP,1
         BE    EDSEEKNO
         LA    7,1                 Go on from the top
         SR    8,8
         MVI   EDWRAP,1
         CLC   NLINES,ZERO
         BE    EDSEEKNO
         MVC   EDMSG,BLANKS80
         MVC   EDMSG(L'MWRAP),MWRAP
EDSEEK4  LR    1,7
         BAL   14,EDADDR
         L     1,AWORK
         MVC   0(80,1),LTEXT-EDLINE(2)
         OC    0(80,1),BLANKS80
         LA    3,80
         S     3,EDFROM            R3 = the last place it could be
         L     9,EDFROM
         BCTR  9,0
         AR    1,8
EDSEEK5  CR    8,3
         BH    EDSEEK6
         EX    9,EDSEEKCL
         BE    EDSEEKOK
         LA    8,1(,8)
         LA    1,1(,1)
         B     EDSEEK5
EDSEEK6  LA    7,1(,7)
         SR    8,8
         BCT   6,EDSEEK3
EDSEEKNO MVI   EDFHIT,0
         LTR   10,10               Not zero
         BR    10
EDSEEKOK ST    7,EDFLINE
         ST    8,EDFCOL
         MVI   EDFHIT,1
         SR    1,1                 Zero
         BR    10
EDSEEKCL CLC   0(0,1),EDFROM+4
*
*  EDSWAP: put EDTO in the place of what we found, and move EDFCOL past
*     Out:  condition code zero if it fitted
*     Uses: R0 to R3, R7 to R9, R14. Returns through R10.
*
EDSWAP   L     1,EDFLINE
         BAL   14,EDADDR
         L     11,AWORK
         MVC   0(130,11),BLANKS80
         MVC   130(30,11),BLANKS80
         L     7,EDFCOL
         LR    8,11
         LTR   3,7                 What comes before it
         BZ    EDSWAP1
         BCTR  3,0
         EX    3,EDSWAPM1
         AR    8,7
EDSWAP1  L     9,EDTO              The new text
         LTR   3,9
         BZ    EDSWAP2
         BCTR  3,0
         EX    3,EDSWAPM2
         AR    8,9
EDSWAP2  L     9,EDFROM            What comes after it
         AR    9,7
         LA    3,80
         SR    3,9
         BNP   EDSWAP3
         BCTR  3,0
         LA    9,LTEXT-EDLINE(9,2)
         EX    3,EDSWAPM3
EDSWAP3  CLC   80(80,11),BLANKS80
         BNER  10                  It has become too long
         MVC   LTEXT-EDLINE(80,2),0(11)
         MVI   EDCHNG,1
         A     7,EDTO
         ST    7,EDFCOL
         SR    1,1
         BR    10
EDSWAPM1 MVC   0(0,11),LTEXT-EDLINE(2)
EDSWAPM2 MVC   0(0,8),EDTO+4
EDSWAPM3 MVC   0(0,8),0(9)
*
*  EDBLSKIP: move R8 and R9 past the blanks on the command line
*     Out:  condition code zero if nothing is left. Through R14.
*
EDBLSKIP LTR   9,9
         BNP   EDBLNONE
         CLI   0(8),C' '
         BNER  14
         LA    8,1(,8)
         BCTR  9,0
         B     EDBLSKIP
EDBLNONE SR    9,9
         BR    14
*
*  EDWORD: read a word, or something in quotes, from the command line
*     In:   R11 = where to put its length and then the text itself
*     Out:  condition code zero if there was none
*     Uses: R0 to R3, R14. Returns through R10.
*
EDWORD   XC    0(4,11),0(11)
         MVC   4(40,11),BLANKS80
         BAL   14,EDBLSKIP
         BZR   10
         MVI   EDQUOTE,C' '
         CLI   0(8),C''''
         BE    EDWORD1
         CLI   0(8),C'"'
         BNE   EDWORD2
EDWORD1  MVC   EDQUOTE,0(8)
         MVI   EDQUOTED,1
         LA    8,1(,8)
         BCTR  9,0
EDWORD2  LA    1,4(,11)
         SR    3,3
EDWORD3  LTR   9,9
         BNP   EDWORD5
         CLC   EDQUOTE,0(8)
         BE    EDWORD4
         C     3,FORTY             At most 40 characters
         BNL   EDFUSE
         MVC   0(1,1),0(8)
         LA    1,1(,1)
         LA    3,1(,3)
         LA    8,1(,8)
         BCTR  9,0
         B     EDWORD3
EDWORD4  LA    8,1(,8)
         BCTR  9,0
EDWORD5  ST    3,0(,11)
         LTR   3,3
         BR    10
*
*  EDDRAW: make the screen, show it, and wait for a key
*
EDDRAW   ST    10,EDRET
         BAL   10,EDSIZE2
         L     1,CURLINE           Keep the cursor's line in view
         LTR   1,1
         BM    EDDRAW2
         C     1,NLINES
         BNH   *+8
         L     1,NLINES
         ST    1,CURLINE
         C     1,TOPLINE
         BNL   EDDRAW1
         ST    1,TOPLINE
EDDRAW1  LR    2,1
         S     2,TOPLINE
         CH    2,EDROWS
         BL    EDDRAW2
         SH    1,EDROWS
         LA    1,1(,1)
         ST    1,TOPLINE
EDDRAW2  L     1,NLINES            No more than one screen from the end
         LA    1,2(,1)
         SH    1,EDROWS
         C     1,TOPLINE
         BNL   *+8
         ST    1,TOPLINE
         L     1,TOPLINE
         LTR   1,1
         BNM   *+10
         XC    TOPLINE,TOPLINE
*
         L     6,ATOUT             R6 = where the next thing goes
         MVI   0(6),X'C3'          Forget what was typed, and unlock
         MVI   1(6),X'1D'          Line 1
         MVI   2(6),BRIGHT
         MVC   3(79,6),EDHEAD
         MVC   9(44,6),EDNAME
         L     1,TOPLINE
         LTR   1,1
         BNZ   *+8
         LA    1,1
         CVD   1,EDDEC
         MVC   EDPATW,EDPAT
         ED    EDPATW,EDDEC+5
         MVC   58(6,6),EDPATW
         L     1,NLINES
         CVD   1,EDDEC
         MVC   EDPATW,EDPAT
         ED    EDPATW,EDDEC+5
         MVC   67(6,6),EDPATW
         CLC   EDCOL,ZERO
         BE    *+8
         MVI   81(6),C'9'
         LA    6,82(,6)
         MVI   0(6),X'1D'          Line 2
         MVI   1(6),PLAIN
         MVI   2(6),C'-'
         MVC   3(78,6),2(6)
         CLC   EDMSG,BLANKS80
         BE    EDDRAW3
         MVC   2(79,6),EDMSG
         CLI   EDMSG+6,C'I'
         BE    EDDRAW3
         MVI   1(6),BRIGHT
EDDRAW3  LA    6,81(,6)
         L     7,TOPLINE
         LH    8,EDROWS
         L     9,ADISP
         LA    11,160              R11 = the place on the screen
EDDRAW4  L     1,NLINES
         LA    1,1(,1)
         CR    7,1
         BH    EDDRAW9
         LR    1,11
         BAL   10,EDGOTO
         LR    1,7
         BAL   14,EDADDR
         USING EDLINE,2
         MVC   0(6,9),EDSTARS      What goes in the number field?
         MVI   EDATTR,PLAIN
         LA    3,EDTOPTXT
         LTR   7,7
         BZ    EDDRAW6
         LA    3,EDENDTXT
         C     7,NLINES
         BH    EDDRAW6
         MVI   EDATTR,TYPEHERE
         LA    3,LTEXT
         A     3,EDCOL
         MVC   0(6,9),EDDOTS
         CLI   LNEW,0
         BNE   EDDRAW6
         CVD   7,EDDEC
         MVC   0(6,9),EDPAT
         ED    0(6,9),EDDEC+5
EDDRAW6  CLI   LMARK,0             A line command that is still waiting
         BE    EDDRAW7
         MVC   0(6,9),BLANKS80
         MVC   0(2,9),LCMD
         CLC   LCNT,ZERO
         BE    EDDRAW7
         L     1,LCNT
         CVD   1,EDDEC
         UNPK  EDPATW,EDDEC+5(3)
         OI    EDPATW+5,X'F0'
         LA    1,EDPATW            Without the zeros in front
         CLI   0(1),C'0'
         BNE   *+12
         LA    1,1(,1)
         B     *-12
         LA    14,1(,9)
         CLI   LCMD+1,C' '
         BE    *+8
         LA    14,1(,14)
         LA    0,EDPATW+6
         MVC   0(1,14),0(1)
         LA    14,1(,14)
         LA    1,1(,1)
         CR    1,0
         BL    *-16
         DROP  2
EDDRAW7  MVI   0(6),X'1D'
         MVI   1(6),NUMHERE
         MVC   2(6,6),0(9)
         MVI   8(6),X'1D'
         MVC   9(1,6),EDATTR
         MVC   10(72,6),0(3)
         LA    1,10(,6)
         LA    3,72
         LR    6,1                 R6 = just past the last one that
EDDRAW8  CLI   0(1),C' '             is not a blank
         BE    EDDRAW8B
         BH    EDDRAW8A
         MVI   0(1),C'.'           Cannot be shown
EDDRAW8A LA    6,1(,1)
EDDRAW8B LA    1,1(,1)
         BCT   3,EDDRAW8
         LA    7,1(,7)
         LA    9,6(,9)
         LA    11,80(,11)
         BCT   8,EDDRAW4
*
*  The command line and the keys
*
EDDRAW9  LH    11,EDROWS
         LA    11,2(,11)
         MH    11,EDH80
         LR    1,11
         BAL   10,EDGOTO
         MVC   0(5,6),EDINFLD
         MVC   5(L'EDLINEIN,6),EDLINEIN
         LA    1,EDLINEIN
         LA    3,L'EDLINEIN
         LA    1,L'EDLINEIN-1(,1)
EDDRAWA  CLI   0(1),C' '
         BNE   EDDRAWB
         BCTR  1,0
         BCT   3,EDDRAWA
EDDRAWB  LA    6,5(3,6)
         LA    1,80(,11)
         BAL   10,EDGOTO
         MVI   0(6),X'1D'
         MVI   1(6),PLAIN
         MVC   2(79,6),EDKEYS
         LA    6,81(,6)
         L     1,CURLINE           Where does the cursor go?
         LTR   1,1
         BM    EDDRAWC
         S     1,TOPLINE
         LA    1,2(,1)
         MH    1,EDH80
         CLI   CURNUM,1
         LA    1,1(,1)             The number
         BE    EDDRAWD
         LA    1,7(,1)             The text
         A     1,CURCOL
         B     EDDRAWD
EDDRAWC  L     1,EDCUR             Where it was
         LTR   1,1
         BNM   EDDRAWD
         LA    1,3(,11)            The command line
EDDRAWD  BAL   10,EDGOTO
         MVI   0(6),X'13'
         LA    6,1(,6)
         XC    CURCOL,CURCOL
         MVI   CURNUM,0
         BAL   14,EDSHOW
         L     10,EDRET
         BR    10
*
*  EDSIZE2: like EDSIZE, but the cursor stays
*
EDSIZE2  L     1,CURTERM
         MVC   EDROWS,TNROWS-TERM(1)
         BR    10
*
*  EDSHOW: send the screen up to R6, and wait for a key
*     Out:  EDINLEN. Uses R0, R1, R3. Returns through R14.
*
EDSHOW   ST    14,EDRET2
         LA    1,TERMFULL-TERMADM
         BAL   14,TERMGO
         ST    3,EDINLEN
         L     14,EDRET2
         BR    14
*
*  EDGOTO: add the order to go to place R1. The same as GOTO in TERMADM.
*     Uses: R0, R1. R6 moves along. Returns through R10.
*
EDGOTO   MVI   0(6),X'11'
         LR    0,1
         SRL   0,6
         STC   0,1(,6)
         N     1,LOW6
         STC   1,2(,6)
         L     1,ASIXBITS
         TR    1(2,6),0(1)
         LA    6,3(,6)
         BR    10
         DROP  4,5
*
*  The editor's data
*
TYPEHERE EQU   X'40'               Attribute: one can type here
NUMHERE  EQU   X'C0'               The same, but SEND makes it cyan
         DS    0D
EDDEC    DC    D'0'
ZERO8    DC    XL8'00'
ALINES   DC    A(EDLINES)
ATAB     DC    A(EDTAB)
AFREE    DC    A(EDFREE)
ATEMP    DC    A(EDTEMP)
ASCR     DC    A(EDSCR)
ADISP    DC    A(EDDISP)
AWORK    DC    A(EDWORK)
ATIN     DC    A(TERMIN)
ATOUT    DC    A(TERMOUT)
ASIXBITS DC    A(SIXBITS)
EDSLOTS  DC    A(MAXLINES+60)
EDMOST   DC    A(MAXLINES)
EDLIMIT  DC    A(MAXLINES+50)
EDSCRLEN DC    A((MAXROWS+4)*80)
LOW6     DC    X'0000003F'
EDDIGIT  DC    X'0000000F'
SEVENF   DC    F'7'
FORTY    DC    F'40'
F71      DC    F'71'
F72      DC    F'72'
EDRET    DC    F'0'
EDRET2   DC    F'0'
EDHOLD8  DC    F'0'
EDBYTES  DC    F'0'
EDINLEN  DC    F'0'
EDCONT   DC    F'0'
EDHERE   DC    F'0'
CURLINE  DC    F'-1'               The line to put the cursor in, or -1
NLINES   DC    F'0'                How many lines the text has
TOPLINE  DC    F'0'                The first one on the screen
EDCOL    DC    F'0'                0, or 8 to see columns 9 to 80
CURCOL   DC    F'0'
EDFLINE  DC    F'0'
EDFCOL   DC    F'0'
EDFROM   DC    F'0',CL40' '        What to look for: length and text
EDTO     DC    F'0',CL40' '        And what to put there
EDTOSET  DC    X'00'               1 if there was a CHANGE
EDFHIT   DC    X'00'               1 if EDFLINE is where we found it
CURNUM   DC    X'00'               1 for the number, not the text
EDZERO   EQU   *-NLINES
EDCUR    DC    F'-1'               Where the cursor was
EDLASTC  DC    F'-1'               Where it last was in the text
TWOROWS  DC    F'160'
NFREE    DC    F'0'
EDBLK1   DC    2F'0'               DD: the first line, and a number
EDBLK2   DC    2F'0'               RR
EDBLK3   DC    2F'0'               CC
EDBLK4   DC    2F'0'               MM
EDSRC1   DC    F'0'                Lines to copy or move
EDSRC2   DC    F'0'
EDSRCT   DC    CL2' '
EDBLKLEN EQU   *-EDBLK1
EDDEST   DC    F'0'                After which line, or -1
EDTIMES  DC    F'0'
EDSKIPS  DC    F'0'
EDROWS   DC    H'20'
TENH     DC    H'10'
EDH80    DC    H'80'
EDKEY    DC    X'00'
EDSTOP   DC    X'00'               Line commands: 1 waiting, 2 wrong
EDCHNG   DC    X'00'               1 if the text is not as on the disk
EDENDING DC    X'00'
EDWRAP   DC    X'00'
EDQUOTE  DC    X'00'
EDQUOTED DC    X'00'
EDATTR   DC    X'00'
EDVERB   DC    CL8' '
EDNAME   DC    CL44' '
EDMSG    DC    CL79' '
         DC    CL40' '
EDLINEIN DC    CL76' '
EDHFILE  DC    CL44'PICO1.EDIT.TEXT'
EDPAT    DC    X'402020202120'
EDPATW   DC    CL6' '
EDSTARS  DC    C'******'
EDDOTS   DC    C'......'
EDINFLD  DC    X'1DF86E1D40'
EDALL    DC    C'ALL'
EDTOPTXT DC    CL72'********** Top of text **********'
EDENDTXT DC    CL72'********** End of text **********'
EDHEAD   DC    CL79' EDIT'
         ORG   EDHEAD+50
         DC    C'Line'
         ORG   EDHEAD+61
         DC    C' of'
         ORG   EDHEAD+72
         DC    C'  Col 1'
EDKEYS   DS    0CL79
         DC    CL35' PF1 Help  PF3 Save+end  PF5 Find'
         DC    CL44'PF6 Change  PF7 Up  PF8 Down  PF12 Jump'
LI       DC    CL2'I'
LA       DC    CL2'A'
LB       DC    CL2'B'
LC       DC    CL2'C'
LD       DC    CL2'D'
LM       DC    CL2'M'
LR       DC    CL2'R'
LCC      DC    CL2'CC'
LDD      DC    CL2'DD'
LMM      DC    CL2'MM'
LRR      DC    CL2'RR'
EDCMDS   DS    0CL10               The first three must stay first
         DC    CL8'RESET',AL2(EDRESET-EDITADM)
         DC    CL8'HELP',AL2(EDHELP-EDITADM)
         DC    CL8'CANCEL',AL2(EDCANCEL-EDITADM)
         DC    CL8'SAVE',AL2(EDSAVCMD-EDITADM)
         DC    CL8'END',AL2(EDENDCMD-EDITADM)
         DC    CL8'FIND',AL2(EDFIND-EDITADM)
         DC    CL8'F',AL2(EDFIND-EDITADM)
         DC    CL8'CHANGE',AL2(EDCHANGE-EDITADM)
         DC    CL8'C',AL2(EDCHANGE-EDITADM)
         DC    CL8'TOP',AL2(EDTOP-EDITADM)
         DC    CL8'BOTTOM',AL2(EDBOTTOM-EDITADM)
NEDCMDS  EQU   (*-EDCMDS)/L'EDCMDS
MNEW     DC    C'PED008I A NEW FILE. TYPE A LINE, THEN PRESS ENTER'
MSAME    DC    C'PED007I NOTHING WAS CHANGED'
MCANCEL  DC    C'PED006W NOT SAVED. TO GO BACK TO THAT TEXT, TYPE EDIT'
EDLOST   DC    C'PED005W EDITING WAS INTERRUPTED. TYPE EDIT TO GO ON'
MUNKN    DC    C'PED009E NOT AN EDIT COMMAND. PF1 SHOWS THEM ALL'
MBADLC   DC    C'PED010E NOT A LINE COMMAND. PF1 SHOWS THEM ALL'
MOTHER   DC    C'PED011I NOW MARK THE OTHER END OF THE BLOCK'
MPLACE   DC    C'PED012I MARK LINES (C OR M) AND A PLACE (A OR B)'
MNOTHERE DC    C'PED013E THAT DOES NOT WORK ON THIS LINE'
MTWO     DC    C'PED014E ONE COPY OR MOVE AT A TIME, PLEASE'
MITSELF  DC    C'PED015E LINES CANNOT MOVE INTO THEMSELVES'
MWRAP    DC    C'PED016I FOUND AFTER GOING BACK TO THE TOP'
MNONE    DC    C'PED017W NOT FOUND'
MTOOLONG DC    C'PED018W THE LINE WOULD BECOME TOO LONG'
MTIMES   DC    C'PED019I CHANGED        '
MSKIPS   DC    C'       NOT CHANGED: THE LINE WOULD BE TOO LONG'
MFUSE    DC    C'PED020E USE  FIND WORD  OR  CHANGE OLD NEW ALL'
MNOHELP  DC    C'PED025E THE HELP IS MISSING: PICO1.EDIT.TEXT'
MBIG     DC    C'PED021E TOO BIG TO SAVE. A FILE CAN HOLD 32768 BYTES'
MFULL    DC    C'PED022E THERE IS NO ROOM FOR SO MANY LINES'
*
* ---------------------------------------------------------------------
*  PRTADM: Printer Administration
*
*  Two kinds of things get printed: files, with the command PRINT, and
*  the output of programs, when their job says SYSOUT=A. Each begins on
*  a new page. At the top of every page we put a heading, and in front
*  of the first output of a job comes a page with its name in letters
*  that can be read from across the room.
* ---------------------------------------------------------------------
*
*  PRINT name. We come here from the command table, so R6 is our
*  address. The core's routines need R4 and R5 for now.
*
         DS    0D
CMDPRT   LR    7,6
         USING CMDPRT,7
         MVC   DEFTYPE,TTEXT
         BAL   11,OPENLIST
         BAL   11,NEEDNAME
         BAL   11,FINDFILE
         LTR   9,9
         BZ    NOFILE
         USING FILE,9
         CLI   FILETYPE,0
         BNE   SHOWPROG
         L     1,APRTFIND
         BALR  14,1
         LTR   3,3
         BZ    CMDPRTNO
         MVI   LOCFILE,X'06'
         MVI   FMOVE,X'42'
         BAL   11,FILEIO
         L     4,FILEBYTS
         DROP  9
         L     3,AFILEBUF          From R3 up to R4
         AR    4,3
         L     1,APRTFILE
         BALR  14,1
         LTR   3,3
         BZ    CMDPRTBD
         LA    2,PRTDONE
         LA    3,PRTDONEL
         B     SAYLINE
CMDPRTBD LA    2,PRTBADM
         LA    3,L'PRTBADM
         B     SAYLINE
CMDPRTNO LA    2,PRTNONE
         LA    3,L'PRTNONE
         B     SAYLINE
APRTFIND DC    A(PRTFIND)
APRTFILE DC    A(PRTFILE)
         DROP  7
*
*  The routines below are called with BALR 14,1. They change no
*  register but R3, which is zero if it did not work. They all share
*  one base, R5.
*
         DS    0D
PRTADM   DS    0H
         USING PRTADM,5
*
*  PRTFIND: is there a printer?
*
PRTFIND  STM   0,15,PRTREGS-PRTFIND(1)
         LR    5,1
         BAL   10,PRTOPEN
         CLI   JOBPASS,1           A new job needs a new banner
         BNE   PRTBACK
         MVI   PRTBAN,0
         B     PRTBACK
*
*  PRTFILE: print the lines from R3 up to R4. FNAME is the heading.
*
PRTFILE  STM   0,15,PRTREGS-PRTFILE(1)
         LR    5,1
         LA    0,PRTFILE-PRTADM
         SR    5,0
         BAL   10,PRTOPEN
         MVC   PRTTITLE,BLANKS80
         MVC   PRTTITLE(44),FNAME
         LM    3,4,PRTREGS+12
         MVC   PRTMORE,PRTCONT     Does it go on where it ended?
         BAL   10,PRTTEXT
         MVI   PRTMORE,0
         CLI   PRTKEEP,0           Will there be more?
         BNE   PRTBACK
         BAL   11,PRTEJECT         No: leave the paper at a new page
         B     PRTBACK
*
*  PRTFLUSH: the buffer of the DD at R9 is full: print what it has
*
PRTFLUSH STM   0,15,PRTREGS-PRTFLUSH(1)
         LR    5,1
         LA    0,PRTFLUSH-PRTADM
         SR    5,0
         BAL   10,PRTDD
         B     PRTBACK
*
*  PRTSTEP: a step has ended. Print the output that is still waiting,
*  also if the step went wrong.
*
PRTSTEP  STM   0,15,PRTREGS-PRTSTEP(1)
         LR    5,1
         LA    0,PRTSTEP-PRTADM
         SR    5,0
         L     9,ADDTAB
         LA    4,MAXDD
         USING DD,9
PRTSTEP1 CLI   DDKIND,4
         BNE   PRTSTEP3
         CLI   DDSTATE,2
         BNE   PRTSTEP3
         STM   4,9,PRTLOOP
         BAL   10,PRTDD
         BAL   11,PRTEJECT
         LA    2,PRTDONE           Say how it went
         LA    3,PRTDONEL
         CLI   PRTOK,1
         BE    PRTSTEP2
         LA    2,PRTBADM
         LA    3,L'PRTBADM
         CLI   STEPRES,1           The step cannot be a success now
         BNE   PRTSTEP2
         MVI   STEPRES,5
PRTSTEP2 BAL   10,TELLABS
         LM    4,9,PRTLOOP
PRTSTEP3 LA    9,DDLEN(,9)
         BCT   4,PRTSTEP1
         B     PRTBACK
*
*  Every one of them ends here
*
PRTBACK  SR    3,3
         IC    3,PRTOK
         ST    3,PRTREGS+12
         LM    0,15,PRTREGS
         BR    14
*
*  PRTDD: print what the DD at R9 has collected. If it has printed a
*  part before, go on where that ended. Returns through R10.
*
PRTDD    ST    10,PRTRET3
         CLI   DDPART,1
         BL    PRTDD0              This is the first part
         BH    PRTDDBAD
         C     9,PRTLAST
         BE    PRTDD2
         B     PRTDD1              Another DD has used the paper since
PRTDDBAD MVI   PRTOK,0             It went wrong before
         B     PRTDD4
PRTDD0   DS    0H
         MVI   DDPART,1
         BAL   10,PRTOPEN
         CLI   PRTBAN,0
         BNE   PRTDD1
         MVI   PRTBAN,1
         BAL   10,PRTBANNR
PRTDD1   MVC   PRTTITLE,BLANKS80
         LA    1,PRTTITLE          The heading: job.step.DD
         LA    2,JOBNAME
         BAL   14,PRTPART
         LA    2,STEPMSGN
         BAL   14,PRTPART
         LA    2,DDNAME
         BAL   14,PRTPART
         BCTR  1,0
         MVI   0(1),C' '           One period too many
         MVI   PRTMORE,0
         B     PRTDD3
PRTDD2   MVI   PRTMORE,1           No new page
PRTDD3   L     3,DDBUF
         L     4,DDCUR
         BAL   10,PRTTEXT
         MVI   PRTMORE,0
         ST    9,PRTLAST
         CLI   PRTOK,1
         BE    PRTDD4
         MVI   DDPART,2
PRTDD4   L     10,PRTRET3
         BR    10
         DROP  9
*
*  PRTPART: add the word at R2 and a period to the heading at R1
*
PRTPART  LA    0,8
PRTPART1 CLI   0(2),C' '
         BE    PRTPART2
         MVC   0(1,1),0(2)
         LA    1,1(,1)
         LA    2,1(,2)
         BCT   0,PRTPART1
PRTPART2 MVI   0(1),C'.'
         LA    1,1(,1)
         BR    14
*
*  PRTOPEN: find the printer. PRTOK = 1 if there is one.
*
PRTOPEN  ST    10,PRTRET
         LH    3,PRTDEV
         BAL   10,FINDDEV
         ST    1,PRTSID
         MVI   PRTOK,0
         LTR   1,1
         BZ    *+8
         MVI   PRTOK,1
         L     10,PRTRET
         BR    10
*
*  PRTTEXT: print the lines from R3 up to R4 under PRTTITLE
*     Uses: all but R4, R5, R9 and R12 up. Returns through R10.
*
PRTTEXT  ST    10,PRTRET
         LR    6,3                 R6 = the next line
         CLI   PRTMORE,0
         BNE   PRTTEXT2
         XC    PRTPAGE,PRTPAGE
         STCK  WORK                When we printed it
         STM   6,9,PRTSAVE
         BAL   11,FMTTIME
         LM    6,9,PRTSAVE
         MVC   PRTWHEN,TYEAR       Without the day, and the seconds
         BAL   11,PRTHEAD          Even an empty file gets a page
PRTTEXT2 CR    6,4
         BNL   PRTTEXT9
         L     1,PRTLEFT           Is there room on this page?
         LTR   1,1
         BP    PRTTEXT3
         BAL   11,PRTHEAD
PRTTEXT3 MVI   PRTLINE,C' '
         MVC   PRTLINE+1(131),PRTLINE
         SR    3,3
         IC    3,0(,6)
         LTR   1,3
         BZ    PRTTEXT5
         C     1,PRTWIDTH          The paper is 132 wide
         BNH   *+8
         L     1,PRTWIDTH
         BCTR  1,0
         EX    1,PRTMOVE
         EX    1,PRTCLEAN
PRTTEXT5 LA    6,1(3,6)
         BAL   11,PRTPUT
         L     1,PRTLEFT
         BCTR  1,0
         ST    1,PRTLEFT
         B     PRTTEXT2
PRTTEXT9 L     10,PRTRET
         BR    10
PRTMOVE  MVC   PRTLINE(0),1(6)
PRTCLEAN TR    PRTLINE(0),PRTCHARS
*
*  PRTHEAD: go to a new page and print the heading. Returns through R11.
*
PRTHEAD  ST    11,PRTRET2
         BAL   11,PRTEJECT
         L     1,PRTPAGE
         LA    1,1(,1)
         ST    1,PRTPAGE
         CVD   1,WORK
         MVC   PRTNUM,PRTDIGIT
         ED    PRTNUM,WORK+5
         MVC   PRTDPAGE,PRTNUM
         MVC   PRTLINE,PRTTOP
         BAL   11,PRTPUT
         MVI   PRTLINE,C' '        An empty line below it
         MVC   PRTLINE+1(131),PRTLINE
         BAL   11,PRTPUT
         MVC   PRTLEFT,PRTDEPTH
         L     11,PRTRET2
         BR    11
*
*  PRTEJECT: go to the top of a page, unless we are there. Returns
*  through R11.
*
PRTEJECT CLI   PRTUSED,0
         BER   11
         MVI   PRTUSED,0
         LA    2,PRTSKIP
         B     PRTIO
*
*  PRTPUT: print PRTLINE, and move the paper up one line
*
PRTPUT   MVI   PRTUSED,1
         LA    2,PRTWRITE
PRTIO    CLI   PRTOK,1             It has failed before: do not try
         BNER  11
         L     1,PRTSID
         BAL   14,STARTIO
         CLI   IODONE,1
         BER   11
         TM    IOSTAT,X'72'        Unit exception alone only tells us
         BZ    PRTIO2                that the end of the page is near
         TM    IOSTAT,X'02'        A unit check: ask what is wrong
         BZ    PRTIOBAD
         L     1,PRTSID
         LA    2,PRTSENSE
         BAL   14,STARTIO
         CLI   IODONE,1
         BNE   PRTIOBAD
         CLI   PRTWHY,X'01'        This also is just a place on the page
         BER   11
PRTIOBAD MVI   PRTOK,0
         BR    11
PRTIO2   TM    IOSTAT,X'01'
         BZ    PRTIOBAD
         BR    11
*
*  PRTBANNR: a page with the name of the job in large letters
*
PRTBANNR ST    10,PRTRET4
         STM   6,9,PRTSAVE
         STCK  WORK
         BAL   11,FMTTIME
         LM    6,9,PRTSAVE
         MVC   PRTBWHEN,TIMELINE
         MVC   PRTBNAME,JOBNAME
         MVC   PRTBOWN,OWNER
         BAL   11,PRTEJECT
         LA    8,4
         BAL   10,PRTSTARS
         BAL   10,PRTGAP
         LA    2,JOBNAME
         BAL   10,PRTBIG
         BAL   10,PRTGAP
         BAL   11,PRTPUTB
         BAL   10,PRTGAP
         LA    2,OWNER
         BAL   10,PRTBIG
         BAL   10,PRTGAP
         LA    8,4
         BAL   10,PRTSTARS
         L     10,PRTRET4
         BR    10
PRTPUTB  MVI   PRTLINE,C' '
         MVC   PRTLINE+1(131),PRTLINE
         MVC   PRTLINE+8(PRTBLEN),PRTBTEXT
         B     PRTPUT
PRTSTARS MVI   PRTLINE,C'*'
         B     PRTFILL
PRTGAP   LA    8,3
         MVI   PRTLINE,C' '
PRTFILL  MVC   PRTLINE+1(131),PRTLINE
PRTFILL1 BAL   11,PRTPUT
         BCT   8,PRTFILL1
         BR    10
*
*  PRTBIG: print the 8 letters at R2 large. Each dot of a letter is two
*  lines high and two columns wide, and made of that same letter.
*
PRTBIG   ST    2,PRTWORD
         LA    8,1                 R8 = which row of the letters, 1 to 7
PRTBIG1  MVI   PRTLINE,C' '
         MVC   PRTLINE+1(131),PRTLINE
         L     2,PRTWORD
         LA    7,8                 R7 = letters to go
         LA    6,PRTLINE+8         R6 = where this one goes
PRTBIG2  LA    1,PRTFONT
         LA    0,PRTNFONT-1        The last one is a blank
PRTBIG3  CLC   0(1,1),0(2)
         BE    PRTBIG4
         LA    1,8(,1)
         BCT   0,PRTBIG3
PRTBIG4  AR    1,8
         SR    3,3
         IC    3,0(,1)             The dots: the first is X'80'
         LR    1,6
         LA    0,5
PRTBIG5  LTR   3,3
         BZ    PRTBIG7
         SLL   3,1
         C     3,PRT256
         BL    PRTBIG6
         S     3,PRT256
         MVC   0(1,1),0(2)
         MVC   1(1,1),0(2)
PRTBIG6  LA    1,2(,1)
         BCT   0,PRTBIG5
PRTBIG7  LA    6,14(,6)
         LA    2,1(,2)
         BCT   7,PRTBIG2
         BAL   11,PRTPUT
         BAL   11,PRTPUT
         LA    8,1(,8)
         C     8,EIGHT
         BL    PRTBIG1
         BR    10
*
         DS    0D
PRTWRITE DC    X'09',AL3(PRTLINE),X'2000',H'132'   Print, one line up
PRTSKIP  DC    X'8B',AL3(PRTLINE),X'2000',H'1'     To the next page
PRTSENSE DC    X'04',AL3(PRTWHY),X'2000',H'1'      What is wrong?
PRTREGS  DC    16F'0'
PRTLOOP  DC    6F'0'
PRTSAVE  DC    4F'0'
PRTRET   DC    F'0'
PRTRET2  DC    F'0'
PRTRET3  DC    F'0'
PRTRET4  DC    F'0'
PRTSID   DC    F'0'
PRTPAGE  DC    F'0'                The number of this page
PRTLEFT  DC    F'0'                How many lines it still has
PRTDEPTH DC    F'58'               Lines of text on a page
PRTWIDTH DC    F'132'
PRTLAST  DC    F'0'                Which DD printed last
PRTWORD  DC    F'0'
PRTKEEP  DC    X'00'               1 if PRTFILE will get more lines
PRTCONT  DC    X'00'               1 if these are more lines
PRT256   DC    F'256'
PRTDEV   DC    X'000E'
PRTOK    DC    X'00'               1 as long as the printer works
PRTUSED  DC    X'00'               1 if this page has something on it
PRTBAN   DC    X'00'               1 after the job's first page
PRTMORE  DC    X'00'               1 to go on without a new page
PRTWHY   DC    X'00'
PRTDIGIT DC    X'402020202120'
PRTDONE  DC    C'PPR001I PRINTED. PAGES:'
PRTDPAGE DC    CL6' '
PRTDONEL EQU   *-PRTDONE
PRTNONE  DC    C'PPR002E THERE IS NO PRINTER AT 000E'
PRTBADM  DC    C'PPR003E THE PRINTER IS NOT READY'
PRTTOP   DS    0CL132
         DC    CL10'PICO/OS'
PRTTITLE DC    CL80' '
         DC    CL10' '
PRTWHEN  DC    CL17' '
         DC    CL9'     PAGE'
PRTNUM   DC    CL6' '
PRTBTEXT DS    0C
         DC    C'PICO/OS     JOB '
PRTBNAME DC    CL8' '
         DC    C'    OWNER '
PRTBOWN  DC    CL8' '
         DC    C'    '
PRTBWHEN DC    CL30' '
PRTBLEN  EQU   *-PRTBTEXT
PRTLINE  DC    CL132' '
PRTFONT  DS    0CL8
         DC    C'A',X'708888F8888888'
         DC    C'B',X'F08888F08888F0'
         DC    C'C',X'78808080808078'
         DC    C'D',X'F08888888888F0'
         DC    C'E',X'F88080F08080F8'
         DC    C'F',X'F88080F0808080'
         DC    C'G',X'78808098888878'
         DC    C'H',X'888888F8888888'
         DC    C'I',X'F82020202020F8'
         DC    C'J',X'38101010109060'
         DC    C'K',X'8890A0C0A09088'
         DC    C'L',X'808080808080F8'
         DC    C'M',X'88D8A8A8888888'
         DC    C'N',X'88C8A898888888'
         DC    C'O',X'70888888888870'
         DC    C'P',X'F08888F0808080'
         DC    C'Q',X'70888888A89068'
         DC    C'R',X'F08888F0A09088'
         DC    C'S',X'788080700808F0'
         DC    C'T',X'F8202020202020'
         DC    C'U',X'88888888888870'
         DC    C'V',X'88888888885020'
         DC    C'W',X'888888A8A8D888'
         DC    C'X',X'88885020508888'
         DC    C'Y',X'88885020202020'
         DC    C'Z',X'F80810204080F8'
         DC    C'0',X'708898A8C88870'
         DC    C'1',X'20602020202070'
         DC    C'2',X'708808102040F8'
         DC    C'3',X'F00808700808F0'
         DC    C'4',X'888888F8080808'
         DC    C'5',X'F88080F00808F0'
         DC    C'6',X'708080F0888870'
         DC    C'7',X'F8081020404040'
         DC    C'8',X'70888870888870'
         DC    C'9',X'70888878080870'
         DC    C' ',X'00000000000000'
PRTNFONT EQU   (*-PRTFONT)/8
*
*  Codes below that of the blank would upset the printer
*
PRTCHARS DS    0C
         DC    64X'40'
         DC    X'404142434445464748494A4B4C4D4E4F'
         DC    X'505152535455565758595A5B5C5D5E5F'
         DC    X'606162636465666768696A6B6C6D6E6F'
         DC    X'707172737475767778797A7B7C7D7E7F'
         DC    X'808182838485868788898A8B8C8D8E8F'
         DC    X'909192939495969798999A9B9C9D9E9F'
         DC    X'A0A1A2A3A4A5A6A7A8A9AAABACADAEAF'
         DC    X'B0B1B2B3B4B5B6B7B8B9BABBBCBDBEBF'
         DC    X'C0C1C2C3C4C5C6C7C8C9CACBCCCDCECF'
         DC    X'D0D1D2D3D4D5D6D7D8D9DADBDCDDDEDF'
         DC    X'E0E1E2E3E4E5E6E7E8E9EAEBECEDEEEF'
         DC    X'F0F1F2F3F4F5F6F7F8F9FAFBFCFDFEFF'
         DROP  5
* ---------------------------------------------------------------------
*  INFOADM: Information Administration
*
*  SYSSTAT, PROFILE and RENAME. SYSSTAT only looks: everything it shows
*  is asked from the machine, or read from our own tables, when someone
*  types the command.
*
*  The base is R5, also in the three commands. A line to print is put
*  together in ILINE, and R1 moves along it. INFOPUT prints it.
* ---------------------------------------------------------------------
         DS    0D
INFOADM  DS    0H
         USING INFOADM,5
*
*  INFOTXT: add the text at R2 to the line. R3 = its length.
*  INFONUM: add the number in R3, without zeros or blanks in front
*  INFOS:   add an s, unless that number was 1
*  INFOHEX: add the two bytes at R2 as four digits
*  INFOTIM: add the clock value in WORK as a date and a time
*  INFOPUT: print the line, and start a new one
*     Use: R2, R3, and R10 to return. INFOTIM and INFOPUT return
*     through R11, and INFOTIM uses R6 to R9 as well.
*
INFOTXT  BCTR  3,0
         EX    3,INFOMOVE
         LA    1,1(3,1)
         BR    10
INFOMOVE MVC   0(0,1),0(2)
INFONUM  ST    3,INUMBER
         CVD   3,IWORK
         MVC   IEDIT,DIGITS
         ED    IEDIT,IWORK+4
         LA    2,IEDIT
INFONUM1 CLI   0(2),C' '
         BNE   INFONUM2
         LA    2,1(,2)
         B     INFONUM1
INFONUM2 MVC   0(1,1),0(2)
         LA    1,1(,1)
         LA    2,1(,2)
         LA    3,IEDIT+8
         CR    2,3
         BL    INFONUM2
         BR    10
INFOS    CLC   INUMBER,ONE         One hour, but two hours
         BER   10
         MVI   0(1),C's'
         LA    1,1(,1)
         BR    10
INFOHEX  UNPK  HEXWORK(5),0(3,2)
         TR    HEXWORK(4),HEXTAB-240
         MVC   0(4,1),HEXWORK
         LA    1,4(,1)
         BR    10
INFOTIM  ST    1,ISAVE
         ST    11,ISAVE+4
         BAL   11,FMTTIME
         LM    1,1,ISAVE
         L     11,ISAVE+4
         MVC   0(20,1),TYEAR
         LA    1,20(,1)
         BR    11
INFOPUT  LA    2,ILINE
         LR    3,1
         SR    3,2
         BAL   10,PRINT
         MVC   ILINE,BLANKS80
         LA    1,ILINE
         BR    11
*
*  SYSSTAT, SYSSTAT DEVICES (or UCB), and SYSSTAT STORAGE
*
CMDSTAT  LR    7,5                 R7 = how much was typed
         L     5,AINFOADM
         LTR   7,7                 Step over blanks
         BNP   *+20
         CLI   0(4),C' '
         BNE   *+12
         LA    4,1(,4)
         BCT   7,*-12
         LA    1,ILINE
         MVC   ILINE,BLANKS80
         LTR   7,7
         BNP   STATSYS
         C     7,IEIGHT
         BNH   *+8
         LA    7,8
         MVC   IWORD,BLANKS
         BCTR  7,0
         EX    7,STATWORD
         OC    IWORD,BLANKS        Capitals
         CLC   IWORD,BLANKS
         BE    STATSYS
         CLC   IWORD,IDEVICES
         BE    STATDEV
         CLC   IWORD,IUCB
         BE    STATDEV
         CLC   IWORD,ISTORAGE
         BE    STATSTO
         LA    2,IMUSE
         LA    3,L'IMUSE
         B     SAYLINE
STATWORD MVC   IWORD(0),0(4)
*
*  The system as a whole
*
STATSYS  LA    2,ILSYS
         LA    3,ILSYSL
         BAL   10,INFOTXT
         MVC   0(11,1),LOADMSG+8   VERSION and its number
         LA    1,11(,1)
         BAL   11,INFOPUT
         BAL   11,OPENVOL          Read the file list
         LA    1,ILINE
         LA    2,ILIPL
         LA    3,ILIPLL
         BAL   10,INFOTXT
         MVC   0(4,1),LOADDEV
         LA    1,4(,1)
         LA    2,ILVOL
         LA    3,L'ILVOL
         BAL   10,INFOTXT
         MVC   0(6,1),VOLUME
         LA    1,6(,1)
         BAL   11,INFOPUT
         LA    2,ILTIME
         LA    3,L'ILTIME
         BAL   10,INFOTXT
         MVC   WORK,IPLTIME
         BAL   11,INFOTIM
         BAL   11,INFOPUT
         LA    2,ILUP
         LA    3,L'ILUP
         BAL   10,INFOTXT
         STCK  IWORK               Now, less the time of the IPL
         LM    2,3,IWORK
         SL    3,IPLTIME+4
         BC    3,*+6               Nothing to borrow
         BCTR  2,0
         SL    2,IPLTIME
         SRDL  2,12                Microseconds
         D     2,MINUTEUS
         LR    9,3                 R9 = minutes
         SR    8,8
         D     8,DAYMINS
         LR    3,9
         LR    7,8
         BAL   10,INFONUM
         LA    2,IDAYS
         LA    3,L'IDAYS
         BAL   10,INFOTXT
         BAL   10,INFOS
         MVI   0(1),C','
         LA    1,2(,1)
         SR    6,6
         D     6,HOURMINS
         LR    3,7
         BAL   10,INFONUM
         LA    2,IHOURS
         LA    3,L'IHOURS
         BAL   10,INFOTXT
         BAL   10,INFOS
         MVI   0(1),C','
         LA    1,2(,1)
         LR    3,6
         BAL   10,INFONUM
         LA    2,IMINUTES
         LA    3,L'IMINUTES
         BAL   10,INFOTXT
         BAL   10,INFOS
         BAL   11,INFOPUT
         LA    2,ILCPU
         LA    3,L'ILCPU
         BAL   10,INFOTXT
         STIDP ICPU                The machine says what it is
         LA    2,ICPU+4
         BAL   10,INFOHEX
         LA    2,ISERIAL
         LA    3,L'ISERIAL
         BAL   10,INFOTXT
         UNPK  HEXWORK(7),ICPU+1(4)
         TR    HEXWORK(6),HEXTAB-240
         MVC   0(6,1),HEXWORK
         LA    1,6(,1)
         BAL   11,INFOPUT
         BAL   10,MEMSIZE
         LA    1,ILINE
         LA    2,ILMEM
         LA    3,L'ILMEM
         BAL   10,INFOTXT
         L     3,IMEMORY
         SRL   3,10
         BAL   10,INFONUM
         LA    2,IKNUC
         LA    3,L'IKNUC
         BAL   10,INFOTXT
         L     3,ACOREEND
         S     3,ACORE
         LA    3,1023(,3)
         SRL   3,10
         BAL   10,INFONUM
         LA    2,IK
         LA    3,L'IK
         BAL   10,INFOTXT
         BAL   11,INFOPUT
         LA    2,ILDISK
         LA    3,L'ILDISK
         BAL   10,INFOTXT
         L     3,DSKSIZE
         BAL   10,INFONUM
         LA    2,IBLOCKS
         LA    3,L'IBLOCKS
         BAL   10,INFOTXT
         L     3,IFREE
         BAL   10,INFONUM
         LA    2,IFREETXT
         LA    3,L'IFREETXT
         BAL   10,INFOTXT
         L     3,IFILES
         BAL   10,INFONUM
         BAL   11,INFOPUT
         LA    2,ILUSERS           Who is logged on
         LA    3,L'ILUSERS
         BAL   10,INFOTXT
         SR    7,7
         L     9,ATERMTAB
         LA    8,MAXTERM
         USING TERM,9
STATUSR1 CLI   TON,1
         BNE   STATUSR2
         LTR   7,7
         BZ    *+12
         MVI   0(1),C','
         LA    1,2(,1)
         LA    7,1(,7)
         BAL   10,INFOUSER
         MVC   1(4,1),TNUMBER
         LA    1,5(,1)
STATUSR2 LA    9,TERMLEN(,9)
         BCT   8,STATUSR1
         LTR   7,7
         BNZ   STATUSR3
         MVC   0(6,1),INOBODY
         LA    1,6(,1)
STATUSR3 BAL   11,INFOPUT
         LA    2,IMORE
         LA    3,L'IMORE
         BAL   10,PRINT
         B     PROMPT
*
*  INFOUSER: add the name of the user of terminal R9. Uses R2.
*
INFOUSER LA    2,TUSER
INFOUSE1 CLI   0(2),C' '
         BER   10
         MVC   0(1,1),0(2)
         LA    1,1(,1)
         LA    2,1(,2)
         B     INFOUSE1
*
*  OPENVOL: read the file list, and count. In: FNAME, a name to look
*  for, such as DAVE. with the period.
*     Out:  IFILES and IFREE, files and blocks free on the disk
*           IOWN, IOWNBLKS, IOWNBYTS: those of the owner
*     Uses: everything but R5. Returns through R11.
*
OPENVOL  ST    11,ISAVE+8
         BAL   11,OPENLIST
         MVC   IOWNER,BLANKS80
         MVC   IOWNER(8),OWNER
         LA    1,IOWNER
         CLI   0(1),C' '
         BE    *+12
         LA    1,1(,1)
         B     *-12
         MVI   0(1),C'.'           DAVE. for example
         LA    2,IOWNER
         SR    1,2
         ST    1,ISAVE+12          Its length, less one
         XC    IFILES(20),IFILES
         L     7,DSKSIZE
         S     7,FIRSTBLK
         ST    7,IFREE
         L     9,ALIST
         LA    4,NFILES
         USING FILE,9
OPENVOL1 LA    9,FILELEN(,9)
         CLI   FILENAME,0
         BE    OPENVOL3
         L     7,IFILES
         LA    7,1(,7)
         ST    7,IFILES
         LH    8,FILEBLKS
         CLC   FILESTRT,FIRSTBLK
         BL    OPENVOL2            The core: in the system blocks
         L     7,IFREE
         SR    7,8
         ST    7,IFREE
OPENVOL2 L     1,ISAVE+12
         EX    1,OPENVOLC
         BNE   OPENVOL3
         A     8,IOWNBLKS
         ST    8,IOWNBLKS
         L     7,IOWNBYTS
         A     7,FILEBYTS
         ST    7,IOWNBYTS
         L     7,IOWN
         LA    7,1(,7)
         ST    7,IOWN
OPENVOL3 BCT   4,OPENVOL1
         L     11,ISAVE+8
         BR    11
OPENVOLC CLC   IOWNER(0),FILENAME
         DROP  9
*
*  MEMSIZE: how much memory is there? The service processor knows. If
*  it does not answer, look at one byte in every megabyte, until the
*  machine says that there is no such address.
*
*  The service processor also sends an interrupt, which we never allow.
*  While that waits it takes no more orders, so ask only once.
*     Out:  IMEMORY. Uses R0 to R3. Returns through R10.
*
MEMSIZE  CLC   IMEMORY,ZERO        Do we know it already?
         BNER  10
         L     2,ADISKBUF          The answer comes here
         XC    0(256,2),0(2)
         MVI   0(2),X'10'          It may take 4096 bytes
         L     1,IASKMEM
         DC    X'B2200012'         SERVC 1,2
         BNZ   MEMLOOK
         L     3,IMEGA             Wait for it, but not for ever
MEMWAIT  CLI   6(2),0
         BNE   MEMTOLD
         BCT   3,MEMWAIT
MEMTOLD  TM    7(2),X'10'          Did that go well?
         BZ    MEMLOOK
         SR    3,3                 Memory comes in pieces: how many,
         ICM   3,3,8(2)              and how many megabytes in each?
         BZ    MEMLOOK
         SR    1,1
         IC    1,10(,2)
         MR    0,3
         SLL   1,20
         LTR   1,1
         BNP   MEMLOOK
         ST    1,IMEMORY
         BR    10
MEMLOOK  L     1,IMEGA
MEMSIZE1 ST    1,IMEMORY
         MVC   RECOVER,AMEMEND
         IC    0,0(,1)
         XC    RECOVER,RECOVER
         A     1,IMEGA
         BC    14,MEMSIZE1         Less than 2048 MB
         BR    10
MEMEND   BR    10
*
*  The devices: every subchannel that has one
*
STATDEV  LA    2,IDEVHEAD
         LA    3,L'IDEVHEAD
         BAL   10,PRINT
         L     8,FIRSTSID
STATDEV1 LR    1,8                 R8 = the subchannel
         STSCH SCHIB
         BC    1,PROMPT            There are no more
         TM    SCHIB+5,X'01'
         BZ    STATDEV9
         MVC   IDEVNO,SCHIB+6
         XC    ISENSE,ISENSE
         MVC   ISENSE+4(2),I3505   These two are of a kind that cannot
         CLC   IDEVNO,RDRDEV         say what they are, so this comes
         BE    STATDEV2              from us
         MVC   ISENSE+4(2),I1403
         L     3,APRTDEV
         CLC   IDEVNO,0(3)
         BE    STATDEV2
         MVC   ISENSE+4(2),I2703   This one may be busy for a while
         C     8,NETSID
         BE    STATDEV2
         MVC   IWASON,SCHIB+5
         OI    SCHIB+5,X'80'       It must be on, to be asked
         MSCH  SCHIB
         XC    ISENSE,ISENSE
         LA    2,ISENSCCW          What are you?
         BAL   14,STARTIO
         TM    IWASON,X'80'
         BO    STATDEV2
         LR    1,8                 It was off, so leave it like that
         STSCH SCHIB
         NI    SCHIB+5,X'7F'
         MSCH  SCHIB
STATDEV2 MVC   ILINE,BLANKS80
         LA    1,ILINE+1
         LA    2,IDEVNO
         BAL   10,INFOHEX
         LA    1,ILINE+8
         ST    8,ISAVE
         LA    2,ISAVE+2
         BAL   10,INFOHEX
         LA    1,ILINE+15
         LA    2,ISENSE+4          The type of the device, or that of
         CLC   0(2,2),ZERO           its control unit
         BNE   *+8
         LA    2,ISENSE+1
         CLC   0(2,2),ZERO
         BE    STATDEV3
         BAL   10,INFOHEX
STATDEV3 LA    1,ILINE+22
         CLC   IDEVNO,CONDEV
         BNE   STATDEV4
         LA    2,IDCON
         B     STATDEVT
STATDEV4 CLC   IDEVNO,RDRDEV
         BNE   STATDEV5
         LA    2,IDRDR
         B     STATDEVT
STATDEV5 L     3,APRTDEV
         CLC   IDEVNO,0(3)
         BNE   STATDEV6
         LA    2,IDPRT
         B     STATDEVT
STATDEV6 CLC   IDEVNO,DSKDEV
         BNE   STATDEV7
         LA    2,IDDSK
         LA    3,L'IDDSK
         BAL   10,INFOTXT
         MVC   0(6,1),VOLUME
         LA    1,6(,1)
         C     8,BOOTSID
         BNE   STATDEV8
         LA    2,IDIPL
         LA    3,L'IDIPL
         BAL   10,INFOTXT
         B     STATDEV8
STATDEV7 L     9,ATERMTAB
         LA    4,MAXTERM
         USING TERM,9
         LA    2,IDNET
         C     8,NETSID
         BE    STATDEVT
STATTRM1 C     8,TSID
         BE    STATTRM2
         LA    9,TERMLEN(,9)
         BCT   4,STATTRM1
         LA    2,IDNONE            We do not know this one
         B     STATDEVT
STATTRM2 LA    2,IDTRM
         LA    3,L'IDTRM
         BAL   10,INFOTXT
         CLI   TON,1
         BNE   STATTRM3
         BAL   10,INFOUSER
         B     STATDEV8
STATTRM3 LA    2,ITNONE
         CLI   TCONN,1
         BNE   *+8
         LA    2,ITLOGON
         LA    3,L'ITNONE
         BAL   10,INFOTXT
         B     STATDEV8
         DROP  9
STATDEVT LA    3,L'IDCON
         BAL   10,INFOTXT
STATDEV8 BAL   11,INFOPUT
STATDEV9 LA    8,1(,8)
         B     STATDEV1
*
*  The storage map, with the highest address on top
*
STATSTO  BAL   10,MEMSIZE
         LA    2,IMAPHEAD
         LA    3,L'IMAPHEAD
         BAL   10,PRINT
         L     7,AIMAP
         MVC   4(4,7),IMEMORY      Where the first one ends
         LA    8,NIMAP
STATSTO1 MVC   ILINE,BLANKS80
         CLC   0(4,7),4(7)
         BNE   STATSTO2
         MVI   ILINE+10,C'-'       A line between two groups
         MVC   ILINE+11(50),ILINE+10
         LA    1,ILINE+61
         B     STATSTO3
STATSTO2 CLC   0(4,7),IMEMORY      This machine may be smaller
         BNL   STATSTO4
         LA    1,ILINE+1
         LR    2,7
         BAL   10,INFOHEX
         LA    2,2(,7)
         BAL   10,INFOHEX
         MVI   ILINE+10,C'|'
         MVC   ILINE+12(36),8(7)
         L     3,4(,7)             Its size
         S     3,0(,7)
         LA    3,1023(,3)
         SRL   3,10
         CVD   3,IWORK
         MVC   IEDIT,DIGITS
         ED    IEDIT,IWORK+4
         MVC   ILINE+47(6),IEDIT+2
         MVI   ILINE+53,C'K'
         L     3,0(,7)             The lock that the machine has on it
         ISKE  2,3
         SRL   2,4
         STC   2,ILINE+58
         OI    ILINE+58,X'F0'
         MVI   ILINE+60,C'|'
         L     3,4(,7)
         BCTR  3,0
         ST    3,ISAVE
         LA    1,ILINE+62
         LA    2,ISAVE
         BAL   10,INFOHEX
         LA    2,ISAVE+2
         BAL   10,INFOHEX
STATSTO3 BAL   11,INFOPUT
STATSTO4 LA    7,44(,7)
         BCT   8,STATSTO1
         LA    2,IMAPNOTE
         LA    3,L'IMAPNOTE
         BAL   10,PRINT
         B     PROMPT
*
*  PROFILE: about the one who asks
*
CMDPROF  L     5,AINFOADM
         BAL   11,OPENVOL          This sets OWNER, too
         MVC   ILINE,BLANKS80
         LA    1,ILINE
         LA    2,IPUSER
         LA    3,L'IPUSER
         BAL   10,INFOTXT
         MVC   0(8,1),OWNER
         LA    1,8(,1)
         BAL   11,INFOPUT
         LA    2,IPTERM
         LA    3,L'IPTERM
         BAL   10,INFOTXT
         L     9,CURTERM
         LTR   9,9
         BNZ   PROF1
         LA    2,IPCON
         LA    3,L'IPCON
         BAL   10,INFOTXT
         BAL   11,INFOPUT
         B     PROF3
         USING TERM,9
PROF1    MVC   0(4,1),TNUMBER
         LA    1,4(,1)
         LA    2,IPLINES
         LA    3,L'IPLINES
         BAL   10,INFOTXT
         LH    3,TNROWS
         LA    3,4(,3)
         BAL   10,INFONUM
         MVC   0(6,1),IPLINE2
         LA    1,6(,1)
         BAL   11,INFOPUT
         LA    2,IPNOW
         LA    3,L'IPNOW
         BAL   10,INFOTXT
         MVC   WORK,TSINCE
         BAL   11,INFOTIM          R9 changes
         BAL   11,INFOPUT
         LA    2,IPLAST
         LA    3,L'IPLAST
         BAL   10,INFOTXT
         L     9,CURTERM
         MVC   WORK,TBEFORE
         CLC   TBEFORE(4),ZERO
         BNE   PROF2
         LA    2,IPFIRST
         LA    3,L'IPFIRST
         BAL   10,INFOTXT
         BAL   11,INFOPUT
         B     PROF3
PROF2    BAL   11,INFOTIM
         BAL   11,INFOPUT
         DROP  9
PROF3    LA    2,IPFILES
         LA    3,L'IPFILES
         BAL   10,INFOTXT
         L     3,IOWN
         BAL   10,INFONUM
         BAL   11,INFOPUT
         LA    2,IPSPACE
         LA    3,L'IPSPACE
         BAL   10,INFOTXT
         L     3,IOWNBLKS
         BAL   10,INFONUM
         LA    2,IPBLOCK
         LA    3,L'IPBLOCK
         BAL   10,INFOTXT
         BAL   10,INFOS
         LA    2,IPSPACE2
         LA    3,L'IPSPACE2
         BAL   10,INFOTXT
         L     3,IOWNBYTS
         BAL   10,INFONUM
         LA    2,IPSPACE3
         LA    3,L'IPSPACE3
         BAL   10,INFOTXT
         BAL   10,INFOS
         BAL   11,INFOPUT
         B     PROMPT
         DROP  5
*
         DS    0D
IWORK    DS    XL8
ICPU     DS    XL8
IPLTIME  DC    XL8'00'             When this IPL was
ISENSCCW DC    X'E4',AL3(ISENSE),X'2000',H'7'   Tell what you are
ISAVE    DC    4F'0'
INUMBER  DC    F'0'
IFILES   DC    F'0'                Keep these five together
IOWN     DC    F'0'
IOWNBLKS DC    F'0'
IOWNBYTS DC    F'0'
IFREE    DC    F'0'
IMEMORY  DC    F'0'
IMEGA    DC    X'00100000'
IASKMEM  DC    X'00020001'         Order: tell about this machine
IEIGHT   DC    F'8'
AMEMEND  DC    A(MEMEND+X'80000000')
APRTDEV  DC    A(PRTDEV)
ACORE    DC    A(CORE)
ACOREEND DC    A(COREEND)
AIMAP    DC    A(IMAP)
ISENSE   DC    XL8'00'
I3505    DC    X'3505'
I1403    DC    X'1403'
I2703    DC    X'2703'
IDEVNO   DC    XL2'00'
         DC    X'00'               For UNPK
IWASON   DC    X'00'
IEDIT    DC    CL8' '
IWORD    DC    CL8' '
IOWNER   DC    CL52' '
ILINE    DC    CL100' '
IDEVICES DC    CL8'DEVICES'
IUCB     DC    CL8'UCB'
ISTORAGE DC    CL8'STORAGE'
ILSYS    DC    C'System      PICO/OS '
ILSYSL   EQU   *-ILSYS
ILIPL    DC    C'IPL from    device '
ILIPLL   EQU   *-ILIPL
ILVOL    DC    C', volume '
ILTIME   DC    C'IPL time    '
ILUP     DC    C'Running     '
IDAYS    DC    C' day'
IHOURS   DC    C' hour'
IMINUTES DC    C' minute'
ILCPU    DC    C'CPU         type '
ISERIAL  DC    C', serial '
ILMEM    DC    C'Storage     '
IKNUC    DC    C'K, of which the nucleus takes '
IK       DC    C'K'
ILDISK   DC    C'Disk        '
IBLOCKS  DC    C' blocks, of which '
IFREETXT DC    C' are free. Files: '
ILUSERS  DC    C'Logged on   '
INOBODY  DC    C'nobody'
IMORE    DC    C'More: SYSSTAT DEVICES, SYSSTAT STORAGE'
IDEVHEAD DC    C' Number Subch  Type   What it is'
IDCON    DC    CL40'Console: the operator'
IDRDR    DC    CL40'Card reader'
IDPRT    DC    CL40'Printer'
IDNET    DC    CL40'Telephone line, for network messages'
IDNONE   DC    CL40'Not used by PICO/OS'
IDDSK    DC    C'Disk, volume '
IDIPL    DC    C', the IPL device'
IDTRM    DC    C'Terminal: '
ITNONE   DC    CL32'not connected'
ITLOGON  DC    CL32'nobody is logged on'
IMAPHEAD DC    C' Start      Storage area                        Size  Key  End'
IMAPNOTE DC    C'All users share this storage. See EXPLAIN ADDRESS'
IPUSER   DC    C'User        '
IPTERM   DC    C'Terminal    '
IPLINES  DC    C', a 3270 with '
IPLINE2  DC    C' lines'
IPCON    DC    C'the console. It belongs to the operator.'
IPNOW    DC    C'Logged on   '
IPLAST   DC    C'Last logon  '
IPFIRST  DC    C'none on record'
IPFILES  DC    C'Files       '
IPSPACE  DC    C'Space       '
IPBLOCK  DC    C' block'
IPSPACE2 DC    C', holding '
IPSPACE3 DC    C' character'
IMUSE    DC    C'PCR018E USE SYSSTAT, SYSSTAT DEVICES OR SYSSTAT STORAGE'
*
*  The map. The first line ends where the memory ends. Two zeros draw
*  a line.
*
         DS    0F
IMAP     DC    X'0028000000000000',CL36'Not used ........................'
         DC    2F'0',CL36' '
         DC    X'0024000000280000',CL36'Programs that called a command ..'
         DC    X'0020000000240000',CL36'Editor: the order of the lines ..'
         DC    X'0010000000200000',CL36'Editor: the lines ...............'
         DC    X'000A800000100000',CL36'Not used ........................'
         DC    X'000A0000000A8000',CL36'Network messages ................'
         DC    X'0009C000000A0000',CL36'Not used ........................'
         DC    2F'0',CL36' '
         DC    X'000900000009C000',CL36'Terminals and their screens .....'
         DC    X'0008800000090000',CL36'The file list ...................'
         DC    X'0008000000088000',CL36'The system log ..................'
         DC    X'0004000000080000',CL36'Lines for the DD statements .....'
         DC    X'0003800000040000',CL36'Lines for the printer ...........'
         DC    X'0003000000038000',CL36'The job .........................'
         DC    2F'0',CL36' '
         DC    X'0002000000030000',CL36'Program area ....................'
         DC    2F'0',CL36' '
         DC    X'0001000000020000',CL36'The file being used .............'
         DC    X'0000F00000010000',CL36'Registers of waiting programs ...'
         DC    A(COREEND),X'0000F000',CL36'Free, for a larger nucleus ......'
         DC    X'00001000',A(COREEND),CL36'Nucleus: PICO1.CORE .............'
         DC    X'0000000000001000',CL36'PSWs and work areas .............'
NIMAP    EQU   (*-IMAP)/44
         DS    0H
* ---------------------------------------------------------------------
*  NAMEADM: Name Administration
*
*  RENAME, COPY, APPEND, PERMIT and LISTDS: what one can do to a file
*  as a whole.
* ---------------------------------------------------------------------
         DS    0D
NAMEADM  DS    0H
*
*  RENAME old new. The name is all that changes: the text stays where
*  it is on the disk. The type of the old name is added to a new one
*  without a type. GETNAME needs R4 and R5, so the base here is R7.
*
*  COPY old new. The rules for the new name are the same. For the old
*  one it is enough if they may read it.
*
*  APPEND from to. This adds the first text to the end of the second.
*  They must be allowed to change the second one, and it must exist.
*
         USING NAMEADM,7
CMDCOPY  L     7,ANAMEADM
         MVI   ICOPY,1
         B     RENBOTH
CMDAPP   L     7,ANAMEADM
         MVI   ICOPY,2
         B     RENBOTH
CMDREN   L     7,ANAMEADM
         MVI   ICOPY,0
RENBOTH  DS    0H
         MVC   DEFTYPE,TTEXT
         BAL   11,OPENLIST
         BAL   11,GETNAME
         LTR   8,8
         BZ    RENUSE
         BM    RENBAD
         STM   4,5,NSAVE
         CLI   ICOPY,0
         BNE   RENREAD
         CLC   FNAME,LOGFILE       The system needs that one
         BE    SYSFILE
         L     9,AUSRWRIT          May they change it?
         BALR  9,9
RENREAD  BAL   11,FINDFILE
         LTR   9,9
         BZ    NOFILE
         USING FILE,9
         CLI   FILETYPE,2
         BNL   SYSFILE
         ST    9,NSAVE+8
         LA    1,FNAME+44          The type is what follows the last
RENTYPE1 BCTR  1,0                   period
         CLI   0(1),C'.'
         BNE   RENTYPE1
         MVC   DEFTYPE,1(1)
         LM    4,5,NSAVE
         BAL   11,GETNAME
         LTR   8,8
         BZ    RENUSE
         BM    RENBAD
         LTR   5,5                 Anything after it?
         BNP   RENAME1
         CLI   0(4),C' '
         BNE   RENUSE
         LA    4,1(,4)
         BCT   5,*-12
RENAME1  L     9,AUSRWRIT          May they have that name?
         BALR  9,9
         CLI   ICOPY,2
         BE    APPENDIT
         L     9,NSAVE+8
         CLI   FILETYPE,1          Only a program can be called PROG,
         BE    RENPROG               and it must be
         CLI   NAMEPROG,0
         BNE   RENKIND
         B     RENAME2
RENPROG  CLI   NAMEPROG,0
         BE    RENKIND
RENAME2  BAL   11,FINDFILE
         LTR   9,9
         BNZ   RENUSED
         L     9,NSAVE+8
         CLI   ICOPY,1
         BE    COPYIT
         MVC   FILENAME,FNAME
         BAL   11,WRITLIST
         LA    2,IMDONE
         LA    3,L'IMDONE
         B     RENSAY
APPENDIT CLC   FNAME,LOGFILE
         BE    SYSFILE
         BAL   11,FINDFILE
         LTR   9,9
         BZ    NOFILE
         CLI   FILETYPE,0          Two texts?
         BNE   APPKIND
         ST    9,OLDENTRY
         L     8,FILEBYTS          R8 = the length of the second one
         L     9,NSAVE+8
         CLI   FILETYPE,0
         BNE   APPKIND
         LR    1,8
         A     1,FILEBYTS
         C     1,FILEMAX
         BH    APPBIG
         MVI   NEWTYPE,0
         MVI   LOCFILE,X'06'
         MVI   FMOVE,X'42'
         BAL   11,FILEIO           Read the first one, and put it aside
         L     2,APPBUF
         L     3,FILEBYTS
         LR    5,3
         L     4,AFILEBUF
         MVCL  2,4
         L     2,APPBUF            How many lines is that?
         LR    3,2
         A     3,FILEBYTS
         SR    4,4
         SR    1,1
APPCOUNT CR    2,3
         BNL   APPREAD
         IC    1,0(,2)
         LA    2,1(1,2)
         BCTR  4,0
         B     APPCOUNT
APPREAD  LPR   4,4
         ST    4,NSAVE
         L     6,FILEBYTS          Now the second one. Then the first
         L     9,OLDENTRY            goes behind it.
         BAL   11,FILEIO
         L     2,AFILEBUF
         AR    2,8
         LR    3,6
         L     4,APPBUF
         LR    5,6
         MVCL  2,4
         LA    7,0(6,8)            PUTFILE wants the length here
         BAL   11,PUTFILE
         L     7,ANAMEADM
         L     5,AINFOADM
         USING INFOADM,5           Its routines help with the message
         MVC   ILINE,BLANKS80      12 LINES ADDED TO THE END OF
         MVC   ILINE(8),IMADDED
         LA    1,ILINE+8
         L     3,NSAVE
         BAL   10,INFONUM
         MVC   0(5,1),IMLINE
         LA    1,5(,1)
         CLC   INUMBER,ONE
         BE    *+12
         MVI   0(1),C'S'
         LA    1,1(,1)
         LR    4,1                 In case it does not fit
         MVC   0(21,1),IMADDEND
         MVC   21(44,1),FNAME
         LA    1,65(,1)
         BAL   10,APPTRIM
         C     3,APPWIDE
         BNH   SAYLINE
         MVC   0(10,4),IMADDTO     A very long name: say it shorter
         MVC   10(44,4),FNAME
         LA    1,54(,4)
         BAL   10,APPTRIM
         B     SAYLINE
APPTRIM  BCTR  1,0                 Back up over the blanks
         CLI   0(1),C' '
         BE    APPTRIM
         LA    3,1(,1)
         LA    2,ILINE
         SR    3,2
         BR    10
         DROP  5
APPKIND  LA    2,IMTEXTS
         LA    3,L'IMTEXTS
         B     SAYLINE
APPBIG   LA    2,IMTOOBIG
         LA    3,L'IMTOOBIG
         B     SAYLINE
COPYIT   MVC   NEWTYPE,FILETYPE    Read the one, and write the other
         XC    OLDENTRY,OLDENTRY
         BAL   11,FINDFREE
         LTR   9,9
         BZ    LISTFULL
         L     9,NSAVE+8
         MVI   LOCFILE,X'06'
         MVI   FMOVE,X'42'
         BAL   11,FILEIO
         L     7,FILEBYTS          PUTFILE wants the length here
         BAL   11,PUTFILE
         L     7,ANAMEADM
         LA    2,IMCOPIED
         LA    3,L'IMCOPIED
         B     RENSAY
RENUSED  LA    2,IMUSED
         LA    3,L'IMUSED
RENSAY   S     2,AMSGS             SAYNAME adds this again
         B     SAYNAME
RENUSE   LA    2,IMRENUSE
         LA    3,L'IMRENUSE
         CLI   ICOPY,1
         BNE   *+12
         LA    2,IMCOPUSE
         LA    3,L'IMCOPUSE
         CLI   ICOPY,2
         BNE   *+12
         LA    2,IMAPPUSE
         LA    3,L'IMAPPUSE
         B     SAYLINE
RENBAD   LA    2,NAMEBAD-MSGS
         LA    3,L'NAMEBAD
         B     SAYDONE
RENKIND  LA    2,IMKIND
         LA    3,L'IMKIND
         B     SAYLINE
*
*  PERMIT file user READ: let one other user read a file. With NONE,
*  it takes that back. The file list has a byte for every user.
*
CMDPERM  L     7,ANAMEADM
         MVC   DEFTYPE,TTEXT
         BAL   11,OPENLIST
         BAL   11,GETNAME
         LTR   8,8
         BZ    PERMUSE
         BM    RENBAD
         MVC   NFILE,FNAME
         BAL   11,GETNAME          Who?
         LTR   8,8
         BNP   PERMUSE
         CLC   PARTS,ONE
         BNE   PERMUSE
         MVC   NUSER(8),NAMEWORK
         MVI   NRIGHT,1
         BAL   11,GETNAME          READ, if they do not say
         LTR   8,8
         BZ    PERM1
         BM    PERMUSE
         CLC   NAMEWORK(9),NREAD
         BE    PERM0
         MVI   NRIGHT,0
         CLC   NAMEWORK(9),NNONE
         BNE   PERMUSE
PERM0    BAL   11,GETNAME          And nothing after it
         LTR   8,8
         BNZ   PERMUSE
PERM1    MVC   FNAME,NFILE
         CLC   FNAME(6),PICO1DOT   Everybody may read those, or nobody
         BE    SYSFILE
         L     9,AUSRWRIT          Only the owner decides
         BALR  9,9
         BAL   11,FINDFILE
         LTR   9,9
         BZ    NOFILE
         LA    1,FNAME             The owner does not need one
         LA    2,NUSER
PERM2    CLC   0(1,1),0(2)
         BNE   PERM3
         LA    1,1(,1)
         LA    2,1(,2)
         B     PERM2
PERM3    CLI   0(1),C'.'
         BNE   PERM4
         CLI   0(2),C' '
         BNE   PERM4
         LA    2,NMOWNER
         LA    3,L'NMOWNER
         B     SAYLINE
PERM4    MVC   NAMEWORK(8),NUSER
         L     7,AUSERADM          Look for the user
         LA    1,USRFIND2-USERADM(,7)
         BALR  10,1
         L     7,ANAMEADM
         MVC   NAMEWORK(8),NUSER
         LTR   8,8
         BNZ   PERM5
         L     7,AUSERADM
         LA    1,CMDDELU3-USERADM(,7)
         BR    1                   There is none
PERM5    S     8,AFILEBUF
         SRL   8,6                 R8 = their number, 0 to 3
         LA    1,FILEPERM(8)
         MVC   0(1,1),NRIGHT
         BAL   11,WRITLIST
         L     5,AINFOADM
         USING INFOADM,5
         MVC   ILINE,BLANKS80
         LA    1,ILINE
         LA    2,NMMAY
         LA    3,L'NMMAY
         CLI   NRIGHT,1
         BE    PERM6
         LA    2,NMNOT
PERM6    LR    4,2
         BAL   10,INFOTXT
         LA    2,NUSER
         BAL   10,NAMEADD
         LA    2,NMAYREAD
         LA    3,L'NMAYREAD
         CLI   NRIGHT,1
         BE    PERM7
         LA    2,NMAYNOT
         LA    3,L'NMAYNOT
PERM7    BAL   10,INFOTXT
         LA    2,NFILE
         BAL   10,NAMEADD
         LA    2,ILINE
         LR    3,1
         SR    3,2
         B     SAYLINE
PERMUSE  LA    2,NMPUSE
         LA    3,L'NMPUSE
         B     SAYLINE
*
*  NAMEADD: add the name at R2 to the line at R1. It ends at a blank,
*  and an owner or a type at a period too, if R0 is not zero.
*     Uses: R2. Returns through R10.
*
NAMEADD  SR    0,0
NAMEADD1 CLI   0(2),C' '
         BER   10
         LTR   0,0
         BZ    *+10
         CLI   0(2),C'.'
         BER   10
         MVC   0(1,1),0(2)
         LA    1,1(,1)
         LA    2,1(,2)
         B     NAMEADD1
*
*  LISTDS file: all there is to know about one file
*
CMDLDS   L     7,ANAMEADM
         MVC   DEFTYPE,TTEXT
         BAL   11,OPENLIST
         BAL   11,NEEDNAME
         BAL   11,FINDFILE
         LTR   9,9
         BZ    NOFILE
         ST    9,NSAVE
         MVC   NFILE,FNAME
         L     5,AINFOADM
         MVC   ILINE,BLANKS80
         LA    1,ILINE
         MVC   0(NLABEL,1),NLNAME
         LA    1,NLABEL(,1)
         LA    2,NFILE
         BAL   10,NAMEADD
         BAL   11,INFOPUT
         MVC   0(NLABEL,1),NLOWNER
         LA    1,NLABEL(,1)
         LA    2,NFILE
         LA    0,1
         BAL   10,NAMEADD1
         BAL   11,INFOPUT
         MVC   0(NLABEL,1),NLTYPE
         LA    1,NLABEL(,1)
         LA    2,NFILE+44          The type is after the last period
LDSTYPE1 BCTR  2,0
         CLI   0(2),C'.'
         BNE   LDSTYPE1
         LA    2,1(,2)
         BAL   10,NAMEADD
         SR    4,4
         IC    4,FILETYPE
         CH    4,NTHREE
         BNH   *+8
         LA    4,3
         MH    4,NKINDLEN
         LA    2,NKINDS(4)
         LA    3,L'NKINDS
         BAL   10,INFOTXT
         BAL   11,INFOPUT
         MVC   0(NLABEL,1),NLSIZE
         LA    1,NLABEL(,1)
         L     3,FILEBYTS
         BAL   10,INFONUM
         LA    2,NBYTES
         LA    3,L'NBYTES
         BAL   10,INFOTXT
         BAL   10,INFOS
         CLI   FILETYPE,0          Count the lines of a text
         BNE   LDSSIZE2
         ST    1,NSAVE+4
         MVI   LOCFILE,X'06'
         MVI   FMOVE,X'42'
         BAL   11,FILEIO
         L     2,AFILEBUF
         LR    4,2
         A     4,FILEBYTS
         SR    3,3
         SR    6,6
LDSLINES CR    2,4
         BNL   LDSSIZE1
         IC    6,0(,2)
         LA    2,1(6,2)
         LA    3,1(,3)
         B     LDSLINES
LDSSIZE1 L     1,NSAVE+4
         MVC   0(4,1),NIN
         LA    1,4(,1)
         BAL   10,INFONUM
         MVC   0(5,1),NLINET
         LA    1,5(,1)
         BAL   10,INFOS
LDSSIZE2 BAL   11,INFOPUT
         MVC   0(NLABEL,1),NLSAVED
         LA    1,NLABEL(,1)
         MVC   WORK(4),FILETIME
         XC    WORK+4(4),WORK+4
         BAL   11,INFOTIM          This changes R6 to R9
         L     7,ANAMEADM
         L     9,NSAVE
         BAL   11,INFOPUT
         MVC   0(NLABEL,1),NLDISK
         LA    1,NLABEL(,1)
         MVC   0(6,1),VOLUME
         LA    1,6(,1)
         LA    2,NBLOCK
         LA    3,L'NBLOCK
         BAL   10,INFOTXT
         LH    8,FILEBLKS          R8 = the last block
         A     8,FILESTRT
         BCTR  8,0
         CLI   FILETYPE,2          The nucleus is in two pieces
         BNE   *+8
         LA    8,PART1+1
         CLC   FILEBLKS,ONE+2
         BE    LDSDISK1
         MVI   0(1),C's'
         LA    1,1(,1)
LDSDISK1 MVI   0(1),C' '
         LA    1,1(,1)
         L     3,FILESTRT
         BAL   10,INFONUM
         CLC   FILEBLKS,ONE+2
         BE    LDSDISK2
         MVC   0(4,1),NTO
         LA    1,4(,1)
         LR    3,8
         BAL   10,INFONUM
         CLI   FILETYPE,2
         BNE   LDSDISK2
         LA    2,NAND
         LA    3,L'NAND
         BAL   10,INFOTXT
         LA    3,71+PART2
         BAL   10,INFONUM
LDSDISK2 BAL   11,INFOPUT
         MVC   0(NLABEL,1),NLREAD
         LA    1,NLABEL(,1)
         LA    2,NREVERY
         LA    3,L'NREVERY
         CLC   NFILE,LOGFILE
         BE    LDSCON
         CLI   FILETYPE,3
         BE    LDSCON
         CLC   NFILE(6),PICO1DOT
         BE    LDSREAD9
         LA    2,NRYOU
         LA    3,L'NRYOU
         MVC   FNAME,NFILE         Is it theirs?
         LR    6,1
         L     1,NUSRMAY
         ST    9,NSAVE
         BALR  10,1                It changes R2, R3, R6 and R8
         C     1,TWO
         LA    1,ILINE+NLABEL
         LA    2,NRYOU
         LA    3,L'NRYOU
         BNE   LDSREAD9
         LA    2,NROWNER
         LA    3,L'NROWNER
         BAL   10,INFOTXT
         CLC   FILEPERM,ZERO
         BE    LDSREAD8
         ST    1,NSAVE+4           Then who else?
         MVC   NAMEWORK(8),BLANKS
         L     7,AUSERADM
         LA    1,USRFIND2-USERADM(,7)
         BALR  10,1
         L     7,ANAMEADM
         L     1,NSAVE+4
         L     8,AFILEBUF
         LA    6,FILEPERM
         LA    4,MAXUSR
LDSREAD1 CLI   0(6),1
         BNE   LDSREAD2
         MVC   0(2,1),NCOMMA
         LA    1,2(,1)
         MVC   NUSER(8),0(8)
         LA    2,NUSER
         BAL   10,NAMEADD
LDSREAD2 LA    6,1(,6)
         LA    8,USRLEN(,8)
         BCT   4,LDSREAD1
LDSREAD8 BAL   11,INFOPUT
         B     PROMPT
LDSCON   LA    2,NRCON
         LA    3,L'NRCON
LDSREAD9 BAL   10,INFOTXT
         B     LDSREAD8
         DROP  5
         DS    0F
NUSRMAY  DC    A(USRMAY)
NTHREE   DC    H'3'
NKINDLEN DC    AL2(L'NKINDS)
NFILE    DC    CL44' '
         DC    C' '                Always a blank
NUSER    DC    CL9' '
NRIGHT   DC    X'00'
NREAD    DC    CL9'READ'
NNONE    DC    CL9'NONE'
NMPUSE   DC    C'PUS021E USE PERMIT LIKE THIS: PERMIT NOTES ANNA READ'
NMOWNER  DC    C'PUS022E THE OWNER DOES NOT NEED A PERMIT'
NMMAY    DC    C'PUS023I '
NMNOT    DC    C'PUS024I '
NMAYREAD DC    C' MAY NOW READ '
NMAYNOT  DC    C' HAS NO PERMIT FOR '
NLNAME   DC    CL12'Name'
NLABEL   EQU   L'NLNAME
NLOWNER  DC    CL12'Owner'
NLTYPE   DC    CL12'Type'
NLSIZE   DC    CL12'Size'
NLSAVED  DC    CL12'Saved'
NLDISK   DC    CL12'On disk'
NLREAD   DC    CL12'Readers'
NKINDS   DC    CL22': lines of text'
         DC    CL22': a program'
         DC    CL22': the nucleus'
         DC    CL22': a list of the system'
NBYTES   DC    C' character'
NIN      DC    C' in '
NLINET   DC    C' line'
NBLOCK   DC    C', block'
NTO      DC    C' to '
NAND     DC    C', and 72 to '
NCOMMA   DC    C', '
NRCON    DC    C'only the console'
NREVERY  DC    C'everybody'
NRYOU    DC    C'the owner, and you'
NROWNER  DC    C'the owner'
         DS    0F
APPBUF   DC    X'00018000'         32 KB, just after FILEBUF
NSAVE    DC    4F'0'
APPWIDE  DC    F'79'               The longest line of a 3270
IMRENUSE DC    C'PDS039E USE RENAME LIKE THIS: RENAME OLDNAME NEWNAME'
IMCOPUSE DC    C'PDS043E USE COPY LIKE THIS: COPY NOTES NEWNOTES'
IMCOPIED DC    C'PDS044I COPIED. THE NEW FILE IS'
IMAPPUSE DC    C'PDS045E USE APPEND LIKE THIS: APPEND NOTES DIARY'
IMTEXTS  DC    C'PDS046E APPEND IS ONLY FOR TEXTS'
IMTOOBIG DC    C'PDS047E TOGETHER THEY ARE TOO LONG. NOTHING WAS ADDED'
IMADDED  DC    C'PDS048I '
IMLINE   DC    C' LINE'
IMADDTO  DC    C' ADDED TO '
IMADDEND DC    C' ADDED TO THE END OF '
IMDONE   DC    C'PDS040I THE NAME IS NOW'
IMUSED   DC    C'PDS041E THERE IS ALREADY A FILE'
IMKIND   DC    C'PDS042E THE TYPE PROG IS FOR PROGRAMS, AND ONLY FOR THEM'
ICOPY    DC    X'00'               0 RENAME, 1 COPY, 2 APPEND
         DS    0H
         DROP  7,9
* ---------------------------------------------------------------------
*  MSGADM: Message Administration
*
*  SEND user text: put a line on the screen of someone else. SEND
*  OPERATOR is for the console, and SEND ALL for everybody.
*
*  Only one command runs at a time, so everyone else is sitting at the
*  prompt, perhaps halfway through typing a command. We write only the
*  lines of text above that, and leave what they typed alone.
*
*  The base is R11, because TERMADM's routines use the others.
* ---------------------------------------------------------------------
         DS    0D
MSGADM   DS    0H
         USING MSGADM,11
         USING TERMADM,5
         USING TERM,9
CMDSEND  MVC   DEFTYPE,TTEXT
         BAL   11,OPENLIST
         BAL   11,GETNAME          Who?
         L     11,AMSGADM
         LTR   8,8
         BNP   SENDUSE
         CLC   PARTS,ONE
         BNE   SENDUSE
         MVC   MUSER(8),NAMEWORK
         MVC   MLINE,BLANKS80      FROM DAVE:
         MVC   MLINE(5),MFROM
         LA    1,MLINE+5
         LA    2,MOPER
         L     9,CURTERM
         LTR   9,9
         BZ    *+8
         LA    2,TUSER
         LA    3,8
SENDFROM CLI   0(2),C' '
         BE    SENDFRO2
         MVC   0(1,1),0(2)
         LA    1,1(,1)
         LA    2,1(,2)
         BCT   3,SENDFROM
SENDFRO2 MVI   0(1),C':'
         LA    1,2(,1)
SENDSKIP LTR   5,5                 The text, without the blanks in
         BNP   SENDUSE               front of it
         CLI   0(4),C' '
         BNE   SENDTRIM
         LA    4,1(,4)
         BCT   5,SENDSKIP
         B     SENDUSE
SENDTRIM LA    2,0(4,5)            R2 = just after its end
         BCTR  2,0
         CLI   0(2),C' '
         BNE   SENDQUOT
         BCT   5,SENDTRIM
SENDQUOT CLI   0(4),C''''          Quotes around it are not part of it
         BNE   SENDCOPY
         CLI   0(2),C''''
         BNE   SENDCOPY
         LA    4,1(,4)
         S     5,TWO
         BNP   SENDUSE
SENDCOPY C     5,MMOST
         BH    SENDLONG
         BCTR  5,0
         EX    5,SENDMVC
         LA    1,1(5,1)
         LA    2,MLINE
         SR    1,2
         ST    1,MLENGTH
         XC    MCOUNT,MCOUNT
         L     5,ATERMADM
         CLC   MUSER(8),MOPER
         BE    SENDCON
         L     9,ATERMTAB          Look at each of the terminals
         LA    1,MAXTERM
SENDTERM ST    1,MTERMS
         CLI   TON,1
         BNE   SENDNEXT
         CLI   TCONN,1
         BNE   SENDNEXT
         CLC   TUSER(8),MUSER
         BE    SENDTHIS
         CLC   MUSER(8),MALL
         BNE   SENDNEXT
         C     9,CURTERM           ALL means all the others
         BE    SENDNEXT
SENDTHIS MVC   MTLINES,TLINES      A message does not count for MORE
         MVI   ATTR,BRIGHT
         LA    7,MLINE
         L     3,MLENGTH
         BAL   10,ADDROW
         MVC   TLINES,MTLINES
         CLI   TATTN,0             If they have just pressed a key, they
         BNE   SENDDONE              get a new screen soon
         L     6,ATERMOUT
         MVI   0(6),BEEP
         LA    6,1(,6)
         LA    1,160               The third line of the screen
         BAL   10,GOTO
         LA    4,TROWS
         LH    1,TNROWS
SENDROWS MVI   0(6),X'1D'
         MVC   1(80,6),0(4)
         LA    6,81(,6)
         LA    4,80(,4)
         BCT   1,SENDROWS
         MVI   OUTCCW,X'01'        Write, and leave the rest alone
         BAL   10,SEND
         CLI   TCONN,1
         BNE   SENDNEXT            They have left
SENDDONE L     1,MCOUNT
         LA    1,1(,1)
         ST    1,MCOUNT
SENDNEXT LA    9,TERMLEN(,9)
         L     1,MTERMS
         BCT   1,SENDTERM
         CLC   MUSER(8),MALL
         BNE   SENDEND
SENDCON  L     9,CURTERM           The console
         LTR   9,9
         BNZ   SENDCON2
         CLC   MUSER(8),MALL
         BE    SENDEND
SENDCON2 XC    CURTERM,CURTERM
         LA    2,MLINE
         L     3,MLENGTH
         BAL   10,PRINT
         ST    9,CURTERM
         MVC   MCOUNT,ONE
SENDEND  MVC   FNAME,BLANKS80
         MVC   FNAME(8),MUSER
         LA    2,MSENT
         LA    3,L'MSENT
         CLC   MCOUNT,ZERO
         BNE   SENDSAY
         LA    2,MNOTON
         LA    3,L'MNOTON
         CLC   MUSER(8),MALL
         BNE   SENDSAY
         LA    2,MNOBODY
         LA    3,L'MNOBODY
         B     SAYLINE
SENDSAY  S     2,AMSGS             SAYNAME adds this again
         B     SAYNAME
SENDUSE  LA    2,MSGUSE
         LA    3,L'MSGUSE
         B     SAYLINE
SENDLONG LA    2,MSGLONG
         LA    3,L'MSGLONG
         B     SAYLINE
SENDMVC  MVC   0(0,1),0(4)
         DS    0F
MMOST    DC    F'63'
MLENGTH  DC    F'0'
MCOUNT   DC    F'0'                How many have seen it
MTERMS   DC    F'0'
MTLINES  DC    H'0'
MUSER    DC    CL8' '
MFROM    DC    C'FROM '
MOPER    DC    CL8'OPERATOR'
MALL     DC    CL8'ALL'
MLINE    DC    CL80' '
BEEP     EQU   X'C5'               Leave the keyboard, sound the alarm
MSGUSE   DC    C'PTM007E USE SEND LIKE THIS: SEND ANNA LUNCH?'
MSGLONG  DC    C'PTM008E THAT IS TOO LONG. USE AT MOST 63 LETTERS'
MSENT    DC    C'PTM009I SENT TO'
MNOBODY  DC    C'PTM011E NOBODY ELSE IS LOGGED ON'
MNOTON   DC    C'PTM010E NOT LOGGED ON:'
         DS    0H
         DROP  5,9,11
* ---------------------------------------------------------------------
*  NETADM: the network messages. All but this is in NETADM.ASM, for
*  there is little room left here. That is the file PICO1.NETADM.PROG.
*  At the IPL we put it at A0000.
* ---------------------------------------------------------------------
*  NETCALL: call it, if it is there
*     In:   R0 = what for: see NETADM. R2 to R5 may say more.
*           No register changes but R1. Returns through R14.
*
NETCALL  DS    0H
         USING NETCALL,1
         STM   0,15,NETREGS
         CLI   NETON,1
         BNE   NETCALL1
         L     7,ANETMEM
         LR    8,0
         BAL   14,16(8,7)
         L     1,ANETCALL
NETCALL1 LM    0,15,NETREGS
         BR    14
         DROP  1
*
*  NETLOAD: bring it in. If the disk does not have it, or has another
*  release of it, we do without.
*
NETLOAD  LR    5,1
         USING NETLOAD,5
         ST    14,NETBACK
         MVI   NETON,0
         XC    NETSID,NETSID
         CLC   DSKSID,ZERO
         BE    NETLOADX
         L     9,ALIST
         CLC   0(8,9),LISTMARK
         BNE   NETLOADX
         MVC   FNAME,NETFILE
         BAL   11,FINDFIL0
         LTR   9,9
         BZ    NETLOADX
         MVI   LOCFILE,X'06'
         MVI   FMOVE,X'42'
         BAL   11,FILEIO
         L     8,AFILEBUF
         CLC   36(4,8),NETMARK
         BNE   NETLOADX
         L     2,ANETMEM
         LA    3,X'FFF'            It is less than 16K, and what comes
         LA    3,X'FFF'(3,3)         after it may be anything
         LA    3,3(3,3)
         LR    9,3
         MVCL  2,8
         MVI   NETON,1
         LA    0,4
         LA    2,NETVEC
         L     1,ANETCALL
         BALR  14,1
NETLOADX L     14,NETBACK
         BR    14
         DROP  5
*
*  LISTBC and NETWORK
*
CMDLBC   BALR  7,0
         USING *,7
         LA    0,8
         B     CMDNET1
         DROP  7
CMDNET   LA    0,12
CMDNET1  BALR  7,0
         USING *,7
         LA    2,NETGONE-MSGS
         LA    3,L'NETGONE
         CLI   NETON,1
         BNE   SAYDONE
         L     1,ANETCALL
         BALR  14,1
         B     PROMPT
         DROP  7
         DS    0F
NETREGS  DC    16F'0'
NETBACK  DC    F'0'
ANETMEM  DC    X'000A0000'
*
*  What NETADM uses of the core. It has the same list, NVEC.
*
NETVEC   DC    A(PRINT,TELLABS,LOGADD,OPENLIST,FINDFIL0,FINDFREE)
         DC    A(FILEIO,PUTFILE,USERADM,USRFIND2,USRKEEP,FMTTIME)
         DC    A(FINDDEV,CURTERM,TUSER-TERM,FNAME,NAMEWORK,OLDENTRY)
         DC    A(NEWTYPE,LOCFILE,FMOVE,FILEBUF,WORK,TYEAR,NETALARM)
NETMARK  DC    C'NET1'
NETFILE  DC    CL44'PICO1.NETADM.PROG'
NETON    DC    X'00'               1 if NETADM is there
         DS    0H
* ---------------------------------------------------------------------
*  USERADM: User Administration
*
*  Whoever sits at a 3270 must log on first. The console need not: it
*  belongs to the operator, who also decides who the users are.
*
*  The users are in the file PICO1.USERS. We never keep a password. We
*  keep a number that is worked out from it, and that cannot be turned
*  back into the password. The recipe is a published one, called
*  SHA-256. To slow down anyone who tries to guess, we use it a
*  thousand times over. To give two people with the same password
*  different numbers, we mix in some salt: the time at which the
*  password was set.
*
*  The base is R7, which always comes from AUSERADM.
* ---------------------------------------------------------------------
         DS    0D
USERADM  DS    0H
         USING USERADM,7
         USING TERM,9
*
*  USRLINE: someone typed a line. If it is part of logging on, deal
*  with it here. If not, note it in the log and go back.
*     In:   R3 = its length. Changes no register but R1.
*
USRLINE  STM   0,15,USRREGS-USRLINE(1)
         L     7,AUSERADM
         MVC   OWNER,COWNER
         LA    4,MSGLINE           R4 = where the next letter goes
         L     9,LASTOWN           EXPLAIN alone is about the last message
         LTR   9,9                   that was seen here. Put away that of
         BZ    USRLAST1              the last device, and get our own.
         MVC   TLASTID,LASTID
         B     *+10
USRLAST1 MVC   LASTCON,LASTID
         L     9,CURTERM
         ST    9,LASTOWN
         MVC   LASTID,LASTCON
         LTR   9,9
         BZ    USRNOTE             The console
         MVC   LASTID,TLASTID
         CLI   TON,1
         BE    *+10
         MVC   LASTID,BLANKS       A new user begins with a clean slate
         MVC   OWNER,TUSER
         CLI   TLOG,0
         BNE   USRSTATE
         CLI   TON,1
         BNE   USRSTATE
         LA    1,TUSER
USRNOTE1 CLI   0(1),C' '           The log says who typed it
         BE    USRNOTE
         MVC   0(1,4),0(1)
         LA    4,1(,4)
         LA    1,1(,1)
         B     USRNOTE1
USRNOTE  CLC   INBUF(80),BLANKS80
         BE    USRBACK
         MVC   0(2,4),LOGCMD
         MVC   2(80,4),INBUF
         LA    2,MSGLINE
         LA    3,2(3,4)
         SR    3,2
         BAL   14,LOGADD
USRBACK  LM    0,15,USRREGS
         BR    14
*
*  TLOG says which answer we are waiting for: 0 a name, 1 a password,
*  2 a new password, 3 the same once more, 4 the old password
*
USRSTATE LTR   3,3
         BZ    PROMPT              Nothing was typed: ask again
         CLI   TLOG,0
         BE    USRNAME
         CLI   TLOG,2
         BE    USRNEW
         CLI   TLOG,3
         BE    USRAGAIN
*
*  1 or 4: is it the right password? If there is no such user, work
*  just as long, so as not to give that away.
*
         BAL   10,USRFIND
         LTR   8,8
         BNZ   USROLD1
         LA    8,USRNOONE
USROLD1  DS    0H
         USING USR,8
         LA    1,USALT
         BAL   10,USRHASH
         CLC   SHAH(32),UHASH
         BNE   USRWRONG
         CLI   UHAS,1
         BNE   USRWRONG
         CLI   TLOG,4
         BNE   USRIN
USRASK2  MVI   TLOG,2
         LA    2,USRMNEW
         LA    3,L'USRMNEW
         B     SAYLINE
USRWRONG MVI   TLOG,0
         LA    2,USRMBAD
         LA    3,L'USRMBAD
USRTELLN MVC   FNAME,BLANKS80
         MVC   FNAME(8),TUSER
USRTELL2 S     2,AMSGS             SAYNAME adds this again
         B     SAYNAME
*
*  They are in
*
USRIN    MVI   TLOG,0
         MVI   TON,1
         MVC   TBEFORE,ULAST       Keep the time, for PROFILE
         STCK  TSINCE
         MVC   ULAST,TSINCE
         LR    1,8                 Which of the users is this?
         S     1,AFILEBUF
         SRL   1,6
         STC   1,TSLOT
         MVC   USRISGST,UGUEST
         BAL   10,USRKEEP
         MVC   OWNER,TUSER
         CLI   EDLEFT,2            Were they editing when they left?
         BNE   USRIN2
         CLC   EDUSER,TUSER
         BNE   USRIN2
         LA    2,USRMEDIT
         LA    3,L'USRMEDIT
         BAL   10,TELLABS
USRIN2   LA    2,USRMHI
         LA    3,L'USRMHI
         MVC   FNAME,BLANKS80
         MVC   FNAME(8),TUSER
         S     2,AMSGS             ADDNAME adds this again
         BAL   11,ADDNAME
         BAL   10,TELLABS
         CLI   USRISGST,1
         BNE   USRIN3
         LA    2,USRMGST           How to stop being a guest
         LA    3,L'USRMGST
         BAL   10,TELLABS
USRIN3   LA    0,16                Are there new network messages?
         L     1,ANETCALL
         BALR  14,1
         B     PROMPT
*
*  0: the name. The word LOGON in front of it does no harm.
*
USRNAME  OC    INBUF(80),BLANKS80  Capitals
         LA    1,INBUF
         CLC   INBUF(6),USRLOGON
         BNE   USRNAME1
         LA    1,6(,1)
USRNAME1 MVC   TUSER,BLANKS
         LA    2,TUSER
         LA    4,9                 At most 8 letters
USRNAME2 CLI   0(1),C' '
         BE    USRNAME4
         BCT   4,USRNAME3
         MVI   TUSER,C'?'          Too long to be a name
         B     USRNAME4
USRNAME3 MVC   0(1,2),0(1)
         LA    1,1(,1)
         LA    2,1(,2)
         B     USRNAME2
USRNAME4 BAL   10,USRFIND
         CLC   USRENT,ZERO
         BE    USRNOBOD
         LTR   8,8
         BZ    USRASK1
         CLI   UHAS,1              A new user has no password yet
         BNE   USRASK2
USRASK1  MVI   TLOG,1
         B     PROMPT
USRNOBOD LA    2,USRMNONE
         LA    3,L'USRMNONE
         B     SAYLINE
*
*  2 and 3: a new password, twice
*
USRNEW   C     3,FOUR
         BL    USRSHORT
         C     3,USRMOST
         BH    USRSHORT
         STCK  TNEW                The salt
         LA    1,TNEW
         BAL   10,USRHASH
         MVC   TNEW+8(32),SHAH
         MVI   TLOG,3
         B     PROMPT
USRSHORT MVC   INBUF(80),BLANKS80
         LA    2,USRMSHOR
         LA    3,L'USRMSHOR
         B     SAYLINE
USRAGAIN LA    1,TNEW
         BAL   10,USRHASH
         CLC   SHAH(32),TNEW+8
         BE    USRAGAI2
         MVI   TLOG,2
         LA    2,USRMDIFF
         LA    3,L'USRMDIFF
         B     SAYLINE
USRAGAI2 BAL   10,USRFIND
         LTR   8,8                 Removed in the meantime?
         BZ    USRWRONG
         MVC   USALT(40),TNEW
         MVI   UHAS,1
         MVI   UGUEST,0            It is no longer the known password
         XC    TNEW,TNEW
         BAL   10,USRKEEP
         SR    4,4
         IC    4,TON
         MVI   TON,1
         LA    2,USRMSET
         LA    3,L'USRMSET
         BAL   10,TELLABS
         LTR   4,4
         BNZ   USRAGAI3
         LA    2,PFMSG-MSGS        The first time here
         LA    3,L'PFMSG
         BAL   10,TELL
USRAGAI3 LTR   4,4                 They only wanted another password?
         BZ    USRIN
         MVI   TLOG,0
         B     PROMPT
         DROP  8
*
*  PASSWORD: choose another password
*
CMDPASS  L     7,AUSERADM
         L     9,CURTERM
         LTR   9,9
         BZ    CMDPASS1
         MVI   TLOG,4
         B     PROMPT
CMDPASS1 LA    2,USRMCON
         LA    3,L'USRMCON
         B     SAYLINE
*
*  ADDUSER name, DELUSER name, and USERS. Only the console gets here.
*
CMDADDU  L     7,AUSERADM
         BAL   10,USRGET
         CLC   NAMEWORK(8),SYSOWNER
         BE    USRBADNM
         CLC   NAMEWORK(8),USRALL  These two mean something to SEND
         BE    USRBADNM
         CLC   NAMEWORK(8),USROPER
         BE    USRBADNM
         BAL   10,USRFIND2
         CLC   USRENT,ZERO
         BNE   CMDADDU1
         L     2,AFILEBUF          The first one. Make the file.
         L     3,FILEMAX
         SR    5,5
         MVCL  2,4
         MVC   FNAME,USRFILE
         XC    OLDENTRY,OLDENTRY
         MVI   NEWTYPE,3
         BAL   11,FINDFREE
         LTR   9,9
         BZ    LISTFULL
         L     7,USRBYTES
         BAL   11,PUTFILE
         L     7,AUSERADM
         BAL   10,USRFIND2
CMDADDU1 LTR   8,8
         BZ    CMDADDU2
         LA    2,USRMHAVE
         LA    3,L'USRMHAVE
         B     USRSAYN
CMDADDU2 L     8,AFILEBUF          Find a free place
         LA    4,MAXUSR
         USING USR,8
CMDADDU3 CLI   UNAME,0
         BE    CMDADDU4
         LA    8,USRLEN(,8)
         BCT   4,CMDADDU3
         LA    2,USRMFULL
         LA    3,L'USRMFULL
         B     SAYLINE
CMDADDU4 XC    0(USRLEN,8),0(8)
         MVC   UNAME,NAMEWORK
         BAL   10,USRKEEP
         LA    2,USRMADD
         LA    3,L'USRMADD
USRSAYN  MVC   FNAME,BLANKS80
         MVC   FNAME(8),NAMEWORK
         B     USRTELL2
*
CMDDELU  L     7,AUSERADM
         BAL   10,USRGET
         BAL   10,USRFIND2
         LTR   8,8
         BZ    CMDDELU3
         LR    2,8                 Their permits go too, or the next user
         S     2,AFILEBUF            in this place would have them
         SRL   2,6
         L     1,ALIST
         LA    4,NFILES
CMDDELU0 LA    1,FILELEN(,1)
         LA    3,FILEPERM-FILE(2,1)
         MVI   0(3),0
         BCT   4,CMDDELU0
         MVC   USRISGST,UGUEST-USR(8)
         XC    0(USRLEN,8),0(8)
         BAL   10,USRKEEP
         BAL   11,WRITLIST
         L     9,ATERMTAB          If they are here now, they are out:
         LA    4,MAXTERM             IDLE will greet that terminal as
CMDDELU1 CLC   TUSER(8),NAMEWORK     if it were new
         BE    CMDDELU4
         CLI   USRISGST,1          Without the guest, the logon screens
         BNE   CMDDELU2              change
         CLI   TON,0
         BNE   CMDDELU2
         CLI   TCONN,1
         BNE   CMDDELU2
CMDDELU4 MVI   TREADY,1
CMDDELU2 LA    9,TERMLEN(,9)
         BCT   4,CMDDELU1
         LA    2,USRMDEL
         LA    3,L'USRMDEL
         B     USRSAYN
CMDDELU3 LA    2,USRMNOT
         LA    3,L'USRMNOT
         B     USRSAYN
*
CMDUSERS L     7,AUSERADM
         MVC   NAMEWORK(8),BLANKS
         BAL   10,USRFIND2
         CLC   USRENT,ZERO
         BE    USRNOBOD
         L     8,AFILEBUF
         LA    4,MAXUSR
         SR    5,5                 R5 = how many
CMDUSRS1 CLI   UNAME,0
         BE    CMDUSRS6
         LA    5,1(,5)
         MVC   USRLINEN,UNAME
         MVC   USRLINEP,USRHASNT
         CLI   UHAS,1
         BNE   CMDUSRS2
         MVC   USRLINEP,USRHAS
CMDUSRS2 MVC   USRLINET,BLANKS80
         L     9,ATERMTAB
         LA    6,MAXTERM
CMDUSRS3 CLI   TON,1
         BNE   CMDUSRS4
         CLC   TUSER(8),UNAME
         BNE   CMDUSRS4
         MVC   USRLINET(3),USRON
         MVC   USRLINET+3(4),TNUMBER
CMDUSRS4 LA    9,TERMLEN(,9)
         BCT   6,CMDUSRS3
         LA    2,USRLINEN
         LA    3,USRLINEL
         BAL   10,PRINT
CMDUSRS6 LA    8,USRLEN(,8)
         BCT   4,CMDUSRS1
         LTR   5,5
         BZ    USRNOBOD
         B     PROMPT
         DROP  8
*
*  USRGET: get the name from the command line into NAMEWORK
*
USRGET   ST    10,USRRET
         MVC   DEFTYPE,TTEXT
         BAL   11,OPENLIST
         BAL   11,GETNAME
         LTR   8,8
         BNP   USRBADNM
         CLC   PARTS,ONE
         BNE   USRBADNM
         L     10,USRRET
         BR    10
USRBADNM LA    2,USRMNAME
         LA    3,L'USRMNAME
         B     SAYLINE
*
*  USRFIRST: at an IPL, if there is no list of users yet, say what to do
*     Uses: everything but R12, R13 and R15
*
USRFIRST ST    14,USRRET
         L     1,AIPLTIME          For SYSSTAT
         STCK  0(1)
         CLC   DSKSID,ZERO
         BE    USRFIRS2
         L     9,ALIST
         CLC   0(8,9),LISTMARK
         BNE   USRFIRS2
         MVC   NAMEWORK(8),BLANKS
         BAL   10,USRFIND2
         CLC   USRENT,ZERO
         BNE   USRFIRS2
         LA    2,USRMFRST
         LA    3,L'USRMFRST
         BAL   10,TELLABS
USRFIRS2 L     14,USRRET
         BR    14
*
*  USRFIND: read the users, and look for the one of terminal R9
*  USRFIND2: the same for NAMEWORK
*     Out:  USRENT = the entry of the file, zero if there is no file
*           R8 = the user, or zero
*     Uses: R1, R2, R4, R11, R14. Returns through R10.
*
USRFIND  MVC   NAMEWORK(8),TUSER
USRFIND2 ST    10,USRRET2
         ST    9,USRTERM
         MVI   GUESTON,0
         BAL   11,OPENLIST
         MVC   FNAME,USRFILE
         BAL   11,FINDFIL0
         SR    8,8
         ST    9,USRENT
         LTR   9,9
         BZ    USRFIND5
         MVI   LOCFILE,X'06'
         MVI   FMOVE,X'42'
         BAL   11,FILEIO
         BAL   14,USRGST
         L     8,AFILEBUF
         LA    4,MAXUSR
         USING USR,8
USRFIND3 CLC   UNAME,NAMEWORK
         BE    USRFIND5
         LA    8,USRLEN(,8)
         BCT   4,USRFIND3
         SR    8,8
USRFIND5 L     9,USRTERM
         L     10,USRRET2
         BR    10
*
*  USRKEEP: write the users back to the disk, after USRFIND. Uses R1,
*  R2, R11, R14. Returns through R10.
*
USRKEEP  ST    10,USRRET2
         ST    9,USRTERM
         BAL   14,USRGST
         L     9,USRENT
         MVI   LOCFILE,X'01'
         MVI   FMOVE,X'41'
         BAL   11,FILEIO
         L     9,USRTERM
         L     10,USRRET2
         BR    10
         DROP  8,9
*
*  USRGST: is one of the users in FILEBUF the guest that came with the
*  disk, with a password that everybody knows? Then the logon screen
*  says so. Uses R1, R2. Returns through R14.
*
USRGST   MVI   GUESTON,0
         L     1,AFILEBUF
         LA    2,MAXUSR
USRGST1  OC    GUESTON,UGUEST-USR(1)
         LA    1,USRLEN(,1)
         BCT   2,USRGST1
         BR    14
*
*  USRHASH: work out the number for the password in INBUF
*     In:   R1 = the salt, R3 = the length of the password
*     Out:  SHAH = the number, 32 bytes. The password itself is wiped.
*     No register changes. Returns through R10.
*
USRHASH  STM   0,15,SHAREGS
         MVC   SHASALT,0(1)
         XC    SHAM,SHAM           First round: salt and password,
         MVC   SHAM(8),SHASALT
         C     3,USRMOST
         BNH   *+8
         L     3,USRMOST
         LTR   1,3
         BZ    USRHASH1
         BCTR  1,0
         EX    1,USRHASHM
USRHASH1 LA    1,SHAM+8(3)
         MVI   0(1),X'80'            then a mark,
         LA    1,8(,3)
         SLL   1,3
         ST    1,SHAM+60             and how many bits there were
         MVC   INBUF(80),BLANKS80
         BAL   10,SHABLOCK
         LA    5,999
USRHASH2 MVC   SHAM(32),SHAH       Then the result and the salt, over
         MVC   SHAM+32(8),SHASALT    and over
         XC    SHAM+40(24),SHAM+40
         MVI   SHAM+40,X'80'
         MVC   SHAM+62(2),SHA320
         BAL   10,SHABLOCK
         BCT   5,USRHASH2
         LM    0,15,SHAREGS
         BR    10
USRHASHM MVC   SHAM+8(0),INBUF
*
*  SHABLOCK: turn the 64 bytes at SHAM into the 32 at SHAH. This is one
*  block of SHA-256, just as it is published (FIPS 180-4). SRDL with
*  the same word in R0 and R1 turns that word around.
*     Uses: R0 to R4, R6, R8, R9. Returns through R10.
*
SHABLOCK LA    6,SHAM              Make 64 words out of 16
         LA    9,48
SHAWORD  L     0,4(,6)
         LR    1,0
         SRDL  0,7
         LR    2,1
         L     0,4(,6)
         LR    1,0
         SRDL  0,18
         XR    2,1
         L     0,4(,6)
         SRL   0,3
         XR    2,0
         L     0,56(,6)
         LR    1,0
         SRDL  0,17
         LR    3,1
         L     0,56(,6)
         LR    1,0
         SRDL  0,19
         XR    3,1
         L     0,56(,6)
         SRL   0,10
         XR    3,0
         ALR   2,3
         AL    2,0(,6)
         AL    2,36(,6)
         ST    2,64(,6)
         LA    6,4(,6)
         BCT   9,SHAWORD
         MVC   SHAV,SHAFIRST       Then stir them in, one at a time
         LA    6,SHAM
         LA    8,SHAK
         LA    9,64
SHAROUND L     4,SHAV+16
         LR    0,4
         LR    1,4
         SRDL  0,6
         LR    2,1
         LR    0,4
         LR    1,4
         SRDL  0,11
         XR    2,1
         LR    0,4
         LR    1,4
         SRDL  0,25
         XR    2,1
         L     3,SHAV+20
         X     3,SHAV+24
         NR    3,4
         X     3,SHAV+24
         ALR   2,3
         AL    2,SHAV+28
         AL    2,0(,8)
         AL    2,0(,6)             R2 = the first sum
         L     4,SHAV
         LR    0,4
         LR    1,4
         SRDL  0,2
         LR    3,1
         LR    0,4
         LR    1,4
         SRDL  0,13
         XR    3,1
         LR    0,4
         LR    1,4
         SRDL  0,22
         XR    3,1
         L     1,SHAV+4
         LR    0,1
         NR    1,4
         OR    0,4
         N     0,SHAV+8
         OR    1,0
         ALR   3,1                 R3 = the second one
         MVC   SHAT(28),SHAV
         MVC   SHAV+4(28),SHAT
         L     1,SHAV+16
         ALR   1,2
         ST    1,SHAV+16
         ALR   2,3
         ST    2,SHAV
         LA    6,4(,6)
         LA    8,4(,8)
         BCT   9,SHAROUND
         LA    6,SHAV              Add what we started with
         LA    9,8
SHAADD   L     1,0(,6)
         AL    1,SHAFIRST-SHAV(,6)
         ST    1,SHAH-SHAV(,6)
         LA    6,4(,6)
         BCT   9,SHAADD
         BR    10
*
         DS    0F
SHAREGS  DC    16F'0'
SHAM     DS    XL64
         DS    48F
SHAT     DS    7F
SHAV     DS    XL32
SHAH     DS    XL32
SHAFIRST DC    X'6A09E667BB67AE853C6EF372A54FF53A'
         DC    X'510E527F9B05688C1F83D9AB5BE0CD19'
SHAK     DC    X'428A2F9871374491B5C0FBCFE9B5DBA5'
         DC    X'3956C25B59F111F1923F82A4AB1C5ED5'
         DC    X'D807AA9812835B01243185BE550C7DC3'
         DC    X'72BE5D7480DEB1FE9BDC06A7C19BF174'
         DC    X'E49B69C1EFBE47860FC19DC6240CA1CC'
         DC    X'2DE92C6F4A7484AA5CB0A9DC76F988DA'
         DC    X'983E5152A831C66DB00327C8BF597FC7'
         DC    X'C6E00BF3D5A7914706CA635114292967'
         DC    X'27B70A852E1B21384D2C6DFC53380D13'
         DC    X'650A7354766A0ABB81C2C92E92722C85'
         DC    X'A2BFE8A1A81A664BC24B8B70C76C51A3'
         DC    X'D192E819D6990624F40E3585106AA070'
         DC    X'19A4C1161E376C082748774C34B0BCB5'
         DC    X'391C0CB34ED8AA4A5B9CCA4F682E6FF3'
         DC    X'748F82EE78A5636F84C878148CC70208'
         DC    X'90BEFFFAA4506CEBBEF9A3F7C67178F2'
SHASALT  DC    XL8'00'
SHA320   DC    AL2(320)
         DS    0F
USRREGS  DC    16F'0'
USRRET   DC    F'0'
USRRET2  DC    F'0'
USRENT   DC    F'0'
USRTERM  DC    F'0'
USRMOST  DC    F'40'               The longest password
USRBYTES DC    F'4096'             The size of PICO1.USERS
USRNOONE DC    XL64'00'
USRLOGON DC    C'LOGON '
USRFILE  DC    CL44'PICO1.USERS'
         DS    0F
AIPLTIME DC    A(IPLTIME)
USRMHI   DC    C'PUS001I YOU ARE LOGGED ON,'
USRMBAD  DC    C'PUS002E WRONG NAME OR PASSWORD FOR'
USRMNONE DC    C'PUS003E NO USERS YET. ON THE CONSOLE: /ADDUSER NAME'
USRMNEW  DC    C'PUS004I CHOOSE A PASSWORD OF 4 TO 40 CHARACTERS'
USRMSHOR DC    C'PUS005E A PASSWORD HAS 4 TO 40 CHARACTERS'
USRMDIFF DC    C'PUS006E THOSE TWO ARE NOT THE SAME. CHOOSE AGAIN'
USRMSET  DC    C'PUS007I YOUR NEW PASSWORD IS SET'
USRMCON  DC    C'PUS008E THE CONSOLE NEEDS NO PASSWORD'
USRMHAVE DC    C'PUS009E THERE ALREADY IS A USER'
USRMADD  DC    C'PUS010I ADDED. NEXT, LOG ON AT A 3270 AS'
USRISGST DC    X'00'               1 if this is the guest
USRMGST  DC    C'PUS025I TO GET YOUR OWN USER, TYPE  /adduser myname  IN THE HERCULES WINDOW'
USRMFRST DC    C'PUS019I NO USERS YET. ADD YOURSELF, LIKE:  /ADDUSER ANNA'
USRMDEL  DC    C'PUS011I REMOVED USER'
USRALL   DC    CL8'ALL'
USROPER  DC    CL8'OPERATOR'
USRMNOT  DC    C'PUS012E THERE IS NO USER'
USRMNAME DC    C'PUS013E GIVE A NAME OF 1 TO 8 LETTERS OR DIGITS'
USRMFULL DC    C'PUS014E THERE ARE 4 USERS ALREADY'
USRMEDIT DC    C'PED005W EDITING WAS INTERRUPTED. TYPE EDIT TO GO ON'
USRHAS   DC    CL17'has a password'
USRHASNT DC    CL17'no password yet'
USRON    DC    C'on '
USRLINEN DC    CL8' '
         DC    C'  '
USRLINEP DC    CL17' '
USRLINET DC    CL7' '
USRLINEL EQU   *-USRLINEN
         DROP  7
*
* ---------------------------------------------------------------------
*  USERADM: who may do what. These are small, and find their own way.
* ---------------------------------------------------------------------
*  USRCMD: run the command whose table entry is at R6. Its address has
*  a mark if it is for the console only.
*
         USING USRCMD,1
USRCMD   TM    8(6),X'80'
         BZ    USRCMD2
         CLC   CURTERM,ZERO
         BE    USRCMD2
         LA    2,USRMONLY
         LA    3,L'USRMONLY
         B     SAYLINE
USRCMD2  L     6,8(,6)
         LA    6,0(,6)             Without the mark
         BR    6
         DROP  1
*
*  USROWN: set OWNER. At a 3270 it is whoever has logged on; at the
*  console, what USER said last. That is in the file list, at R9.
*     Uses: R1, R2. Returns through R14.
*
         USING USROWN,1
USROWN   L     2,CURTERM
         LTR   2,2
         BZ    USROWN2
         MVC   OWNER,TUSER-TERM(2)
         BR    14
USROWN2  MVC   OWNER,8(9)
         MVC   COWNER,8(9)
         BR    14
         DROP  1
*
*  USRREAD: may they read the file FNAME? Come back only if so.
*  USRWRITE: may they change it?
*     Changes no registers. Called with BALR 9,9.
*
USRREAD  STM   0,15,CONVREGS
         BALR  5,0
         USING *,5
         BAL   10,USRMAY
         LTR   1,1
         BNZ   USROKAY
         LA    2,USRMPRIV
         LA    3,L'USRMPRIV
         B     SAYLINE
         DROP  5
USRWRITE STM   0,15,CONVREGS
         BALR  5,0
         USING *,5
         BAL   10,USRMAY
         C     1,TWO
         BE    USROKAY
         LA    2,USRMPRIV
         LA    3,L'USRMPRIV
         LTR   1,1
         BZ    SAYLINE
         LA    2,USRMSYS
         LA    3,L'USRMSYS
         CLC   FNAME(6),PICO1DOT
         BE    SAYLINE
         LA    2,USRMREAD
         LA    3,L'USRMREAD
         B     SAYLINE
         DROP  5
USROKAY  LM    0,15,CONVREGS
         BR    9
*
*  USRDD: the same question for a DD statement
*     Out:  R3 = zero if the answer is no. Returns through R14.
*
USRDD    STM   0,15,CONVREGS
         BALR  5,0
         USING *,5
         BAL   10,USRMAY
         ST    1,CONVREGS+12
         LM    0,15,CONVREGS
         BR    14
         DROP  5
*
*  USRMAY: what may they do with the file FNAME?
*     Out:  R1 = 0 nothing, 1 read it, 2 anything
*     Uses: R2, R3, R6, R8. Returns through R10.
*
USRMAY   BALR  1,0
         USING *,1
         L     2,CURTERM           The console may do anything
         LTR   2,2
         BZ    USRMAY5
         CLI   LOGON,2             So may the log itself
         BE    USRMAY5
         LA    2,TUSER-TERM(,2)    Does it begin with their name and a
         LA    3,FNAME               period?
USRMAY1  CLI   0(2),C' '
         BE    USRMAY2
         CLC   0(1,2),0(3)
         BNE   USRMAY3
         LA    2,1(,2)
         LA    3,1(,3)
         B     USRMAY1
USRMAY2  CLI   0(3),C'.'
         BE    USRMAY5
USRMAY3  CLC   FNAME(6),PICO1DOT
         BNE   USRMAY4
         CLC   FNAME,LOGFILE       The log tells what everybody did
         BE    USRMAY4
         CLC   FNAME(12),USRNFILE
         BE    USRMAY4
         LA    1,1
         BR    10
USRMAY4  L     6,ALIST             Someone else's. Is there a permit?
         LA    8,NFILES
USRMAY6  LA    6,FILELEN(,6)
         CLC   FILENAME-FILE(44,6),FNAME
         BE    USRMAY7
         BCT   8,USRMAY6
USRMAY8  SR    1,1
         BR    10
USRMAY7  L     2,CURTERM
         SR    3,3
         IC    3,TSLOT-TERM(,2)
         AR    3,6
         CLI   FILEPERM-FILE(3),1
         BNE   USRMAY8
         LA    1,1
         BR    10
USRMAY5  LA    1,2
         BR    10
USRNFILE DC    CL12'PICO1.USERS'
         DROP  1
USRMPRIV DC    C'PUS015E NO SUCH FILE, OR IT IS NOT YOURS'
USRMSYS  DC    C'PUS016E ONLY THE CONSOLE CAN CHANGE PICO1 FILES'
USRMREAD DC    C'PUS020E YOU MAY READ THAT FILE, BUT NOT CHANGE IT'
USRMONLY DC    C'PUS018E THAT COMMAND WORKS ONLY ON THE CONSOLE'
*
* ---------------------------------------------------------------------
*  DSETADM: two commands that have moved out of the first 12 KB
* ---------------------------------------------------------------------
*  USER name: whose files the console uses when a name does not say. At
*  a 3270, it only tells who is logged on.
*
CMDUSER  LR    7,6
         USING CMDUSER,7
         BAL   11,OPENLIST
         CLC   CURTERM,ZERO
         BNE   USERSHOW
         BAL   11,GETNAME
         LTR   8,8
         BZ    USERSHOW
         BM    USERBAD
         CLC   PARTS,ONE           A single part, please
         BNE   USERBAD
         MVC   8(8,9),NAMEWORK     Keep it on the disk
         BAL   11,WRITLIST
         MVC   OWNER,NAMEWORK
         MVC   COWNER,NAMEWORK
USERSHOW MVC   FNAME,BLANKS80
         MVC   FNAME(8),OWNER
         LA    2,USERMSG-MSGS
         LA    3,L'USERMSG
         B     SAYNAME
USERBAD  LA    2,USERUSE-MSGS
         LA    3,L'USERUSE
         B     SAYDONE
         DROP  7
*
*  LIST pattern: show the files, then the totals. At a 3270 one sees
*  only one's own files and those of the system. In the pattern, an
*  asterisk stands for any characters, or none. Without an asterisk, it
*  can be anywhere in the name.
*
CMDLIST  LR    7,5                 R7 = how much was typed
         LR    5,6
         USING CMDLIST,5
         MVC   LISTPAT,BLANKS80
         MVI   LISTPAT,C'*'
         LA    2,LISTPAT+1         R2 = where the next letter goes
         SR    3,3                 R3 = 1 once there was an asterisk
LISTPAT1 LTR   7,7
         BNP   LISTPAT4
         CLI   0(4),C' '
         BNE   LISTPAT2
         C     2,LISTPATA          Blanks in front do not count, and a
         BNE   LISTPAT4              blank after it is the end
         B     LISTPAT3
LISTPAT2 C     2,LISTPATZ          Longer than any name?
         BNL   LISTPAT3
         MVC   0(1,2),0(4)
         OI    0(2),X'40'          Capitals
         CLI   0(2),C'*'
         BNE   *+8
         LA    3,1
         LA    2,1(,2)
LISTPAT3 LA    4,1(,4)
         BCT   7,LISTPAT1
LISTPAT4 C     2,LISTPATA          Nothing: all files, so just the *
         BE    LISTPAT5
         MVI   0(2),C'*'
         LTR   3,3
         BZ    LISTPAT5
         MVI   0(2),C' '           It has its own, so take ours away
         MVC   LISTPAT(LISTPATL-1),LISTPAT+1
LISTPAT5 BAL   11,OPENLIST
         MVC   VOLNAME,VOLUME
         LA    2,VOLMSG
         LA    3,VOLMSGL
         BAL   10,PRINT
         USING FILE,9
         LA    4,NFILES            R4 = entries left to look at
         XC    LISTREGS,LISTREGS   Files found, and
         L     7,DSKSIZE
         S     7,FIRSTBLK
         ST    7,LISTREGS+4          blocks free
LISTNEXT LA    9,FILELEN(,9)
         CLI   FILENAME,0          Is this entry in use?
         BE    LISTSKIP
         CLC   FILESTRT,FIRSTBLK   The core is in the system blocks,
         BL    LISTCORE              which are not counted as free
         L     7,LISTREGS+4
         SH    7,FILEBLKS
         ST    7,LISTREGS+4
LISTCORE MVC   FNAME,FILENAME
         L     10,LISTMAY
         BALR  10,10
         LTR   1,1
         BZ    LISTSKIP
*
*  Does it match? R2 moves along the pattern, and R3 along the name. At
*  an asterisk, first let it stand for nothing. If that does not work
*  out, come back, and let it stand for one character more.
*
         LA    2,LISTPAT
         LA    3,FNAME
         SR    6,6                 R6 = the last asterisk, R7 = how far
LISTMAT1 CLI   0(3),C' '             in the name it reaches
         BE    LISTMAT4
         CLI   0(2),C'*'
         BE    LISTMAT3
         CLC   0(1,2),0(3)
         BNE   LISTMAT2
         LA    2,1(,2)
         LA    3,1(,3)
         B     LISTMAT1
LISTMAT2 LTR   6,6                 Is there an asterisk to go back to?
         BZ    LISTSKIP
         LA    7,1(,7)
         LR    3,7
         LA    2,1(,6)
         B     LISTMAT1
LISTMAT3 LR    6,2
         LR    7,3
         LA    2,1(,2)
         B     LISTMAT1
LISTMAT4 CLI   0(2),C'*'           The name is at its end. Is the
         BNE   LISTMAT5              pattern?
         LA    2,1(,2)
         B     LISTMAT4
LISTMAT5 CLI   0(2),C' '
         BNE   LISTSKIP
         L     7,LISTREGS
         LA    7,1(,7)
         ST    7,LISTREGS
         MVC   LNAME,FILENAME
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
LISTSKIP BCT   4,LISTNEXT
         DROP  9
         L     7,LISTREGS
         CVD   7,WORK
         MVC   LCOUNT,DIGITS
         ED    LCOUNT,WORK+4
         L     7,LISTREGS+4
         CVD   7,WORK
         MVC   LFREE,DIGITS
         ED    LFREE,WORK+4
         LA    2,TOTALS
         LA    3,TOTALSL
         BAL   10,PRINT
         B     PROMPT
LISTMAY  DC    A(USRMAY)
LISTPATA DC    A(LISTPAT+1)
LISTPATZ DC    A(LISTPAT+45)
LISTPAT  DC    CL48' '
LISTPATL EQU   L'LISTPAT
         DS    0F
         DROP  5
*
*  DISK: describe the disk
*
CMDDISK  LR    7,6
         USING CMDDISK,7
         BAL   11,NEEDDISK
         L     3,DSKSIZE
         CVD   3,WORK
         MVC   DISKNUM,DIGITS
         ED    DISKNUM,WORK+4
         LA    2,DISKMSG
         LA    3,DISKMSGL
         BAL   10,TELLABS
         LA    2,DISKMSG2-MSGS
         LA    3,L'DISKMSG2
         BAL   10,TELL
         L     5,AINFOADM
         USING INFOADM,5           It can count the free blocks
         DROP  7
         BAL   11,OPENVOL          This changes R7
         BALR  7,0
         USING *,7
         MVC   ILINE,BLANKS80      3746 BLOCKS ARE FREE, ABOUT 1873 KB
         MVC   ILINE(8),DFREEID
         LA    1,ILINE+8
         L     3,IFREE
         BAL   10,INFONUM
         MVC   0(L'DFREEBLK,1),DFREEBLK
         LA    1,L'DFREEBLK(,1)
         L     3,IFREE
         SRL   3,1                 Two blocks are 1 KB
         BAL   10,INFONUM
         MVC   0(L'DFREEKB,1),DFREEKB
         LA    3,L'DFREEKB(,1)
         LA    2,ILINE
         SR    3,2
         BAL   10,TELLABS
         MVC   VOLNAME,VOLUME
         LA    2,VOLMSG
         LA    3,VOLMSGL
         BAL   10,PRINT
         B     PROMPT
DFREEID  DC    C'PDS049I '
DFREEBLK DC    C' BLOCKS ARE FREE, ABOUT '
DFREEKB  DC    C' KB'
         DROP  5,7
         DS    0H
* ---------------------------------------------------------------------
*  PJL: the parts that are outside the first 12 KB. The rest of PJL
*  comes here with BALR 14,1 (or BR), and the base is R5, which comes
*  from AJOBADM. All registers are kept, unless it says otherwise.
* ---------------------------------------------------------------------
         DS    0D
JOBADM   DS    0H
         USING JOBADM,5
*
*  JOBFILE: find the file of a job. If the owner was left out, and they
*  have none, take the one of PICO1.
*     Out:  R9 = its entry in the file list. Returns through R14, or
*           ends the command if there is none.
*
         USING JOBFILE,1
JOBFILE  LR    8,1
         DROP  1
         USING JOBFILE,8
         ST    14,JOBFRET
         BAL   11,FINDFILE
         LTR   9,9
         BNZ   JOBFILE2
         CLC   PARTS,ONE
         BNE   NOFILE
         MVC   HOLDOWN,OWNER
         MVC   OWNER,SYSOWNER
         BAL   11,FULLNAME
         MVC   OWNER,HOLDOWN
         BAL   11,FINDFILE
         LTR   9,9
         BNZ   JOBFILE2
         BAL   11,FULLNAME         No: complain about the first name
         B     NOFILE
JOBFILE2 L     14,JOBFRET
         BR    14
JOBFRET  DC    F'0'
         DROP  8
*
*  JOBOPT: SUBMIT name CHECK, or SUBMIT name EXPLAIN
*     In:   R4 and R5 = the rest of the line, R8 = 0 without a name
*     Out:  JOBMODE
*
JOBOPT   STM   0,15,JOBREGS-JOBOPT(1)
         LR    7,5
         L     5,AJOBADM
         MVI   JOBMODE,0
         LTR   8,8
         BNP   JOBBACK
         MVC   JWORD,BLANKS
         LA    6,JWORD
         LA    8,8
JOBOPT1  LTR   7,7                 Step over the blanks
         BNP   JOBBACK
         CLI   0(4),C' '
         BNE   JOBOPT2
         LA    4,1(,4)
         BCTR  7,0
         B     JOBOPT1
JOBOPT2  LTR   8,8                 Copy the word
         BZ    JOBOPTNO
         MVC   0(1,6),0(4)
         OI    0(6),X'40'
         LA    4,1(,4)
         LA    6,1(,6)
         BCTR  8,0
         BCTR  7,0
         LTR   7,7
         BNP   JOBOPT3
         CLI   0(4),C' '
         BNE   JOBOPT2
JOBOPT3  MVI   JOBMODE,1
         CLC   JWORD,XCHECK
         BE    JOBBACK
         MVI   JOBMODE,2
         CLC   JWORD,XEXPLAIN
         BE    JOBBACK
JOBOPTNO MVI   JOBMODE,0
         LA    2,XMOPT
         LA    3,L'XMOPT
         B     SAYLINE
JOBBACK  LM    0,15,JOBREGS
         BR    14
*
*  JOBEXTRA: the operands WHEN= and CMD= of EXEC
*     In:   R4 = where we are, R2 = the end of the statement
*
JOBEXTRA L     5,AJOBADM
         CLC   0(5,4),XWHEN
         BNE   JOBCMD
         LA    4,5(,4)
         LA    1,XWHENS
         LA    3,3
JOBWHEN1 IC    8,8(,1)             The length of the word, less one
         EX    8,JOBWHENC
         BNE   JOBWHEN2
         LA    8,1(8,4)            A comma or a blank must follow
         CLI   0(8),C' '
         BE    JOBWHEN3
         CLI   0(8),C','
         BE    JOBWHEN3
JOBWHEN2 LA    1,10(,1)
         SR    8,8
         BCT   3,JOBWHEN1
         B     JBADOPER
JOBWHENC CLC   0(0,4),0(1)
JOBWHEN3 MVC   STEPWHEN,9(1)
         LR    4,8
         B     EXECNEXT
*
*  CMD='a command'. Its first word stands in for the program name.
*
JOBCMD   CLC   0(4,4),XCMD
         BNE   JBADOPER
         CLI   STEPPGM,C' '        Not together with PGM or PARM
         BNE   JBADOPER
         CLC   PARMLEN,ZERO
         BNE   JBADOPER
         LA    4,4(,4)
         MVI   STEPCMD,1
         LR    1,4
         CLI   0(1),C''''
         BNE   JOBCMD1
         LA    1,1(,1)
JOBCMD1  CLI   0(1),C'/'           The console's slash does no harm
         BNE   JOBCMD2
         LA    1,1(,1)
JOBCMD2  LA    3,STEPPGM
         LA    8,8
JOBCMD3  CLI   0(1),C' '
         BE    JOBCMD4
         CLI   0(1),C''''
         BE    JOBCMD4
         CLI   0(1),C','
         BE    JOBCMD4
         MVC   0(1,3),0(1)
         LA    1,1(,1)
         LA    3,1(,3)
         BCT   8,JOBCMD3
JOBCMD4  LA    1,XNOTJOB           Some make no sense in a job
         LA    8,NNOTJOB
JOBCMD5  CLC   STEPPGM,0(1)
         BE    JOBCMDNO
         LA    1,8(,1)
         BCT   8,JOBCMD5
         B     PARMGET
JOBCMDNO LA    2,MNOTJOB-JERRS
         B     JOBWRONG
*
*  JOBDSN: DSN=name,APPEND
*     In:   R4 = the name, R9 = the DD entry
*     Out:  R5 = the length of the name, and DDAPP
*
         USING DD,9
JOBDSN   STM   0,15,JOBREGS-JOBDSN(1)
         L     5,AJOBADM
         LR    1,4
JOBDSN1  CLI   0(1),C' '
         BE    JOBDSN3
         CLI   0(1),C','
         BE    JOBDSN2
         LA    1,1(,1)
         B     JOBDSN1
JOBDSN2  CLC   1(7,1),XAPPEND
         BNE   JBADOPER
         MVI   DDAPP,1
JOBDSN3  SR    1,4
         ST    1,JOBREGS+20
         B     JOBBACK
*
*  JOBOPEN: a program is about to write its first line to a DD. With
*  APPEND, first bring in what the file has already.
*     In:   R9 = the DD entry
*
JOBOPEN  STM   0,15,JOBREGS-JOBOPEN(1)
         L     5,AJOBADM
         MVC   DDCUR,DDBUF
         CLI   DDAPP,1
         BNE   JOBBACK
         MVC   FNAME,DDDSN
         BAL   11,OPENLIST
         BAL   11,FINDFILE
         LTR   9,9
         BZ    JOBBACK             A new file: nothing to add to
         MVI   LOCFILE,X'06'
         MVI   FMOVE,X'42'
         BAL   11,FILEIO
         L     3,FILEBYTS-FILE(,9)
         L     9,JOBREGS+36
         L     6,AFILEBUF
         LR    7,3
         L     2,DDBUF
         LA    1,0(3,2)
         ST    1,DDCUR
         MVCL  2,6
         B     JOBBACK
         DROP  9
*
*  JOBGO: the job has been checked, and it is correct
*
JOBGO    STM   0,15,JOBREGS-JOBGO(1)
         L     5,AJOBADM
         CLI   JOBMODE,1
         BL    JOBBACK
         BE    JOBCHECK
         LA    2,X1
         LA    3,L'X1
         BAL   11,XSAY
         BAL   11,XBEGIN
         LA    2,X2
         LA    3,L'X2
         BAL   11,XTEXT
         L     1,STEPNUM
         BAL   11,XNUMBER
         LA    2,X2B
         LA    3,L'X2B
         CLC   STEPNUM,ONE
         BNE   JOBGO2
         LA    2,X2A
         LA    3,L'X2A
JOBGO2   BAL   11,XTEXT
         BAL   11,XEND
         B     JOBBACK
*
*  CHECK: do not run it, but see if its programs are there
*
JOBCHECK BAL   11,CLEARDD
         BAL   11,OPENLIST
         MVC   DEFTYPE,TPROG
         L     7,ASTEPTAB
         USING STEP,7
         L     8,STEPNUM
JOBCHK1  CLI   SCMD,0
         BNE   JOBCHK3
         MVC   PARTS,ONE
         MVC   NAMEWORK,BLANKS80
         MVC   NAMEWORK(8),SPGM
         BAL   11,FULLNAME
         BAL   11,FINDFILE
         LTR   9,9
         BNZ   JOBCHK3
         MVC   HOLDOWN,OWNER
         MVC   OWNER,SYSOWNER
         BAL   11,FULLNAME
         MVC   OWNER,HOLDOWN
         BAL   11,FINDFILE
         LTR   9,9
         BNZ   JOBCHK3
         MVC   XNOPGM,SPGM
         LA    2,XMNOPGM
         LA    3,XMNOPGML
         BAL   10,TELLABS
JOBCHK3  LA    7,STEPLEN(,7)
         BCT   8,JOBCHK1
         DROP  7
         LA    2,XMCHECK
         LA    3,L'XMCHECK
         B     SAYLINE
*
*  JOBSTEP: should this step run? If not, go on with the next.
*     In:   R9 = its entry in the log
*
         USING STEP,9
JOBSTEP  STM   0,15,JOBREGS-JOBSTEP(1)
         L     5,AJOBADM
         CLI   STEPWHEN,2          ALWAYS
         BE    JOBBACK
         CLC   STEPWHEN,JOBBAD     0 is OK, 1 is FAILED
         BE    JOBBACK
         CLI   JOBMODE,2
         BNE   JOBLOOP
         BAL   11,XBEGIN
         LA    2,X3
         LA    3,L'X3
         BAL   11,XTEXT
         LA    2,SNAME
         BAL   11,XNAME
         LA    2,X3A
         LA    3,L'X3A
         CLI   JOBBAD,0
         BNE   JOBSTEP2
         LA    2,X3B
         LA    3,L'X3B
JOBSTEP2 BAL   11,XTEXT
         BAL   11,XEND
         B     JOBLOOP
         DROP  9
*
*  JOBRUN: the step is about to begin. Explain it. If it is a command,
*  run that here, just as if someone had typed it.
*
JOBRUN   STM   0,15,JOBREGS-JOBRUN(1)
         L     5,AJOBADM
         CLI   JOBMODE,2
         BNE   JOBRUN9
         CLI   STEPCMD,0
         BNE   JOBRUN8
         L     9,ADDTAB
         USING DD,9
         LA    8,MAXDD
JOBRUN1  CLI   DDKIND,0
         BE    JOBRUN7
         BAL   11,XBEGIN
         LA    2,DDNAME
         BAL   11,XNAME
         LA    2,X4SCREEN
         LA    3,L'X4SCREEN
         CLI   DDKIND,1
         BE    JOBRUN6
         LA    2,X4LINES
         LA    3,L'X4LINES
         CLI   DDKIND,3
         BE    JOBRUN6
         LA    2,X4PAPER
         LA    3,L'X4PAPER
         CLI   DDKIND,4
         BE    JOBRUN6
         LA    2,X4FILE
         LA    3,L'X4FILE
         CLI   DDAPP,0
         BE    JOBRUN5
         LA    2,X4ADD
         LA    3,L'X4ADD
JOBRUN5  BAL   11,XTEXT
         LA    2,DDDSN
         BAL   11,XNAME
         LA    2,XPERIOD
         LA    3,1
JOBRUN6  BAL   11,XTEXT
         BAL   11,XEND
JOBRUN7  LA    9,DDLEN(,9)
         BCT   8,JOBRUN1
         B     JOBBACK
         DROP  9
JOBRUN8  LA    2,X5
         LA    3,L'X5
         BAL   11,XSAY
JOBRUN9  CLI   STEPCMD,0
         BE    JOBBACK
         MVI   STEPRES,1           It ends by itself, unless we hear
         MVC   LASTID,BLANKS         otherwise
         MVC   INBUF(80),PARMTEXT
         CLI   INBUF,C'/'
         BNE   JOBRUNC
         MVI   INBUF,C' '
JOBRUNC  L     3,PARMLEN
         B     GOTTEXT
*
*  JOBFOUND: RUN has found the program. R9 = its file.
*
         USING FILE,9
JOBFOUND STM   0,15,JOBREGS-JOBFOUND(1)
         L     5,AJOBADM
         CLI   JOBON,1
         BNE   JOBBACK
         CLI   JOBMODE,2
         BNE   JOBBACK
         BAL   11,XBEGIN
         LA    2,FILENAME
         BAL   11,XNAME
         LA    2,X6A
         LA    3,L'X6A
         BAL   11,XTEXT
         L     1,FILEBYTS
         BAL   11,XNUMBER
         LA    2,X6B
         LA    3,L'X6B
         BAL   11,XTEXT
         BAL   11,XEND
         LA    2,X7
         LA    3,L'X7
         BAL   11,XSAY
         B     JOBBACK
         DROP  9
*
*  JOBDONE: a step has ended. If it was a command, its last message
*  gives the return code.
*
JOBDONE  STM   0,15,JOBREGS-JOBDONE(1)
         L     5,AJOBADM
         CLI   STEPCMD,0
         BE    JOBBACK
         CLI   STEPRES,1
         BNE   JOBBACK
         LA    1,4
         CLI   LASTID+6,C'W'
         BE    JOBDONE2
         LA    1,8
         CLI   LASTID+6,C'E'
         BE    JOBDONE2
         LA    1,12
         CLI   LASTID+6,C'S'
         BNE   JOBBACK
JOBDONE2 C     1,STEPCODE
         BNH   JOBBACK
         ST    1,STEPCODE
         B     JOBBACK
*
*  JOBRES: explain how the step ended
*
JOBRES   STM   0,15,JOBREGS-JOBRES(1)
         L     5,AJOBADM
         CLI   JOBMODE,2
         BNE   JOBBACK
         LA    2,X9
         LA    3,L'X9
         CLI   STEPRES,1
         BE    JOBRES1
         CLI   STEPRES,3           The operator needs no explanation
         BE    JOBBACK
         BAL   11,XSAY
         B     JOBRES4
JOBRES1  BAL   11,XBEGIN
         LA    2,STEPPGM
         BAL   11,XNAME
         LA    2,X8
         LA    3,L'X8
         BAL   11,XTEXT
         L     1,STEPCODE
         BAL   11,XNUMBER
         LA    2,X8GOOD
         LA    3,L'X8GOOD
         CLC   STEPCODE,FOUR
         BL    JOBRES3
         LA    2,X8WARN
         LA    3,L'X8WARN
         CLC   STEPCODE,EIGHT
         BL    JOBRES3
         LA    2,X8BAD
         LA    3,L'X8BAD
JOBRES3  BAL   11,XTEXT
         BAL   11,XEND
         CLC   STEPCODE,EIGHT
         BL    JOBBACK
JOBRES4  CLI   JOBBAD,0            Say this only the first time
         BNE   JOBBACK
         LA    2,X10
         LA    3,L'X10
         BAL   11,XSAY
         B     JOBBACK
*
*  JOBLAST: explain the list at the end
*
JOBLAST  STM   0,15,JOBREGS-JOBLAST(1)
         L     5,AJOBADM
         CLI   JOBMODE,2
         BNE   JOBBACK
         LA    2,X11
         LA    3,L'X11
         BAL   11,XSAY
         B     JOBBACK
*
*  Put a sentence together in XLINE. R7 = where the next part goes.
*  All of these return through R11.
*     XBEGIN   start a new one
*     XTEXT    add the text at R2. R3 = its length.
*     XNAME    add the name at R2, up to the first blank
*     XNUMBER  add the number in R1
*     XEND     print it
*     XSAY     print just the text at R2
*
XSAY     ST    11,XRET
         BAL   11,XBEGIN
         BAL   11,XTEXT
         BAL   11,XEND
         L     11,XRET
         BR    11
XBEGIN   LA    7,XLINE+3
         BR    11
XTEXT    BCTR  3,0
         EX    3,XMOVE
         LA    7,1(3,7)
         BR    11
XMOVE    MVC   0(0,7),0(2)
XNAME    LA    3,44
XNAME1   CLI   0(2),C' '
         BER   11
         MVC   0(1,7),0(2)
         LA    7,1(,7)
         LA    2,1(,2)
         BCT   3,XNAME1
         BR    11
XNUMBER  CVD   1,WORK
         MVC   XDIGITS,DIGITS
         ED    XDIGITS,WORK+4
         LA    2,XDIGITS
XNUMB1   CLI   0(2),C' '
         BNE   XNAME
         LA    2,1(,2)
         B     XNUMB1
XEND     LA    2,XLINE
         LR    3,7
         SR    3,2
         BAL   10,PRINT
         BR    11
*
JOBREGS  DC    16F'0'
XRET     DC    F'0'
XLINE    DC    CL130'-- '
XDIGITS  DC    CL8' '
         DC    C' '
XPERIOD  DC    C'.'
XCHECK   DC    CL8'CHECK'
XEXPLAIN DC    CL8'EXPLAIN'
XWHEN    DC    C'WHEN='
XWHENS   DC    CL8'OK',AL1(1,0)    The word, its length less one,
         DC    CL8'FAILED',AL1(5,1)  and what goes in STEPWHEN
         DC    CL8'ALWAYS',AL1(5,2)
XCMD     DC    C'CMD='
XAPPEND  DC    C'APPEND '
XNOTJOB  DC    CL8'SUBMIT'
         DC    CL8'EDIT'
         DC    CL8'LOGOFF'
         DC    CL8'PASSWORD'
         DC    CL8'HALT'
NNOTJOB  EQU   (*-XNOTJOB)/8
XMOPT    DC    C'PJL040E AFTER THE NAME, USE ONLY CHECK OR EXPLAIN'
XMCHECK  DC    C'PJL041I THE STATEMENTS ARE CORRECT. NOTHING WAS RUN'
XMNOPGM  DC    C'PJL042W THERE IS NO PROGRAM CALLED '
XNOPGM   DC    CL8' '
XMNOPGML EQU   *-XMNOPGM
X1       DC    C'The whole job has been read. It is correct, so it starts now.'
X2       DC    C'It has '
X2A      DC    C' step.'
X2B      DC    C' steps. They run one after the other.'
X3       DC    C'Step '
X3A      DC    C' is skipped, because something went wrong before it.'
X3B      DC    C' is skipped. It is only for when something has gone wrong.'
X4SCREEN DC    C' stands for your screen.'
X4LINES  DC    C' stands for the lines that follow it in the job.'
X4PAPER  DC    C' stands for the printer.'
X4FILE   DC    C' stands for the file '
X4ADD    DC    C' adds to the end of the file '
X5       DC    C'This step is a command, as you could type it yourself.'
X6A      DC    C' was found on the disk: '
X6B      DC    C' bytes.'
X7       DC    C'It is copied into memory, and runs until it ends.'
X8       DC    C' ended with return code '
X8GOOD   DC    C'. That means all went well.'
X8WARN   DC    C'. That is a warning, but the job can go on.'
X8BAD    DC    C'. 8 or more means that it failed.'
X9       DC    C'This step was cut short, so it counts as failed.'
X10      DC    C'Only steps with WHEN=FAILED or WHEN=ALWAYS run from here on.'
X11      DC    C'That was the job. Here is the result of each step:'
*
*  What the console can print, for MEM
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
         DROP  5
*
* ---------------------------------------------------------------------
*  REXADM: what a REXX program needs from PICO/OS. Any other program
*  may use it too.
*
*  Each service has a base of its own, R5, which SVCINT has loaded.
* ---------------------------------------------------------------------
*  REXX name text: run PICO1.REXX.PROG, and give it all of that
*
CMDREXX  LR    7,6
         USING CMDREXX,7
         BAL   11,OPENLIST
         MVC   ARGTEXT,BLANKS80
         LTR   5,5
         BNP   REXXNONE
         LR    1,5
         BCTR  1,0
         EX    1,REXXMOVE
         B     REXXRUN
REXXNONE SR    5,5
REXXRUN  MVC   FNAME,REXXNAME
         MVC   PARTS,REXXPART
         B     RUNFIND
REXXMOVE MVC   ARGTEXT(0),0(4)
         DROP  7
         DS    0F
REXXNAME DC    CL44'PICO1.REXX.PROG'
REXXPART DC    F'3'
*
*  SVC 6: do a command. R1 = the text, R0 = its length, at most 80. We
*  set R15 to its return code: 4, 8 or 12 if its last message was a
*  warning, an error or a severe error, or the code of its program.
*
*  A command may run another program, in the same place as this one. So
*  we keep all of this one elsewhere, and bring it back in SUBBACK.
*
         DS    0D
SVCCMD   DS    0H
         USING SVCCMD,5
         LR    7,0
         C     7,EIGHTY
         BNH   *+8
         L     7,EIGHTY
         LTR   7,7
         BNP   SUBZERO
         BAL   11,CHKUSER          R6 = the text
         LR    3,0
         C     3,EIGHTY
         BNH   *+8
         L     3,EIGHTY
         MVC   INBUF,BLANKS80
         LR    1,3
         BCTR  1,0
         EX    1,SUBMOVE
         LA    2,SUBDEEP
         LA    3,L'SUBDEEP
         CLI   SUBLEVEL,4
         BNL   SUBSAY
*
*  Some commands make no sense here
*
         LA    6,INBUF
         LA    7,72
SUBSKIP  CLI   0(6),C' '
         BNE   SUBWORD
         LA    6,1(,6)
         BCT   7,SUBSKIP
SUBWORD  MVC   JWORD,0(6)
         OC    JWORD,BLANKS80      Make it capitals
         LA    1,SUBNOT
         LA    7,NSUBNOT
SUBCHECK LR    8,1                 Each has its length in front
         SR    2,2
         IC    2,0(,8)
         EX    2,SUBCLC
         BE    SUBREFU
         LA    1,10(,1)
         BCT   7,SUBCHECK
*
*  Keep the program
*
         BAL   11,SUBPLACE         R9 = its entry, R8 = its memory
         MVC   0(64,9),USERREGS
         MVC   64(8,9),USERPSW
         MVC   72(8,9),LASTID
         L     6,USERLOW
         LA    7,1
         SLL   7,16
         LR    3,7
         LR    2,8
         MVCL  2,6
         SR    1,1
         IC    1,SUBLEVEL
         LA    1,1(,1)
         STC   1,SUBLEVEL
         MVI   ENDHOOK,1
         LCTL  0,0,CR0NONE
         MVC   LASTID,BLANKS80
         XC    STEPCODE,STEPCODE
         MVI   STEPRES,1           It ends well, unless we hear not
         L     3,EIGHTY
         LA    1,INBUF+79          R3 = the length without blanks
SUBTRIM  CLI   0(1),C' '
         BNE   GOTTEXT
         BCTR  1,0
         BCT   3,SUBTRIM
         B     GOTTEXT
SUBZERO  XC    USERREGS+60(4),USERREGS+60
         B     RESUME
SUBREFU  LA    2,SUBNOTM
         LA    3,L'SUBNOTM
SUBSAY   BAL   10,TELLABS
         MVC   USERREGS+60(4),EIGHT
         B     RESUME
SUBMOVE  MVC   INBUF(0),0(6)
SUBCLC   CLC   JWORD(0),1(8)
*
*  SUBPLACE: where do we keep the program of this level?
*
SUBPLACE SR    9,9
         IC    9,SUBLEVEL
         LR    8,9
         SLL   8,16
         A     8,SUBMEM
         MH    9,SUBSIZE
         L     1,ASUBSAVE
         AR    9,1
         BR    11
         DS    0F
SUBMEM   DC    X'00240000'         Four times 64 KB from here
SUBSIZE  DC    H'80'
SUBNOT   DC    AL1(6),CL9'SUBMIT'
         DC    AL1(4),CL9'EDIT'
         DC    AL1(6),CL9'LOGOFF'
         DC    AL1(7),CL9'PASSWORD'
         DC    AL1(4),CL9'HALT'
NSUBNOT  EQU   (*-SUBNOT)/10
SUBDEEP  DC    C'PCR014E TOO MANY PROGRAMS INSIDE EACH OTHER'
SUBNOTM  DC    C'PCR015E THAT COMMAND DOES NOT WORK IN A PROGRAM'
         DROP  5
*
*  PROMPT comes here, with R1 as the base, if ENDHOOK is set: either a
*  command for a program has ended, or there are lines to be printed.
*
         DS    0D
SUBBACK  LR    5,1
         USING SUBBACK,5
         LCTL  0,0,CR0NONE
         CLI   STEPRES,3           Did the operator stop it?
         BNE   *+8
         MVI   SUBLEVEL,0          Then stop them all
         CLI   SUBLEVEL,0
         BE    SUBPAPER
*
         SR    4,4                 R4 = the return code
         CLI   LASTID+6,C'W'
         BNE   *+8
         LA    4,4
         CLI   LASTID+6,C'E'
         BNE   *+8
         LA    4,8
         CLI   LASTID+6,C'S'
         BNE   *+8
         LA    4,12
         CLI   STEPRES,1           Did its program go wrong?
         BE    *+8
         LA    4,12
         C     4,STEPCODE
         BNL   *+8
         L     4,STEPCODE
*
         SR    1,1
         IC    1,SUBLEVEL
         BCTR  1,0
         STC   1,SUBLEVEL
         LR    9,1
         LR    6,1
         SLL   6,16
         A     6,SUBMEM2
         MH    9,SUBSIZE2
         L     1,ASUBSAVE
         AR    9,1
         L     2,USERLOW           Put everything back
         LA    3,1
         SLL   3,16
         LR    7,3
         MVCL  2,6
         MVC   USERREGS(64),0(9)
         MVC   USERPSW,64(9)
         ST    4,USERREGS+60       R15 = the return code
         CLI   LASTID,C' '         If it told us nothing new, EXPLAIN
         BNE   *+10                  is still about the last one
         MVC   LASTID,72(9)
         CLI   STEPCMD,0           But for a job, only the code of the
         BE    *+10                  program itself counts
         MVC   LASTID,BLANKS80
         CLI   SUBLEVEL,0
         BNE   SUBGO
         CLC   PAPCUR,PAPSTART     Keep ENDHOOK if lines are waiting
         BNE   SUBGO
         MVI   ENDHOOK,0
SUBGO    MVI   STEPRES,2
         LCTL  0,0,CR0KEY
         B     RESUME
*
*  Print the lines that are waiting. R3 = 0 if it did not work.
*
SUBPAPER MVI   ENDHOOK,0
         L     3,PAPSTART
         L     4,PAPCUR
         ST    3,PAPCUR
         CR    3,4
         BE    PROMPT
         MVC   FNAME,PAPNAME
         L     1,PAPKEEP
         MVC   1(1,1),PAPCONT
         MVI   PAPCONT,0
         L     1,PAPFILE
         BALR  14,1
         L     1,PAPKEEP
         MVI   1(1),0
         LTR   3,3
         BZ    SUBPAPNO
         L     2,PAPDONE
         LA    3,PRTDONEL
         BAL   10,TELLABS
         B     PROMPT
SUBPAPNO L     2,PAPBADM
         LA    3,L'PRTBADM
         BAL   10,TELLABS
         CLI   JOBON,0             Then a job step cannot be a success
         BE    PROMPT
         MVI   STEPRES,5
         B     PROMPT
SUBMEM2  DC    X'00240000'
SUBSIZE2 DC    H'80'
         DROP  5
*
*  SVC 7: read a file of text. R1 = where to, R0 = how much room there
*  is, at least 80. The name of the file is there, in 80 characters.
*  If it has only one part, we look for DAVE.name.REXX, then for
*  PICO1.name.REXX. We set R0 to the length. If there is no such file,
*  we say so and that is the end of the program.
*
         DS    0D
SVCFILE  LR    7,0
         BAL   11,CHKUSER          R6 = the area
         ST    0,TXTROOM-SVCFILE(,5)
         ST    6,TXTAREA-SVCFILE(,5)
         LR    7,5
         USING SVCFILE,7
         MVC   INBUF,0(6)
         MVI   STEPRES,1           This is how it ends, if it does
         MVC   STEPCODE,EIGHT
         LCTL  0,0,CR0NONE
         MVC   DEFTYPE,TXTTYPE
         BAL   11,OPENLIST
         LA    4,INBUF
         L     5,EIGHTY
         BAL   11,NEEDNAME
         BAL   11,FINDFILE
         LTR   9,9
         BNZ   TXTGOT
         CLC   PARTS,ONE           Did we fill in the owner?
         BNE   NOFILE
         MVC   HOLDOWN,OWNER
         MVC   OWNER,SYSOWNER
         BAL   11,FULLNAME
         MVC   OWNER,HOLDOWN
         BAL   11,FINDFILE
         LTR   9,9
         BNZ   TXTGOT
         BAL   11,FULLNAME
         B     NOFILE
         USING FILE,9
TXTGOT   CLI   FILETYPE,0
         BNE   SHOWPROG
         LA    2,TXTBIG
         LA    3,L'TXTBIG
         CLC   FILEBYTS,TXTROOM
         BH    SAYLINE
         MVI   LOCFILE,X'06'
         MVI   FMOVE,X'42'
         BAL   11,FILEIO
         L     5,FILEBYTS
         DROP  9
         ST    5,USERREGS
         L     4,AFILEBUF
         L     2,TXTAREA
         LR    3,5
         MVCL  2,4
         CLI   SUBLEVEL,0          The heading, if it prints anything
         BNE   TXTGOOD
         MVC   PAPNAME,FNAME
TXTGOOD  XC    USERREGS+60(4),USERREGS+60
         MVI   STEPRES,2
         LCTL  0,0,CR0KEY
         B     RESUME
TXTAREA  DC    F'0'
TXTROOM  DC    F'0'
TXTTYPE  DC    CL8'REXX'
TXTBIG   DC    C'PCR016E THE FILE IS TOO BIG FOR THIS PROGRAM'
         DROP  7
*
*  SVC 8: print a line on paper. R1 = the text, R0 = its length. We
*  keep the lines until the program ends, so that they all come out
*  together. We set R15 to 0, or to 8 if there is no printer.
*
         DS    0D
SVCPAPER DS    0H
         USING SVCPAPER,5
         LR    7,0
         LTR   7,7
         BNM   *+6
         SR    7,7
         C     7,LINEMAX
         BNH   *+8
         L     7,LINEMAX
         ST    7,PAPLEN
         BAL   11,CHKUSER
         L     8,PAPCUR
         L     7,PAPLEN
         C     8,PAPSTART
         BNE   PAPROOM
         L     1,PAPFIND           The first line: is there a printer?
         BALR  14,1
         LTR   3,3
         BNZ   PAPROOM
         L     2,PAPNONE
         LA    3,L'PRTNONE
PAPBAD   BAL   10,TELLABS
         MVC   USERREGS+60(4),EIGHT
         B     RESUME
PAPROOM  LA    1,1(7,8)            Is there room for one more?
         C     1,PAPMAX
         BNH   PAPADD
         LR    4,8                 No: print what we have
         L     3,PAPSTART
         LR    8,3
         ST    3,PAPCUR
         MVC   FNAME,PAPNAME
         L     1,PAPKEEP
         MVI   0(1),1              and say that there will be more
         MVC   1(1,1),PAPCONT
         MVI   PAPCONT,1
         L     1,PAPFILE
         BALR  14,1
         L     1,PAPKEEP
         XC    0(2,1),0(1)
         L     2,PAPBADM
         LTR   3,3
         LA    3,L'PRTBADM
         BZ    PAPBAD
PAPADD   STC   7,0(,8)
         LTR   7,7
         BZ    PAPADD2
         BCTR  7,0
         EX    7,PAPMOVE
         LA    7,1(,7)
PAPADD2  LA    8,1(7,8)
         ST    8,PAPCUR
         MVI   ENDHOOK,1
         XC    USERREGS+60(4),USERREGS+60
         B     RESUME
PAPMOVE  MVC   1(0,8),0(6)
PAPLEN   DC    F'0'
PAPSTART DC    X'00038000'         32 KB, after the text of a job
PAPCUR   DC    X'00038000'
PAPMAX   DC    X'00040000'
PAPFIND  DC    A(PRTFIND)
PAPFILE  DC    A(PRTFILE)
PAPNONE  DC    A(PRTNONE)
PAPDONE  DC    A(PRTDONE)
PAPBADM  DC    A(PRTBADM)
PAPKEEP  DC    A(PRTKEEP)
PAPCONT  DC    X'00'
PAPNAME  DC    CL44'OUTPUT OF A PROGRAM'
         DROP  5
*
*  SVC 9: like SVC 1, but the line is a message. It goes to the log,
*  and EXPLAIN knows which one was the last.
*
SVCTELL  LR    7,0
         LTR   7,7
         BNP   SVCPRINT
         C     7,LINEMAX
         BH    SVCPRINT
         LR    3,7
         BAL   11,CHKUSER
         LR    2,6
         BAL   10,TELLABS
         B     RESUME
*
*  DECKERR: a card could not be read. Ask the reader why. If a line of a
*  file on the PC is too long for a card, say so, and end the command.
*
         DS    0D
DECKERR  STM   14,2,DECKREGS-DECKERR(1)
         LR    3,1
         USING DECKERR,3
         L     1,RDRSID
         LA    2,DECKSNS
         BAL   14,STARTIO
         CLI   IODONE,1
         BNE   DECKERR9
         TM    DECKWHY,X'18'       Equipment check or data check
         BZ    DECKERR9
         LA    2,DECKLONG
         LA    3,L'DECKLONG
         B     SAYLINE
DECKERR9 LM    14,2,DECKREGS
         BR    14
         DS    0D
DECKSNS  DC    X'04',AL3(DECKWHY),X'20000020'
DECKREGS DC    5F'0'
DECKWHY  DC    XL32'00'
DECKLONG DC    C'PDS038E A LINE HAS MORE THAN 80 CHARACTERS'
         DROP  3
         DS    0D
* ---------------------------------------------------------------------
*  EXPADM: EXPLAIN, and what to say to a command that we do not know
* ---------------------------------------------------------------------
*  EXPLAIN PCR002           a message, from PICO1.MESSAGES.TEXT
*  EXPLAIN PSW              a word, from PICO1.TOPICS.TEXT
*  EXPLAIN PSW 000A0000 0000600D     what those digits mean
*  EXPLAIN                  the last message that was not an "I". If
*                           there was none: the list of words
*
         DS    0D
CMDEXPL  LR    7,6
         USING CMDEXPL,7
         LR    1,5                 R1 = how much was typed
         LR    5,7                 From here on the base is R5
         DROP  7
         USING CMDEXPL,5
         MVC   EXPARGS,BLANKS80
         LTR   1,1                 Keep what was typed, in capitals
         BZ    EXPSTART
         BCTR  1,0
         EX    1,EXPMOVE
EXPSTART DS    0H
         OC    EXPARGS,BLANKS80
         LA    1,EXPARGS
         LA    0,72
EXPSKIP  CLI   0(1),C' '
         BNE   EXPWORD
         LA    1,1(,1)
         BCT   0,EXPSKIP
         MVC   JWORD,LASTID        Nothing: take the last message
         CLI   JWORD,C' '
         BE    EXPLIST
         LA    2,EXPLAST
         LA    3,L'EXPLAST
         BAL   10,PRINT
         B     EXPMSG
EXPLIST  DS    0H
         MVC   JWORD,EXPTOPIC
         B     EXPLOOK
EXPWORD  MVC   JWORD,BLANKS        R1 = the word
         LA    2,JWORD
         LA    3,8
EXPWORD1 CLI   0(1),C' '
         BE    EXPWORD2
         MVC   0(1,2),0(1)
         LA    1,1(,1)
         LA    2,1(,2)
         BCT   3,EXPWORD1
EXPWORD2 CLC   JWORD(4),EXPPSW     EXPLAIN PSW, and digits after it?
         BNE   EXPKIND
         LA    2,EXPHEX
         SR    3,3                 R3 = how many there are
         LA    4,EXPARGS+80
EXPDIG   CR    1,4
         BNL   EXPDIG9
         CLI   0(1),C' '
         BE    EXPDIG2
         LA    3,1(,3)
         C     3,EXP16
         BH    EXPBAD
         MVC   0(1,2),0(1)
         CLI   0(2),C'0'
         BNL   EXPDIG1
         CLI   0(2),C'A'
         BL    EXPBAD
         CLI   0(2),C'F'
         BH    EXPBAD
         IC    0,0(,2)             A to F: make X'C1' into X'FA'
         A     0,EXPA2F
         STC   0,0(,2)
         B     EXPDIG1A
EXPDIG1  CLI   0(2),C'9'
         BH    EXPBAD
EXPDIG1A LA    2,1(,2)
EXPDIG2  LA    1,1(,1)
         B     EXPDIG
EXPDIG9  LTR   3,3
         BZ    EXPKIND
         C     3,EXP16
         BE    EXPDECOD
EXPBAD   LA    2,EXPUSE
         LA    3,L'EXPUSE
         B     SAYLINE
*
*  Which file is it in? A message has a digit in fourth place.
*
EXPKIND  CLI   JWORD,C'P'
         BNE   EXPLOOK
         CLI   JWORD+3,C'0'
         BL    EXPLOOK
EXPMSG   MVI   JWORD+6,C' '        The letter at the end can be left
         MVI   JWORD+7,C' '          off
         MVC   EXPLEN,EXPSIX
         MVC   FNAME,EXPLFILE
         B     EXPREAD
EXPLOOK  MVC   EXPLEN,EXPEIGHT
         MVC   FNAME,EXPTFILE
EXPREAD  BAL   10,EXPFIND
         LTR   6,6
         BZ    EXPNONE
         BAL   10,EXPSHOW
         B     PROMPT
EXPNONE  MVC   FNAME,BLANKS80
         MVC   FNAME(8),JWORD
         LA    2,NOEXPLM-MSGS
         LA    3,L'NOEXPLM
         BAL   11,ADDNAME
         BAL   10,TELLABS
         LA    2,EXPMORE
         LA    3,L'EXPMORE
         BAL   10,PRINT
         B     PROMPT
*
*  EXPFIND: read the file in FNAME, and look for JWORD at the start of
*  a line that follows an empty one. R6 = that line, or zero, and
*  R7 = the end of the file. EXPLEN = how many letters to compare, less
*  one. Returns through R10.
*
EXPFIND  ST    10,EXPRET
         BAL   11,OPENLIST
         BAL   11,FINDFILE
         LTR   9,9
         BZ    NOFILE
         USING FILE,9
         MVI   LOCFILE,X'06'
         MVI   FMOVE,X'42'
         BAL   11,FILEIO
         L     10,EXPRET
         L     6,AFILEBUF
         LR    7,6
         A     7,FILEBYTS
         DROP  9
         LH    4,EXPLEN
         LA    2,1                 R2 = 1 after an empty line
EXPFIND1 CR    6,7
         BNL   EXPFIND4
         SR    3,3
         IC    3,0(,6)
         LTR   2,2
         BZ    EXPFIND2
         CR    3,4
         BNH   EXPFIND2
         EX    4,EXPCLC
         BER   10
EXPFIND2 SR    2,2
         LTR   3,3
         BNZ   EXPFIND3
         LA    2,1
EXPFIND3 LA    6,1(3,6)
         B     EXPFIND1
EXPFIND4 SR    6,6
         BR    10
EXPCLC   CLC   JWORD(0),1(6)
*
*  EXPSHOW: print from line R6 up to the next empty one
*
EXPSHOW  ST    10,EXPRET
EXPSHOW1 SR    3,3
         IC    3,0(,6)
         LTR   3,3
         BZ    EXPSHOW2
         LA    2,1(,6)
         LA    6,1(3,6)
         BAL   10,PRINT
         CR    6,7
         BL    EXPSHOW1
EXPSHOW2 L     10,EXPRET
         BR    10
*
*  A PSW: say what each part means. The digits are in EXPHEX, where A
*  to F are X'FA' to X'FF', so PACK can turn them into bytes.
*
EXPDECOD PACK  EXPBYTES(5),EXPHEX(9)
         PACK  EXPBYTES+4(5),EXPHEX+8(9)
         LA    6,EXPTAB            R6 = the next line of the table
         LA    7,NEXPTAB
EXPDEC1  SR    1,1
         IC    1,0(,6)             Which byte, and which bit?
         LA    1,EXPBYTES(1)
         SR    2,2
         IC    2,1(,6)
         EX    2,EXPTM
         LA    2,2(,6)             What it says if the bit is 0
         BZ    *+8
         LA    2,50(,6)            and if it is 1
         LA    3,48
         BAL   10,PRINT
         LA    6,98(,6)
         BCT   7,EXPDEC1
         UNPK  HEXWORK(9),EXPBYTES+4(5)
         TR    HEXWORK(8),HEXTAB-240
         NI    EXPBYTES+4,X'7F'
         UNPK  EXPADDR(9),EXPBYTES+4(5)
         TR    EXPADDR(8),HEXTAB-240
         MVI   EXPADDR+8,C' '
         LA    2,EXPMARK
         LA    3,EXPMARKL
         BAL   10,PRINT
*
*  And what does that mean, all together?
*
         LA    2,EXPBUSY
         TM    EXPBYTES+1,X'02'    Is the wait bit on?
         BZ    EXPDEC5
         LA    2,EXPSLEEP
         TM    EXPBYTES,X'03'      Can anything wake it?
         BNZ   EXPDEC5
         LA    2,EXPHALT
         LA    3,L'EXPHALT
         BAL   10,PRINT
         MVC   JWORD,BLANKS        Then the address is a halt code
         MVC   JWORD(4),HEXWORK+4
         MVC   EXPLEN,EXPEIGHT
         MVC   FNAME,EXPTFILE
         CLC   HEXWORK(4),EXPZEROS
         BNE   EXPDEC4
         BAL   10,EXPFIND
         LTR   6,6
         BZ    EXPDEC4
         BAL   10,EXPSHOW
         B     PROMPT
EXPDEC4  LA    2,EXPOTHER
EXPDEC5  LA    3,L'EXPOTHER
         BAL   10,PRINT
         B     PROMPT
EXPMOVE  MVC   EXPARGS(0),0(4)
EXPTM    TM    0(1),0
*
*  UNKNOWN comes here: is it a command for Hercules?
*
         DROP  5
         DS    0D
EXPUNKN  LR    5,1
         USING EXPUNKN,5
         LA    1,EXPHERC
         LA    0,NEXPHERC
EXPUNK1  CLC   VERB,0(1)
         BE    EXPUNK2
         LA    1,8(,1)
         BCT   0,EXPUNK1
         LA    2,NOTKNOWN-MSGS
         LA    3,L'NOTKNOWN
         CLC   CURTERM,ZERO
         BE    SAYDONE
         LA    2,EXPNOT3
         LA    3,L'EXPNOT3
         B     SAYLINE
EXPUNK2  LA    2,EXPNOTUS
         LA    3,L'EXPNOTUS
         CLC   CURTERM,ZERO
         BE    SAYLINE
         LA    2,EXPWINDO
         LA    3,L'EXPWINDO
         B     SAYLINE
EXPHERC  DC    CL8'IPL'
         DC    CL8'DEVINIT'
         DC    CL8'DEVLIST'
         DC    CL8'EXT'
         DC    CL8'QUIT'
         DC    CL8'EXIT'
         DC    CL8'START'
         DC    CL8'STOP'
         DC    CL8'PSW'
         DC    CL8'GPR'
         DC    CL8'ATTACH'
         DC    CL8'DETACH'
         DC    CL8'SCRIPT'
         DC    CL8'VERSION'
NEXPHERC EQU   (*-EXPHERC)/8
EXPNOTUS DC    C'PCN003E THAT ONE IS FOR HERCULES. TYPE IT WITHOUT THE /'
EXPWINDO DC    C'PCN004E THAT ONE IS FOR HERCULES. TYPE IT IN ITS WINDOW'
EXPNOT3  DC    C'PCR002E THAT IS NOT A COMMAND. TYPE HELP FOR A LIST'
         DROP  5
*
         DS    0F
EXP16  DC    F'16'
EXPA2F   DC    F'57'
EXPRET   DC    F'0'
EXPLEN   DC    H'0'
EXPSIX   DC    H'5'
EXPEIGHT DC    H'7'
EXPARGS  DC    CL80' '
         DC    C' '
EXPHEX   DC    CL17' '
EXPBYTES DC    XL9'00'
EXPPSW   DC    CL4'PSW'
EXPZEROS DC    C'0000'
EXPTOPIC DC    CL8'TOPICS'
EXPTFILE DC    CL44'PICO1.TOPICS.TEXT'
EXPLAST  DC    C'THE LAST WARNING OR ERROR HERE WAS:'
EXPMORE  DC    C'TYPE  EXPLAIN TOPICS  FOR A LIST OF WORDS'
EXPUSE   DC    C'PCR017E A PSW HAS 16 DIGITS, LIKE 000A0000 0000600D'
*
*  Each entry: the byte, the bit, what to say if it is 0, and if it is 1
*
EXPTAB   DC    AL1(1,X'02')
         DC    CL48'THE STICKY NOTE SAYS:     THE MACHINE IS WORKING'
         DC    CL48'THE STICKY NOTE SAYS:     THE MACHINE IS WAITING'
         DC    AL1(0,X'02')
         DC    CL48'  DEVICES                 MAY NOT INTERRUPT'
         DC    CL48'  DEVICES                 MAY INTERRUPT'
         DC    AL1(0,X'01')
         DC    CL48'  CLOCK AND OPERATOR KEY  MAY NOT INTERRUPT'
         DC    CL48'  CLOCK AND OPERATOR KEY  MAY INTERRUPT'
         DC    AL1(1,X'01')
         DC    CL48'  SYSTEM MODE             ANYTHING IS ALLOWED'
         DC    CL48'  PROGRAM MODE            LESS IS ALLOWED'
NEXPTAB  EQU   (*-EXPTAB)/98
EXPMARK  DC    C'THE BOOKMARK IS AT:       ADDRESS '
EXPADDR  DC    CL9' '
EXPMARKL EQU   *-EXPMARK
EXPBUSY  DC    CL60'ALL TOGETHER: THE MACHINE IS AT WORK AT THAT ADDRESS.'
EXPSLEEP DC    CL60'ALL TOGETHER: IT IS ASLEEP UNTIL SOMETHING HAPPENS. FINE.'
EXPOTHER DC    CL60'THE ADDRESS IS NOT A HALT CODE OF PICO/OS.'
EXPHALT  DC    C'ALL TOGETHER: IT HAS HALTED. THE ADDRESS IS JUST A CODE:'
* ---------------------------------------------------------------------
*  The boot block. INSTALL writes this to block 0 of the disk. An IPL
*  reads it into address 800, so it must run there, not here. That is
*  why its addresses are worked out from its own start.
* ---------------------------------------------------------------------
         DS    0D
BOOTBLK  DC    X'00080000',X'80000818'   IPL PSW: start just below
         DC    X'02000800',X'20000200'   Read all of block 0 into 800
         DC    XL8'00'                   Not used
         DROP  12,13,15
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
         LM    12,13,COREADDR      Enter the core
         BR    12
BTFAIL   LPSW  BTDSKPSW
         DS    0D
BTDSKPSW DC    X'000A0000',X'0000D15C'
BTBADPSW DC    X'000A0000',X'00000BAD'
BTPGM    DC    X'63',AL3(BTEXT-BOOTBLK+X'800'),X'40000010'
         DC    X'43',AL3(BTLOW-BOOTBLK+X'800'),X'40000008'
         DC    X'42',AL3(LOADER),X'40000200'
         DC    X'43',AL3(BTCORE-BOOTBLK+X'800'),X'40000008'
         DC    X'42',AL3(CORE),X'4000',AL2(PART1*512)
         DC    X'43',AL3(BTCORE2-BOOTBLK+X'800'),X'40000008'
         DC    X'42',AL3(CORE+PART1*512),X'0000',AL2(PART2*512)
BTORB    DC    F'0',X'0000FF00',A(BTPGM-BOOTBLK+X'800')
BTEXT    DC    X'40000000',2F'0',F'129'     Blocks 0 to 129, no writing
BTLOW    DC    X'0600',H'1',F'1'            Read 1 block at block 1
BTCORE   DC    X'0600',AL2(PART1),F'2'   Read the core from block 2
BTCORE2  DC    X'0600',AL2(PART2),F'72'  and the rest from block 72
         ORG   BOOTBLK+512
         DROP  15
COREEND  DS    0X
BTIRB    EQU   BOOTBLK+512         Just after the block, once at 800
COREBLKS EQU   (COREEND-CORE+511)/512
PART1    EQU   54                  Those in blocks 2 to 55
PART2    EQU   COREBLKS-PART1      Those in blocks 72 and up
NCARDS   EQU   (COREEND-CORE+79)/80
*
*  One entry in the file list. A free entry is all zeros.
*
FILE     DSECT
FILENAME DS    CL44
FILESTRT DS    F                   Its first block
FILETYPE DS    X                   0 text, 1 a program, 2 the core,
*                                    3 the users
         DS    X
FILEBLKS DS    H                   How many blocks it has
FILEBYTS DS    F                   How many bytes are used
FILETIME DS    XL4                 When it was saved
FILEPERM DS    XL4                 1 for each user who has a permit to
*                                    read it, in the order of the users
FILELEN  EQU   *-FILE
NFILES   EQU   8192/FILELEN-1
*
*  The same up to milestone 8
*
OLDFILE  DSECT
OLDNAME  DS    CL16
OLDSTRT  DS    F
OLDTYPE  DS    X
         DS    X
OLDBLKS  DS    H
OLDBYTS  DS    F
OLDTIME  DS    XL4
OLDLEN   EQU   *-OLDFILE
*
*  One 3270. TROWS is a copy of the lines in the middle of its
*  screen, 20 or more. Each has an attribute, then 79 characters.
*
TERM     DSECT
TSID     DS    F                   Its subchannel, zero if none
TNUMBER  DS    CL4                 Its device number, to show
TLEGEND  DS    F                   The last line of the screen
TNROWS   DS    H                   Lines of text it can show
TROW     DS    H                   Lines in use
TLINES   DS    H                   Lines since someone last typed
TCONN    DS    X                   1 if someone is connected
TATTN    DS    X                   1 if a key was pressed
TREADY   DS    X                   1 if someone just connected
TSKIP    DS    X                   1 to drop the rest of the output
TFILL    DS    X                   1 to fill in the last command
TSLOT    DS    X                   Which user, 0 to 3: see FILEPERM
THINT    DS    H                   On the logon screen, the line that
*                                    says what to type. Zero elsewhere.
TLAST    DS    CL80                The last command
TUSER    DS    CL8                 Who is logged on
         DS    CL1                 Always a blank
TON      DS    X                   1 if someone is logged on
TLOG     DS    X                   What we are asking for: see USERADM
TNEW     DS    XL40                A new password, not yet confirmed
TCOLOR   DS    X                   1 if it can show colors
TLASTID  DS    CL8                 LASTID, while others are at work
TSINCE   DS    XL8                 When they logged on,
TBEFORE  DS    XL8                   and the time before that
         DS    0D
TROWS    DS    39CL80
         ORG   TERM+3584
TERMLEN  EQU   *-TERM
MAXTERM  EQU   4
NROWS    EQU   20
MAXROWS  EQU   39                  With 43 lines, a model 4
*
*  A user, in PICO1.USERS. That file has room for more than MAXUSR.
*
USR      DSECT
UNAME    DS    CL8                 Zeros if this place is free
UHAS     DS    X                   1 if there is a password
UGUEST   DS    X                   1 for GUEST with the password guest
         DS    XL6
USALT    DS    XL8                 When it was set
UHASH    DS    XL32                What SHA-256 made of it
ULAST    DS    XL8                 When they last logged on
USRLEN   EQU   *-USR
MAXUSR   EQU   4
*
*  One line in the editor. EDTAB lists their addresses, in the order
*  of the text.
*
EDLINE   DSECT
LNEW     DS    X                   1 inserted, nothing typed there yet
LMARK    DS    X                   1 if there is a line command
LCMD     DS    CL2                 The line command
LCNT     DS    F                   The number after it, or zero
LTEXT    DS    CL80
EDLINEL  EQU   *-EDLINE
MAXLINES EQU   10000
*
*  One step of a job, for the log
*
STEP     DSECT
SNAME    DS    CL8
SPGM     DS    CL8
SCODE    DS    F                   Its return code
SRESULT  DS    X                   Which line of RESULTS describes it
SCMD     DS    X                   1 if it is a command
         DS    XL2
STEPLEN  EQU   *-STEP
MAXSTEP  EQU   50
*
*  One DD statement
*
DD       DSECT
DDNAME   DS    CL8
DDCUR    DS    F                   The next line
DDEND    DS    F                   Just past the last one, for reading
DDBUF    DS    F                   Its 32768 bytes
DDKIND   DS    X                   0 free, 1 SYSOUT, 2 a file,
*                                    3 lines in the job itself,
*                                    4 SYSOUT=A, the printer
DDSTATE  DS    X                   0 not used yet, 1 being read,
*                                    2 being written
DDPART   DS    X                   1 part of it is printed, 2 failed
DDAPP    DS    X                   1 to add to the end of the file
DDDSN    DS    CL44                The full name of the file
DDLEN    EQU   *-DD
MAXDD    EQU   8
*
*  The first 16 bytes of every program
*
PROGHDR  DSECT
PROGMARK DS    CL8                 PROGRAM1
PROGLEN  DS    F                   Its length, including these bytes
PROGSTRT DS    F                   Where it starts, from its first byte
         END   IMG
