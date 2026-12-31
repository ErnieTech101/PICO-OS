         TITLE 'PICO/OS NETADM - NETWORK MESSAGES'
* ---------------------------------------------------------------------
*  NETADM: Network Administration, PNM
*
*  Whoever looks after PICO/OS can write short messages for all who
*  use it. They wait on a server on the Internet. PICO/OS calls that
*  server now and then, over a telephone line, and keeps what it gets
*  in the file PICO1.BRODCAST.TEXT. LISTBC shows them.
*
*  The telephone line is device 0040. Hercules plays an IBM 2703, the
*  box that joined such lines to a mainframe. It is a leased line, one
*  that always leads to the same place: hercules.cnf says where. The
*  line works by itself, like any other device, so nobody at PICO/OS
*  ever has to wait for the server.
*
*  This part is not in the core, which is nearly full. It is the file
*  PICO1.NETADM.PROG. The core reads it at the IPL, puts it at A0000,
*  and calls it in five ways. The branches after the heading are in
*  that order:
*     0   IDLE has nothing to do. See to the telephone line.
*     4   The IPL. R2 = the table NETVEC, with what we use of the core
*     8   LISTBC
*     12  NETWORK. R4 = the text after it, R5 = its length
*     16  Someone has logged on
*  All return through R14.
*
*  What the server sends, in EBCDIC:
*     STX, X'02'
*     PICO/OS NETWORK MESSAGES
*     MESSAGE 12 2027-01-20 VERSION 1.1 IS READY
*      One or more lines of text, each with a blank in front
*     and so on, the newest message first, ten at the most
*     END
*     ETX, X'03'
*  Each line ends with X'15'. All of it fits in 4000 bytes, for that is
*  as much as the 2703 can hold. We check it with care, for it comes
*  from outside.
*
*  Our base is R7. The core needs R12, R13 and R15 left alone. After a
*  routine of the core that changes R7, we make it A0000 again.
* ---------------------------------------------------------------------
NETADM   START X'A0000'
         DC    CL8'PROGRAM1'       These 16 bytes start every program
         DC    A(NEND-NETADM)      Its length
         DC    A(NRUN-NETADM)      Where RUN would start it
         USING NETADM,7
         B     NSTEP
         B     NINIT
         B     NLIST
         B     NCMD
         B     NLOGON
         DC    CL4'NET1'           The core looks for this
         DROP  7
*
*  Someone typed RUN PICO1.NETADM.PROG
*
NRUN     BALR  12,0
         USING *,12
         LA    1,NRUNMSG
         LA    0,L'NRUNMSG
         SVC   1
         SR    15,15
         SVC   0
NRUNMSG  DC    C'This is a part of PICO/OS itself. Try LISTBC.'
         DS    0H
         DROP  12
         USING NETADM,7
* ---------------------------------------------------------------------
*  NINIT: at the IPL. Find the line, and read our two files.
* ---------------------------------------------------------------------
NINIT    ST    14,NRET
         MVC   NVEC(NVECLEN),0(2)
         LA    3,X'40'             The device number
         L     1,VFINDDEV
         BALR  10,1
         L     9,VNET
         USING NET,9
         ST    1,NETSID            Zero if there is no line
         MVI   NSTATE,0
         MVI   NLAST,0
         MVI   NCNT,0
         MVI   NON,1               On, unless the settings say OFF
         LA    2,NSETFILE          The settings: ON or OFF
         BAL   10,NREAD
         LTR   3,3
         BZ    NINIT4
         CLC   0(4,2),NOFFLINE
         BNE   NINIT4
         MVI   NON,0
NINIT4   LA    2,NMSGFILE          The messages that we have
         BAL   10,NREAD
         LTR   3,3
         BZ    NINIT5
         C     3,NLIMIT
         BH    NINIT5
         ST    3,NWLEN
         LR    5,3
         LR    4,2
         L     2,ANWORK
         MVCL  2,4
         BAL   11,NINDEX
         BNE   NINIT5              Not as it should be: do without
         BAL   11,NKEEP
NINIT5   LA    3,10                First let the system settle
         BAL   11,NSTART
         L     14,NRET
         BR    14
