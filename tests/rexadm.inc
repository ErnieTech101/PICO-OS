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
         LA    1,SUBSAVE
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
         LA    1,SUBSAVE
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
SUBSAVE  DC    320X'00'            4 programs: registers, PSW, LASTID
