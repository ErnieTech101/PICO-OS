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
         BNE   EXPMSG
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
         LA    2,48(,6)            and if it is 1
         LA    3,46
         BAL   10,PRINT
         LA    6,94(,6)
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
EXPMORE  DC    C'TYPE  EXPLAIN TOPICS  TO SEE WHAT I CAN EXPLAIN'
EXPUSE   DC    C'PCR017E A PSW HAS 16 DIGITS, LIKE 000A0000 0000600D'
*
*  Each entry: the byte, the bit, what to say if it is 0, and if it is 1
*
EXPTAB   DC    AL1(1,X'02')
         DC    CL46'THE STICKY NOTE SAYS:     I AM WORKING'
         DC    CL46'THE STICKY NOTE SAYS:     I AM WAITING'
         DC    AL1(0,X'02')
         DC    CL46'  DEVICES                 MAY NOT INTERRUPT ME'
         DC    CL46'  DEVICES                 MAY INTERRUPT ME'
         DC    AL1(0,X'01')
         DC    CL46'  CLOCK AND OPERATOR KEY  MAY NOT INTERRUPT ME'
         DC    CL46'  CLOCK AND OPERATOR KEY  MAY INTERRUPT ME'
         DC    AL1(1,X'01')
         DC    CL46'  I AM THE SYSTEM         AND MAY DO ANYTHING'
         DC    CL46'  I AM A PROGRAM          AND MAY DO LESS'
NEXPTAB  EQU   (*-EXPTAB)/94
EXPMARK  DC    C'THE BOOKMARK IS AT:       ADDRESS '
EXPADDR  DC    CL9' '
EXPMARKL EQU   *-EXPMARK
EXPBUSY  DC    CL60'ALL TOGETHER: THE MACHINE IS AT WORK AT THAT ADDRESS.'
EXPSLEEP DC    CL60'ALL TOGETHER: IT IS ASLEEP UNTIL SOMETHING HAPPENS. FINE.'
EXPOTHER DC    CL60'THE ADDRESS IS NOT A HALT CODE OF PICO/OS.'
EXPHALT  DC    C'ALL TOGETHER: IT HAS HALTED. THE ADDRESS IS JUST A CODE:'