*
*  NSTART: be ready to call in R3 seconds, if we may and can
*
NSTART   L     9,VNET
         MVI   NSTATE,0
         CLI   NON,1
         BNER  11
         CLC   NETSID,NZERO
         BER   11
         MVI   NSTATE,4
*
*  NDUEIN: set NDUE, the time when we must do something, to R3 seconds
*     from now. Uses R2, R3, R4.
*
NDUEIN   M     2,NMILLION
         SLDL  2,12                In the units of the clock
         STCK  NNOW
         AL    3,NNOW+4
         BC    12,NDUEIN1
         LA    2,1(,2)
NDUEIN1  AL    2,NNOW
         STM   2,3,NDUE
         BR    11
* ---------------------------------------------------------------------
*  NSTEP: IDLE comes here each time it has nothing to do. NSTATE says
*  where we are:
*     0   nothing going on
*     4   waiting for the time to call
*     8   calling
*     12  trying the line, just before a call
*     16  the first call since Hercules was started
*  We set NETWAKE and NETALARM if we must be called again at some time,
*  and NETDID if we did something, so that IDLE looks around once more.
*
*  The whole call is one channel program: hang up, call, ask, listen,
*  and listen again to hear that the server has hung up. If one of
*  these fails, the device skips the rest. The last one always fails,
*  so how it ended tells us little. We look at what came in.
*  If it takes too long, we halt it.
*
*  Hercules has a habit that we must allow for. Once a leased line has
*  been used, the next command to call waits for ever, until it is
*  halted. The one after that works. So we try the line first, with a
*  call that we halt after a second if it has not ended by then.
*
*  There is one more. If a second Hercules on the same PC has our line,
*  ours does nothing, and all of Hercules stops for ever if we halt it.
*  So we halt nothing until a call has ended by itself. Until then we
*  just wait. That the line works is noted in a place that an IPL does
*  not touch, and that is empty when Hercules has just been started.
* ---------------------------------------------------------------------
NSTEP    ST    14,NRET
         L     9,VNET
         MVI   NETDID,0
         MVI   NETWAKE,0
         SR    1,1
         IC    1,NSTATE
         B     *+4(1)
         BR    14
         DC    H'0'
         B     NSWAIT
         B     NSCALL
         B     NSKNOCK
         B     NSPROBE
*
NSWAIT   STCK  NNOW
         CLC   NNOW,NDUE
         BL    NSLEEP
         MVI   NETDONE,0
         MVI   NHALTS,0
         L     2,ANBUF
         LA    3,4095
         SR    5,5
         MVCL  2,4
         L     1,ANALIVE           Do we know that the line is there?
         CLC   0(16,1),NALIVE
         BE    NSKNOCK0
         MVI   NSTATE,16
         LA    2,NKNOCK
         ST    2,NORB+8
         L     1,NETSID
         SSCH  NORB
         BNZ   NSBUSY
         B     NBACK               No alarm for this one
NSPROBE  CLI   NETDONE,0
         BE    NBACK
         MVI   NETDID,1
         STCK  NWHEN
         MVI   NLAST,2
         L     1,ANALIVE           It ended, so somebody is there
         MVC   0(16,1),NALIVE
         TM    NETSTAT,X'02'       Did it get through?
         BO    NSBAD
         B     NSCHAIN
NSKNOCK0 MVI   NETDONE,0
         LA    2,NKNOCK
         ST    2,NORB+8
         L     1,NETSID
         SSCH  NORB
         BNZ   NSBUSY
         MVI   NSTATE,12
         LA    3,1
         BAL   11,NDUEIN
         B     NSLEEP
*
NSKNOCK  CLI   NETDONE,0
         BE    NSLATE
NSCHAIN  MVI   NETDONE,0
         MVI   NHALTS,0
         LA    2,NCALLPGM
         ST    2,NORB+8
         L     1,NETSID
         SSCH  NORB
         BNZ   NSBUSY
         MVI   NSTATE,8
         LA    3,30                It has half a minute for all of it
         BAL   11,NDUEIN
