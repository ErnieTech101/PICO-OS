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
         MVC   0(12,1),LOADMSG+8   MILESTONE and its number
         LA    1,12(,1)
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
*  RENAME old new. The name is all that changes: the text stays where
*  it is on the disk. The type of the old name is added to a new one
*  without a type. GETNAME needs R4 and R5, so the base here is R7.
*
CMDREN   L     7,AINFOADM
         USING INFOADM,7
         MVC   DEFTYPE,TTEXT
         BAL   11,OPENLIST
         BAL   11,GETNAME
         LTR   8,8
         BZ    RENUSE
         BM    RENBAD
         STM   4,5,ISAVE
         L     9,AUSRWRIT          May they change it?
         BALR  9,9
         BAL   11,FINDFILE
         LTR   9,9
         BZ    NOFILE
         USING FILE,9
         CLC   FNAME,LOGFILE       The system needs that one
         BE    SYSFILE
         CLI   FILETYPE,2
         BNL   SYSFILE
         ST    9,ISAVE+8
         MVC   IOWNER(44),FNAME
         LA    1,FNAME+44          The type is what follows the last
RENTYPE1 BCTR  1,0                   period
         CLI   0(1),C'.'
         BNE   RENTYPE1
         MVC   DEFTYPE,1(1)
         LM    4,5,ISAVE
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
         L     9,ISAVE+8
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
         L     9,ISAVE+8
         MVC   FILENAME,FNAME
         BAL   11,WRITLIST
         LA    2,IMDONE
         LA    3,L'IMDONE
         B     RENSAY
RENUSED  LA    2,IMUSED
         LA    3,L'IMUSED
RENSAY   S     2,AMSGS             SAYNAME adds this again
         B     SAYNAME
RENUSE   LA    2,IMRENUSE
         LA    3,L'IMRENUSE
         B     SAYLINE
RENBAD   LA    2,NAMEBAD-MSGS
         LA    3,L'NAMEBAD
         B     SAYDONE
RENKIND  LA    2,IMKIND
         LA    3,L'IMKIND
         B     SAYLINE
         DROP  7,9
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
IDEVNO   DC    XL2'00'
         DC    X'00'               For UNPK
IWASON   DC    X'00'
IEDIT    DC    CL8' '
IWORD    DC    CL8' '
IOWNER   DC    CL52' '
ILINE    DC    CL80' '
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
IMRENUSE DC    C'PDS039E USE RENAME LIKE THIS: RENAME OLDNAME NEWNAME'
IMDONE   DC    C'PDS040I THE NAME IS NOW'
IMUSED   DC    C'PDS041E THERE IS ALREADY A FILE'
IMKIND   DC    C'PDS042E THE TYPE PROG IS FOR PROGRAMS, AND ONLY FOR THEM'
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
         DC    X'0009C00000100000',CL36'Not used ........................'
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