NSLEEP   MVC   NETALARM,NDUE
         MVI   NETWAKE,1
NBACK    L     14,NRET
         BR    14
NSBUSY   MVI   NSTATE,4
         LA    3,60                Try again in a minute
         BAL   11,NDUEIN
         B     NSLEEP
*
NSCALL   CLI   NETDONE,0
         BNE   NSDONE
NSLATE   STCK  NNOW                Is it taking too long?
         CLC   NNOW,NDUE
         BL    NSLEEP
         IC    1,NHALTS
         LA    1,1(,1)
         STC   1,NHALTS
         CLI   NHALTS,4            It does not even stop? Then go on
         BL    *+12                  without it
         MVI   NETDONE,1
         MVI   NETDID,1
         L     1,NETSID
         HSCH
         LA    3,5
         BAL   11,NDUEIN
         B     NSLEEP
NSDONE   MVI   NETDID,1
         STCK  NWHEN
         MVI   NLAST,2             No answer
         L     2,ANBUF
         CLI   0(2),X'02'
         BNE   NSBAD
         MVI   NLAST,3             An answer, but not a good one
         BAL   10,NRECV
         CLI   NLAST,1
         BNE   NSBAD
         MVI   NFAILS,0
         L     3,NHOURS            All well: again in three hours
         B     NSAGAIN
NSBAD    LA    3,10                The first time, soon. The line may
         CLI   NFAILS,1              still have had the last call on it
         BL    NSBAD1
         LA    3,1800              Then in half an hour, then in three
         BE    NSBAD1                hours
         L     3,NHOURS
         B     NSAGAIN
NSBAD1   SR    1,1
         IC    1,NFAILS
         LA    1,1(,1)
         STC   1,NFAILS
NSAGAIN  BAL   11,NSTART
         B     NBACK
* ---------------------------------------------------------------------
*  NRECV: something came in, at NBUF. Turn it into lines as our files
*  have them, at NWORK: a length byte, then the text. If all is well,
*  and it is not what we have already, keep it.
*     Sets NLAST to 1 if it is good. Returns through R10.
* ---------------------------------------------------------------------
NRECV    ST    10,NRET2
         L     4,ANBUF
         CLI   0(4),X'02'
         BNER  10
         LA    4,1(,4)
         L     5,ANWORK
NRLINE   LR    6,5                 R6 = where its length goes
         LA    5,1(,5)
         SR    3,3
NRCHAR   CLI   0(4),X'15'
         BE    NREOL
         CLI   0(4),X'03'
         BE    NRETX
         CLI   0(4),X'40'          Only what can be shown. This also
         BLR   10                    stops at the end of what came in
         CLI   0(4),X'FF'
         BER   10
         C     3,NEIGHTY
         BNLR  10
         MVC   0(1,5),0(4)
         LA    3,1(,3)
         LA    4,1(,4)
         LA    5,1(,5)
         B     NRCHAR
NREOL    STC   3,0(,6)
         LA    4,1(,4)
         B     NRLINE
NRETX    LTR   3,3
         BNZR  10
         S     6,ANWORK
         ST    6,NWLEN
         BAL   11,NINDEX
         L     10,NRET2
         BNER  10
         MVI   NLAST,1
         L     2,ANWORK            Have we got this already?
         L     3,NWLEN
         L     4,ANCUR
         L     5,NCURLEN
         CLCL  2,4
         BER   10
         BAL   11,NKEEP
         LA    2,NMSGFILE
         L     8,ANCUR
         L     3,NCURLEN
         BAL   10,NWRITE
         LA    2,NMGOT             A line for the log
         LA    3,L'NMGOT
         L     1,VLOGADD
         BALR  14,1
         L     10,NRET2
         BR    10
*
*  NKEEP: what is at NWORK is good, so take it
*
NKEEP    L     4,ANWORK
         L     5,NWLEN
         L     2,ANCUR
         LR    3,5
         ST    5,NCURLEN
         MVCL  2,4
         MVC   NCNT,NWCNT
         MVC   NTAB(60),NWTAB
         BR    11
*
*  NINDEX: check the NWLEN bytes at NWORK, and note each message: its
*     number, where it is, and where its date is
*     Out:  NWCNT, NWTAB; condition code "equal" if all is well.
*     Uses R1 to R6, R8, R14. Returns through R11.
*
NINDEX   L     4,ANWORK            R4 = this line
         LR    5,4
         A     5,NWLEN             R5 = the end
         MVI   NWCNT,0
         XC    NWTAB(60),NWTAB
         LA    6,NWTAB
         CLI   0(4),L'NHEAD
         BNER  11
         CLC   1(L'NHEAD,4),NHEAD
         BNER  11
NIXLINE  SR    1,1
         IC    1,0(,4)
         LA    4,1(1,4)
         CR    4,5
         BNL   NIXBAD              No END
         SR    3,3
         IC    3,0(,4)             R3 = its length
         CLC   0(4,4),NTAIL
         BNE   NIXTEXT
         LA    1,4(,4)
         CR    1,5
         BR    11
NIXTEXT  LTR   3,3
         BZ    NIXBAD
         CLI   1(4),C' '
         BNE   NIXHEAD
         CLI   NWCNT,0             Text without a message?
         BE    NIXBAD
         C     3,NSEVENTY
         BH    NIXBAD
         B     NIXLINE
NIXHEAD  CLC   1(8,4),NMARK
         BNE   NIXBAD
         CLI   NWCNT,10
         BNL   NIXBAD
         LA    1,9(,4)             R1 moves along the number
         SR    8,8
         LA    14,5
NIXDIGIT CLI   0(1),C' '
         BE    NIXNUM
         CLI   0(1),C'0'
         BL    NIXBAD
         CLI   0(1),C'9'
         BH    NIXBAD
         BCT   14,*+8
         B     NIXBAD              More than four digits
         MH    8,NTEN
         SR    2,2
         IC    2,0(,1)
         S     2,NCHAR0
         AR    8,2
         LA    1,1(,1)
         B     NIXDIGIT
NIXNUM   LTR   8,8
         BZ    NIXBAD
         CLI   NWCNT,0             Each number is lower than the last
         BE    NIXNUM1
         LR    2,6
         S     2,NSIX
         CH    8,0(,2)
         BNL   NIXBAD
NIXNUM1  LA    1,1(,1)             The date
         LA    2,12(,1)            It must have room for that, a blank,
         LA    14,1(3,4)             and one letter
         CR    2,14
         BH    NIXBAD
         C     3,NEIGHTY
         BH    NIXBAD
         STH   8,0(,6)
         LR    2,4
         S     2,ANWORK
         STH   2,2(,6)
         S     1,ANWORK
         STH   1,4(,6)
         LA    6,6(,6)
         IC    1,NWCNT
         LA    1,1(,1)
         STC   1,NWCNT
         B     NIXLINE
NIXBAD   LTR   7,7                 Never "equal", for this is our base
         BR    11
* ---------------------------------------------------------------------
*  LISTBC: show the messages, the newest first
* ---------------------------------------------------------------------
NLIST    ST    14,NRET
         CLI   NCNT,0
         BNE   NLIST1
         LA    2,NMNONE
         LA    3,L'NMNONE
         BAL   11,NTELL
         B     NBACK
NLIST1   BAL   11,NSEEN
         LTR   8,8                 The console has no place to note it
         BZ    NLIST2
         CLC   10(2,8),NTAB
         BE    NLIST2
         MVC   10(2,8),NTAB        Now they have seen the newest
         L     1,VUSRKEEP
         L     7,VUSERADM
         BALR  10,1
         LA    7,X'A0'             Get our base back
         SLL   7,12
NLIST2   LA    2,NTITLE
         LA    3,L'NTITLE
         BAL   11,NPRINT
         SR    5,5
         IC    5,NCNT              R5 = messages left
         LA    8,NTAB              R8 = this one
NLMSG    MVC   NLINE,NLINE-1
         LH    4,2(,8)
         A     4,ANCUR             R4 = its first line
         LA    1,9(,4)
         LA    2,NLINE
NLNUM    MVC   0(1,2),0(1)
         LA    1,1(,1)
         LA    2,1(,2)
         CLI   0(1),C' '
         BNE   NLNUM
         LH    1,0(,8)
         C     1,NTHRESH
         BNH   *+10
         MVC   NLINE+4(3),NNEW
         LH    1,4(,8)
         A     1,ANCUR             R1 = the date
         MVC   NLINE+9(10),0(1)
         SR    3,3
         IC    3,0(,4)
         LA    2,1(3,4)            R2 = where the line ends
         LA    1,11(,1)
         SR    2,1                 R2 = the length of the subject
         BCTR  2,0
         EX    2,NLSUBJ
         LA    3,22(,2)
         LA    2,NLINE
         BAL   11,NPRINT
NLTEXT   SR    1,1                 Now the text
         IC    1,0(,4)
         LA    4,1(1,4)
         CLI   1(4),C' '
         BNE   NLNEXT
         MVC   NLINE,NLINE-1
         SR    3,3
         IC    3,0(,4)
         BCTR  3,0
         EX    3,NLMOVE
         LA    3,9(,3)
         LA    2,NLINE
         BAL   11,NPRINT
         B     NLTEXT
NLNEXT   LA    8,6(,8)
         BCT   5,NLMSG
         B     NBACK
NLSUBJ   MVC   NLINE+21(0),0(1)
NLMOVE   MVC   NLINE+8(0),1(4)     With the blank in front
*
*  NSEEN: which messages has the user of this terminal not seen yet?
*     Out:  NTHRESH = those with a higher number than this
*           R8 = the entry of the user, in FILEBUF, or zero
*     A new user has not seen the latest three. The entry has the
*     number of the last one seen, in two bytes after UGUEST.
*     Uses nearly every register. Returns through R11.
*
NSEEN    ST    11,NRET2
         MVC   NTHRESH,NHIGH       At the console nothing is NEW
         SR    8,8
         L     1,VCURTERM
         L     1,0(,1)
         LTR   1,1
         BZR   11
         A     1,VTUSER
         L     2,VNAMEWRK
         MVC   0(8,2),0(1)
         L     1,VUSRFIND
         L     7,VUSERADM
         BALR  10,1
         LA    7,X'A0'             Get our base back
         SLL   7,12
         L     11,NRET2
         LTR   8,8
         BZR   11
         LH    1,10(,8)
         LTR   1,1
         BZ    NSEEN1
         CH    1,NTAB              Numbers that began again?
         BH    NSEEN1
         ST    1,NTHRESH
         BR    11
NSEEN1   LH    1,NTAB+18           The fourth, or zero
         ST    1,NTHRESH
         BR    11
*
*  NLOGON: someone has logged on. Tell them if there is anything new.
*
NLOGON   ST    14,NRET
         CLI   NCNT,0
         BER   14
         BAL   11,NSEEN
         SR    5,5
         IC    5,NCNT
         LA    1,NTAB
         SR    6,6                 R6 = how many are new
NLOGON1  LH    2,0(,1)
         C     2,NTHRESH
         BNH   NLOGON2
         LA    6,1(,6)
         LA    1,6(,1)
         BCT   5,NLOGON1
NLOGON2  LTR   6,6
         BZ    NBACK
         LA    2,NMONE
         LA    3,L'NMONE
         C     6,NTWO
         BL    NLOGON3
         LA    2,NMTEN
         LA    3,L'NMTEN
         C     6,NTENF
         BNL   NLOGON3
         LA    2,NMMANY
         LA    3,L'NMMANY
         LA    6,X'F0'(,6)
         STC   6,8(,2)
NLOGON3  BAL   11,NTELL
         B     NBACK
* ---------------------------------------------------------------------
*  NETWORK, on the console only
*     NETWORK           how things are
*     NETWORK ON, OFF   whether PICO/OS may call the server
*     NETWORK NOW       call it now
* ---------------------------------------------------------------------
NCMD     ST    14,NRET
         L     9,VNET
         LTR   5,5
         BZ    NCSHOW
         C     5,NLONG
         BH    NCHELP
         MVC   NWORD,NBLANKS
         LR    1,5
         BCTR  1,0
         EX    1,NCMOVE
         OC    NWORD,NBLANKS       In capitals
         CLC   NWORD,NWNOW
         BE    NCNOW
         CLC   NWORD,NWON
         BE    NCON
         CLC   NWORD,NWOFF
         BE    NCOFF
         B     NCHELP
NCON     MVI   NON,1
         BAL   10,NSAVE
NCNOW    L     9,VNET
         CLC   NETSID,NZERO
         BE    NCNOLINE
         CLI   NON,1
         BNE   NCSHOW
         CLI   NSTATE,8            Already calling
         BNL   NCCALL
         SR    3,3
         BAL   11,NSTART
NCCALL   LA    2,NMCALL
         LA    3,L'NMCALL
         CLI   NSTATE,16
         BE    NCDEAD
         B     NCSAY
NCOFF    MVI   NON,0
         BAL   10,NSAVE
         L     9,VNET
         CLI   NSTATE,8            Calling now? Then NSTEP must stop it
         BNL   NCOFF1
         MVI   NSTATE,0
         B     NCSHOW
NCOFF1   XC    NDUE,NDUE
NCSHOW   L     9,VNET
         CLC   NETSID,NZERO
         BE    NCNOLINE
         LA    2,NMON
         LA    3,L'NMON
         CLI   NON,1
         BE    NCSHOW1
         LA    2,NMOFF
         LA    3,L'NMOFF
NCSHOW1  BAL   11,NTELL
         CLI   NSTATE,16
         BE    NCDEAD
         LA    2,NMNOTYET
         LA    3,L'NMNOTYET
         CLI   NLAST,0
         BE    NCSAY
         L     1,VWORK
         MVC   0(8,1),NWHEN
         L     1,VFMTTIME
         BALR  11,1                This one uses R7
         LA    7,X'A0'             Get our base back
         SLL   7,12
         L     1,VTYEAR
         MVC   NMLAST+21(20),0(1)
         SR    1,1
         IC    1,NLAST
         BCTR  1,0
         MH    1,NRESLEN
         LA    1,NRESULTS(1)
         MVC   NMLAST+43(L'NRESULTS),0(1)
         LA    2,NMLAST
         LA    3,L'NMLAST
         B     NCSAY
NCDEAD   LA    2,NMDEAD
         LA    3,L'NMDEAD
         B     NCSAY
NCNOLINE LA    2,NMNOLINE
         LA    3,L'NMNOLINE
         B     NCSAY
NCHELP   LA    2,NMUSE
         LA    3,L'NMUSE
NCSAY    BAL   11,NTELL
         B     NBACK
NCMOVE   MVC   NWORD(0),0(4)
*
*  NSAVE: write the settings. Returns through R10.
*
NSAVE    LA    8,NONLINE
         LA    3,3
         CLI   NON,1
         BE    NSAVE1
         LA    8,NOFFLINE
         LA    3,4
NSAVE1   LA    2,NSETFILE
*
*  NWRITE: write a file. R2 = its name, R8 = the lines, R3 = how many
*     bytes. The console does it, whoever is at work.
*     Uses nearly every register. Returns through R10.
*
NWRITE   ST    10,NRET3
         ST    3,NBYTES
         L     1,VFNAME
         MVC   0(44,1),0(2)
         L     1,VCURTERM
         MVC   NHOLD,0(1)
         XC    0(4,1),0(1)
         ST    8,NFROM
         L     1,VOPENLST
         BALR  11,1
         L     1,VFINDFIL
         BALR  11,1
         L     1,VOLDENT
         ST    9,0(,1)
         LTR   9,9
         BNZ   NWRITE1
         L     1,VFINDFRE
         BALR  11,1
         LTR   9,9
         BZ    NWRITE9             The list of files is full
NWRITE1  L     2,VFILEBUF
         L     3,NSIZE
         L     4,NFROM
         L     5,NBYTES
         MVCL  2,4
         L     1,VNEWTYPE
         MVI   0(1),0
         L     1,VPUTFILE
         L     7,NBYTES
         BALR  11,1
         LA    7,X'A0'             Get our base back
         SLL   7,12
NWRITE9  L     1,VCURTERM
         MVC   0(4,1),NHOLD
         L     10,NRET3
         BR    10
*
*  NREAD: read a file. R2 = its name.
*     Out:  R2 = FILEBUF, R3 = how many bytes, or zero
*     Uses R1, R4, R9, R11, R14. Returns through R10.
*
NREAD    ST    10,NRET3
         L     1,VFNAME
         MVC   0(44,1),0(2)
         L     1,VFINDFIL
         BALR  11,1
         SR    3,3
         LTR   9,9
         BZ    NREAD1
         L     1,VLOCFILE
         MVI   0(1),X'06'
         L     1,VFMOVE
         MVI   0(1),X'42'
         ST    9,NHOLD
         L     1,VFILEIO
         BALR  11,1
         L     9,NHOLD
         L     3,52(,9)            FILEBYTS
         L     2,VFILEBUF
NREAD1   L     10,NRET3
         BR    10
*
*  NTELL: print a message, and log it. NPRINT: print a line.
*     In:   R2, R3. Uses R1, R2, R10, R14. Return through R11.
*
NTELL    L     1,VTELL
         BALR  10,1
         BR    11
NPRINT   L     1,VPRINT
         BALR  10,1
         BR    11
* ---------------------------------------------------------------------
*  Constants and work areas
* ---------------------------------------------------------------------
         DS    0D
NKNOCK   DC    X'27',AL3(NBUF),X'20000001'         Call, and no more
NCALLPGM DC    X'2F',AL3(NBUF),X'60000001'         Hang up
         DC    X'27',AL3(NBUF),X'60000001'         Call
         DC    X'01',AL3(NASK),X'6000',AL2(NASKLEN)  Ask
         DC    X'02',AL3(NBUF),X'60000FA0'         Listen
         DC    X'02',AL3(NREST),X'20000100'        Until they hang up
NNOW     DC    XL8'00'
NDUE     DC    XL8'00'
NWHEN    DC    XL8'00'             When the last call ended
NORB     DC    F'0',X'0000FF00',A(NCALLPGM)
ANBUF    DC    A(NBUF)
ANWORK   DC    A(NWORK)
ANCUR    DC    A(NCUR)
ANALIVE  DC    A(NMARKER)
NWLEN    DC    F'0'
NCURLEN  DC    F'0'
NRET     DC    F'0'
NRET2    DC    F'0'
NRET3    DC    F'0'
NHOLD    DC    F'0'
NFROM    DC    F'0'
NBYTES   DC    F'0'
NTHRESH  DC    F'0'
NZERO    DC    F'0'
NTWO     DC    F'2'
NSIX     DC    F'6'
NTENF    DC    F'10'
NLONG DC    F'21'
NSEVENTY DC    F'71'               Seventy, and the blank in front
NEIGHTY  DC    F'80'
NCHAR0   DC    X'000000F0'
NLIMIT   DC    F'4000'
NSIZE    DC    F'32768'
NHOURS   DC    F'10800'            Three hours, in seconds
NMILLION DC    F'1000000'
NHIGH    DC    F'2147483647'
*
*  What we use of the core: a copy of NETVEC, in the same order
*
NVEC     DS    0F
VPRINT   DS    F
VTELL    DS    F                   TELLABS
VLOGADD  DS    F
VOPENLST DS    F
VFINDFIL DS    F
VFINDFRE DS    F
VFILEIO  DS    F
VPUTFILE DS    F
VUSERADM DS    F
VUSRFIND DS    F                   USRFIND2
VUSRKEEP DS    F
VFMTTIME DS    F
VFINDDEV DS    F
VCURTERM DS    F
VTUSER   DS    F                   Where TUSER is in TERM
VFNAME   DS    F
VNAMEWRK DS    F
VOLDENT  DS    F
VNEWTYPE DS    F
VLOCFILE DS    F
VFMOVE   DS    F
VFILEBUF DS    F
VWORK    DS    F
VTYEAR   DS    F
VNET     DS    F
NVECLEN  EQU   *-NVEC
NTAB     DC    30H'0'              For each message: its number, where
NWTAB    DC    30H'0'                it is, and where its date is
NTEN     DC    H'10'
NRESLEN  DC    AL2(L'NRESULTS)
NSTATE   DC    X'00'
NLAST    DC    X'00'               The last call: 0 none, or a line of
NON      DC    X'00'                 NRESULTS
NCNT     DC    X'00'
NWCNT    DC    X'00'
NALIVE   DC    C'THE LINE ANSWERS'
NHALTS   DC    X'00'               How often we have halted it
NFAILS   DC    X'00'               Calls that failed, up to 2
NWORD    DC    CL21' '
NBLANKS  DC    CL21' '
NWNOW    DC    CL21'NOW'
NWON     DC    CL21'ON'
NWOFF    DC    CL21'OFF'
NONLINE  DC    X'02',C'ON'          The two as lines of our file
NOFFLINE DC    X'03',C'OFF'
NNEW     DC    C'NEW'
NHEAD    DC    C'PICO/OS NETWORK MESSAGES'
NTAIL    DC    X'03',C'END'
NMARK    DC    C'MESSAGE '
NTITLE   DC    C'NETWORK MESSAGES'
         DC    C' '                For clearing NLINE
NLINE    DC    CL80' '
NSETFILE DC    CL44'PICO1.NETWORK.TEXT'
NMSGFILE DC    CL44'PICO1.BRODCAST.TEXT'
*
*  The question, in ASCII, as web servers want it:
*  GET http://pnm.ernietech.net/pnm.bsc
*
NASK     DC    X'47455420687474703A2F2F'
         DC    X'706E6D2E65726E6965746563682E6E6574'
         DC    X'2F706E6D2E6273630D0A'
NASKLEN  EQU   *-NASK
*
NMONE    DC    C'PNM001I 1 NETWORK MESSAGE WAITING. TYPE LISTBC'
NMMANY   DC    C'PNM001I n NETWORK MESSAGES WAITING. TYPE LISTBC'
NMTEN    DC    C'PNM001I 10 NETWORK MESSAGES WAITING. TYPE LISTBC'
NMNONE   DC    C'PNM002I THERE ARE NO NETWORK MESSAGES YET'
NMGOT    DC    C'PNM003I NEW NETWORK MESSAGES HAVE COME IN'
NMON     DC    C'PNM004I THE NETWORK IS ON'
NMOFF    DC    C'PNM005I THE NETWORK IS OFF. NETWORK ON TURNS IT ON'
NMNOTYET DC    C'PNM006I IT HAS NOT CALLED SINCE THE LAST IPL'
NMLAST   DC    CL84'PNM007I LAST CALL AT'
NMCALL   DC    C'PNM008I CALLING. NETWORK SHOWS HOW IT WENT'
NMNOLINE DC    C'PNM009E THERE IS NO TELEPHONE LINE, DEVICE 0040'
NMDEAD   DC    C'PNM012W THE LINE HAS NOT ANSWERED YET. TRY EXPLAIN PNM012'
NMUSE    DC    C'PNM010E USE NETWORK, WITH ON, OFF OR NOW'
NRESULTS DC    CL41'IT WORKED'
         DC    CL41'NO ANSWER'
         DC    CL41'THE ANSWER WAS NOT A LIST OF MESSAGES'
NEND     DS    0D
*
*  Areas after the end, which are not in the file
*
NBUF     EQU   NETADM+X'4000'      What came in, as it came
NWORK    EQU   NETADM+X'5000'      The same, as lines
NCUR     EQU   NETADM+X'6000'      The messages that we have
NREST    EQU   NETADM+X'7000'      What came after them: nothing
NMARKER  EQU   NETADM+X'7F00'      NALIVE, once a call got through
*
*  What we share with the core
*
NET      DSECT
NETALARM DS    XL8                 When to call us again, if NETWAKE
NETSID   DS    F                   The telephone line, zero if none
NETSTAT  DS    XL2                 How its work ended
NETWAKE  DS    X
NETDID   DS    X
NETDONE  DS    X                   1 when it has ended
         END   NETADM
