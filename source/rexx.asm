         TITLE 'REXX - A SMALL REXX FOR PICO/OS'
* ---------------------------------------------------------------------
*  Try:  REXX HELLO
*
*  This is an ordinary program. It reads a REXX program, which is a
*  file of text, and does what it says. It works in three rounds:
*
*    1  CLEAN    takes out the comments
*    2  SPLIT    cuts the text into clauses, usually one for each line,
*                and LINKUP notes where IF, DO and SELECT lead to
*    3  RUN      does the clauses, one after the other
*
*  Registers
*    R12, R11, R10   where this program is (12 KB)
*    R13             a stack, for routines that call themselves
*    R8, R9          the character we have come to, and the end of the
*                    clause
*    R2 to R7        belong to the routine. ENTER saves them.
*    R0, R1, R14, R15   anyone may change these
*
*  Values are texts, even numbers, as REXX wants. A list called VALUES
*  has the address and length of each one that is waiting to be used.
* ---------------------------------------------------------------------
REXX     START X'20000'
         DC    CL8'PROGRAM1'
         DC    A(FINISH-REXX)
         DC    A(BEGIN-REXX)
*
SOURCE   EQU   X'24000'            The text of the program, 16 KB
CLAUSES  EQU   X'28000'            The list of clauses, 10 KB
TEMP     EQU   X'2A800'            Texts for just one clause, 6 KB
TEMPEND  EQU   X'2C000'
STACK    EQU   X'2C000'            4 KB
STACKEND EQU   X'2CF00'
HEAP     EQU   X'2D000'            Variables, 11 KB
HEAPEND  EQU   X'2FF00'
VALUES   EQU   X'23000'            Values: room for 64
VALEND   EQU   VALUES+512
CALLS    EQU   VALEND              Calls: room for 20
CALLSEND EQU   CALLS+160
NESTS    EQU   CALLSEND            IF, DO and SELECT: room for 20
NESTSEND EQU   NESTS+240
LOOPS    EQU   NESTSEND+16         Loops: room for 20
LOOPSEND EQU   LOOPS+960
*
BEGIN    DS    0H
         LR    12,15
         LA    11,4095(,12)
         LA    11,1(,11)
         LA    10,4095(,11)
         LA    10,1(,10)
         USING BEGIN,12
         USING BEGIN+4096,11
         USING BEGIN+8192,10
         L     13,ASTACK
         STCK  SEED
*
*  The first word that was typed is the name. The rest is for ARG.
*
         LR    8,1
         LR    9,1
         AR    9,0
         BAL   14,SKIPB
         CR    8,9
         BL    BEGIN1
         LA    2,EUSE
         B     ERRUSE
BEGIN1   L     2,ASOURCE
         MVC   0(80,2),BLANKS
BEGIN2   MVC   0(1,2),0(8)
         LA    2,1(,2)
         LA    8,1(,8)
         CR    8,9
         BNL   BEGIN3
         CLI   0(8),C' '
         BNE   BEGIN2
BEGIN3   BAL   14,SKIPB
         ST    8,ARGTEXT
         ST    9,ARGEND
         L     1,ASOURCE
         L     0,SRCSIZE
         SVC   7                   PICO/OS reads the file for us
         LR    4,0                 R4 = its length
* ---------------------------------------------------------------------
*  CLEAN: take out the comments. A line ends with X'15' from now on. If
*  its last character is a comma, the clause goes on in the next line,
*  and it ends with X'25', which counts as a blank.
* ---------------------------------------------------------------------
         L     2,ASOURCE           R2 = where we read
         LR    3,2                 R3 = where we write
         AR    4,2                 R4 = the end
         SR    6,6                 R6 = how many comments we are in
         MVI   QUOTE,0             The quote we are in
         LA    0,1
         STH   0,LINE
CLNLINE  CR    2,4
         BNL   CLNDONE
         SR    5,5
         IC    5,0(,2)
         LA    2,1(,2)
         AR    5,2                 R5 = the end of this line
CLNCHAR  CR    2,5
         BNL   CLNEOL
         LTR   6,6
         BZ    CLNTEXT
         LA    1,1(,2)
         CR    1,5                 The last character of the line
         BNL   CLNSKIP
         CLC   0(2,2),COMEND       In a comment
         BE    CLNOUT
         CLC   0(2,2),COMBEG
         BNE   CLNSKIP
         LA    6,1(,6)             One inside the other
         LA    2,2(,2)
         B     CLNCHAR
CLNSKIP  LA    2,1(,2)
         B     CLNCHAR
CLNOUT   BCTR  6,0
         LA    2,2(,2)
         B     CLNCHAR
CLNTEXT  CLI   QUOTE,0
         BE    CLNPLAIN
         MVC   0(1,3),0(2)
         CLC   0(1,2),QUOTE
         BNE   CLNNEXT
         MVI   QUOTE,0
         B     CLNNEXT
CLNPLAIN LA    1,1(,2)
         CR    1,5
         BNL   CLNPLN2
         CLC   0(2,2),COMBEG
         BNE   CLNPLN2
         MVC   COMLINE,LINE
         LA    6,1
         LA    2,2(,2)
         MVI   0(3),C' '
         LA    3,1(,3)
         B     CLNCHAR
CLNPLN2  MVC   0(1,3),0(2)
         CLI   0(3),C' '
         BNL   CLNPLN3
         MVI   0(3),C' '           Tabs and such
CLNPLN3  CLI   0(3),C''''
         BE    CLNQUOTE
         CLI   0(3),C'"'
         BNE   CLNNEXT
CLNQUOTE MVC   QUOTE,0(3)
CLNNEXT  LA    2,1(,2)
         LA    3,1(,3)
         B     CLNCHAR
CLNEOL   CLI   QUOTE,0
         BE    CLNEOL1
         LA    2,EQUOTE
         B     ERRLINE
CLNEOL1  LH    1,LINE
         LA    1,1(,1)
         STH   1,LINE
         MVI   0(3),X'15'
         LTR   6,6
         BNZ   CLNEOL4
         LR    1,3                 Is there a comma at the end?
CLNEOL2  C     1,ASOURCE
         BNH   CLNEOL5
         BCTR  1,0
         CLI   0(1),C' '
         BE    CLNEOL2
         CLI   0(1),C','
         BNE   CLNEOL5
         MVI   0(1),C' '
CLNEOL4  MVI   0(3),X'25'
CLNEOL5  LA    3,1(,3)
         B     CLNLINE
CLNDONE  LTR   6,6
         BZ    SPLIT
         MVC   LINE,COMLINE
         LA    2,ECOMMENT
         B     ERRLINE
* ---------------------------------------------------------------------
*  SPLIT: make the list of clauses. R7 = the next entry.
* ---------------------------------------------------------------------
SPLIT    L     8,ASOURCE
         LR    9,3
         L     7,ACLAUSES
         USING CLAUSE,7
         LA    0,1
         STH   0,LINE
SPLSTART CR    8,9                 Look for the start of a clause
         BNL   SPLDONE
         CLI   0(8),C' '
         BE    SPLSKIP
         CLI   0(8),C';'
         BE    SPLSKIP
         CLI   0(8),X'15'
         BE    SPLNEWL
         CLI   0(8),X'25'
         BNE   SPLNEW
SPLNEWL  LH    1,LINE
         LA    1,1(,1)
         STH   1,LINE
SPLSKIP  LA    8,1(,8)
         B     SPLSTART
SPLNEW   C     7,CLAUSMAX
         BL    SPLNEW1
         LA    2,ELONG
         B     ERRLINE
SPLNEW1  XC    0(CLAUSELN,7),0(7)
         ST    8,CTEXT
         MVC   CLINE,LINE
         MVI   CTYPE,TCOMMAND
         BAL   14,ISSYMBOL
         BZ    SPLSCAN
         BAL   14,GETWORD
         LR    2,8                 What follows the first word?
         BAL   14,SKIPB
         CLI   0(8),C'='
         BNE   SPLNOTA
         CLI   1(8),C'='
         BE    SPLSCAN0
         MVI   CTYPE,TASSIGN
         B     SPLSCAN0
SPLNOTA  CLI   0(8),C':'
         BNE   SPLKEYW
         MVI   CTYPE,TLABEL
         LA    8,1(,8)
         B     SPLEND2
SPLKEYW  LA    1,KEYWORDS
SPLKEY1  CLC   NAME(9),0(1)
         BE    SPLKEY2
         LA    1,10(,1)
         CLI   0(1),0
         BNE   SPLKEY1
         B     SPLSCAN0
SPLKEY2  MVC   CTYPE,9(1)
         CLI   CTYPE,TOTHERW       THEN, ELSE and OTHERWISE are
         BL    SPLSCAN0              clauses of their own
         LR    8,2
         B     SPLEND2
SPLSCAN0 LR    8,2
*
*  Go to the end of the clause. If it is IF or WHEN, THEN ends it too.
*
SPLSCAN  CR    8,9
         BNL   SPLEND
         CLI   0(8),X'15'
         BE    SPLEND
         CLI   0(8),C';'
         BE    SPLEND
         CLI   0(8),X'25'
         BNE   SPLSCAN1
         LH    1,LINE
         LA    1,1(,1)
         STH   1,LINE
         B     SPLSCAN3
SPLSCAN1 CLI   0(8),C''''
         BE    SPLQUOTE
         CLI   0(8),C'"'
         BE    SPLQUOTE
         BAL   14,ISSYMBOL
         BZ    SPLSCAN3
         LR    2,8
         BAL   14,GETWORD
         CLI   CTYPE,TIF
         BE    SPLSCAN2
         CLI   CTYPE,TWHEN
         BNE   SPLSCAN
SPLSCAN2 CLC   NAME(9),WTHEN
         BNE   SPLSCAN
         LR    8,2
         B     SPLEND2
SPLQUOTE MVC   QUOTE,0(8)
SPLQUOT1 LA    8,1(,8)
         CLC   0(1,8),QUOTE
         BNE   SPLQUOT1
SPLSCAN3 LA    8,1(,8)
         B     SPLSCAN
SPLEND   LR    2,8
SPLEND2  L     1,CTEXT             R2 = the end, without blanks
SPLEND3  BCTR  2,0
         CR    2,1
         BL    SPLEND4
         CLI   0(2),C' '
         BE    SPLEND3
         CLI   0(2),X'25'
         BE    SPLEND3
SPLEND4  LA    2,1(,2)
         SR    2,1
         STH   2,CLEN
         LA    7,CLAUSELN(,7)
         B     SPLSTART
SPLDONE  ST    7,CLAUSEND
* ---------------------------------------------------------------------
*  LINKUP: work out where IF, ELSE, DO, SELECT, WHEN and END lead to.
*  R6 = the top of a list of what is still open: NTYPE is 1 for an IF
*  that waits for its THEN part to end, 2 for an ELSE that waits for
*  its end, 3 for a DO and 4 for a SELECT.
* ---------------------------------------------------------------------
         L     6,ANESTS
         USING NEST,6
         MVI   NTYPE,0             The bottom
         L     7,ACLAUSES
LNKNEXT  C     7,CLAUSEND
         BNL   LNKDONE
         ST    7,CURRENT           In case of an error
         SR    1,1
         IC    1,CTYPE
         LA    3,CLAUSELN(,7)      R3 = the one after it
         CLI   CTYPE,TIF
         BE    LNKIF
         CLI   CTYPE,TTHEN
         BE    LNKTHEN
         CLI   CTYPE,TELSE
         BE    LNKELSE
         CLI   CTYPE,TDO
         BE    LNKDO
         CLI   CTYPE,TSELECT
         BE    LNKSEL
         CLI   CTYPE,TWHEN
         BE    LNKWHEN
         CLI   CTYPE,TOTHERW
         BE    LNKOTHER
         CLI   CTYPE,TEND
         BE    LNKEND
         CLI   CTYPE,TLABEL
         BE    LNKGO               A label is not a statement
LNKSTMT  CLI   NTYPE,1             A statement ends before R3. What was
         BL    LNKGO                 waiting for that?
         BE    LNKTRUE
         CLI   NTYPE,2
         BNE   LNKGO
         L     1,NCLAUSE           An ELSE: its end is here
         ST    3,CLINK-CLAUSE(,1)
         S     6,NESTSIZE          Then the whole IF is a statement
         B     LNKSTMT
LNKTRUE  L     1,NCLAUSE           An IF: is there an ELSE?
         ST    3,CLINK-CLAUSE(,1)
         C     3,CLAUSEND
         BNL   LNKTRUE2
         CLI   CTYPE-CLAUSE(3),TELSE
         BE    LNKTRUE3
LNKTRUE2 S     6,NESTSIZE
         B     LNKSTMT
LNKTRUE3 LA    0,CLAUSELN(,3)      Go just past it if the IF is false
         ST    0,CLINK-CLAUSE(,1)
         MVI   NTYPE,2
         ST    3,NCLAUSE
         B     LNKGO
LNKGO    LR    7,3
         B     LNKNEXT
LNKIF    BAL   14,LNKNEED
         LA    1,1
LNKPUSH  LA    6,NESTLEN(,6)
         L     0,ANESTSND
         CR    6,0
         BNL   LNKDEEP
         STC   1,NTYPE
         ST    7,NCLAUSE
         XC    NWHEN,NWHEN
         B     LNKGO
LNKDEEP  LA    2,EDEEP
         B     ERROR
LNKNEED  LA    2,ETHEN             The next clause must be THEN
         C     3,CLAUSEND
         BNL   ERROR
         CLI   CTYPE-CLAUSE(3),TTHEN
         BNE   ERROR
         LA    3,CLAUSELN(,3)
         BR    14
LNKTHEN  LA    2,ENOIF
         B     ERROR
LNKELSE  CLI   NTYPE,2
         BNE   LNKTHEN
         C     7,NCLAUSE
         BNE   LNKTHEN
         B     LNKGO
LNKDO    LA    1,3
         B     LNKPUSH
LNKSEL   LA    1,4
         B     LNKPUSH
LNKWHEN  BAL   14,LNKNEED
LNKOTHER LA    2,EWHEN
         CLI   NTYPE,4
         BNE   ERROR
         L     1,NWHEN             The one before leads here
         LTR   1,1
         BZ    LNKWHEN2
         ST    7,CLINK-CLAUSE(,1)
LNKWHEN2 ST    7,NWHEN
         B     LNKGO
LNKEND   LA    2,ENODO
         CLI   NTYPE,3
         BL    ERROR
         L     1,NCLAUSE
         ST    7,CLINK-CLAUSE(,1)
         ST    1,CLINK
         L     1,NWHEN
         LTR   1,1
         BZ    LNKEND2
         ST    7,CLINK-CLAUSE(,1)
LNKEND2  S     6,NESTSIZE
         B     LNKSTMT
LNKDONE  CLI   NTYPE,0
         BE    LNKDONE2
         MVC   CURRENT,NCLAUSE
         LA    2,EHALF
         CLI   NTYPE,3
         BL    ERROR
         LA    2,ENOEND
         B     ERROR
LNKDONE2 DS    0H
         DROP  6,7
* ---------------------------------------------------------------------
*  RUN: do the clauses. R2 = the clause.
* ---------------------------------------------------------------------
         L     0,ALOOPS0           No loops yet
         ST    0,LOOPTOP
         L     0,ACALLS
         ST    0,CALLTOP
         L     2,ACLAUSES
         USING CLAUSE,2
RUN      C     2,CLAUSEND
         BNL   STOP                The end of the program
         ST    2,CURRENT
         LA    0,CLAUSELN(,2)
         ST    0,NEXT
         L     13,ASTACK
         MVC   TEMPNOW,ATEMP
         L     0,AVALUES
         ST    0,VALTOP
         MVI   INDO,0
         L     8,CTEXT
         LH    9,CLEN
         AR    9,8
         CLI   TRACING,0
         BE    RUN2
         BAL   14,SHOWCL
RUN2     SR    3,3
         IC    3,CTYPE
         CLI   CTYPE,TASSIGN
         BNH   RUN3
         BAL   14,GETWORD          Step over the keyword
RUN3     SLL   3,2
         L     15,JUMPS(3)
         BR    15
*
NEXTCL   BAL   14,SKIPB            Is there something left over?
         CR    8,9
         BL    LEFTOVER
NEXTCL2  L     2,NEXT
         B     RUN
LEFTOVER LA    2,EEXTRA
         B     ERROR
STOP     SR    15,15
STOP2    SVC   0
*
*  A command for PICO/OS. RC = its return code.
*
XCOMMAND BAL   14,FULLEXPR
         BAL   14,POPV
         LTR   0,0
         BZ    NEXTCL2
         LA    2,EMAX80
         C     0,F80
         BH    ERROR
         SVC   6
         LR    1,15
         BAL   14,PUSHINT
         MVC   NAME(9),WRC
         LA    0,2
         STH   0,NAMELEN
         BAL   14,SETVAR
         B     NEXTCL2
*
*  name = expression
*
XASSIGN  BAL   14,GETWORD
         LA    2,ENAME
         CLI   NAME,C'0'           It cannot begin with a digit
         BNL   ERROR
         CLI   NAME,C'.'
         BE    ERROR
         MVC   HOLDNAME(NAMESIZE),NAME
         BAL   14,SKIPB
         LA    8,1(,8)
         BAL   14,FULLEXPR
         MVC   NAME(NAMESIZE),HOLDNAME
         BAL   14,SETVAR
         B     NEXTCL2
*
*  SAY and PRINT
*
XSAY     MVI   PAPER,0
         B     XSAY1
XPRINT   MVI   PAPER,1
XSAY1    BAL   14,SKIPB
         LA    1,BLANKS
         LA    0,1
         CR    8,9
         BNL   XSAY2
         BAL   14,FULLEXPR
         BAL   14,POPV
XSAY2    LR    3,1                 R3 = the text, R4 = what is left
         LR    4,0
         LTR   4,4
         BNZ   XSAY3
         LA    3,BLANKS
         LA    4,1
XSAY3    LR    0,4
         C     0,F130              A line has at most 130
         BNH   XSAY4
         L     0,F130
XSAY4    LR    1,3
         AR    3,0
         SR    4,0
         CLI   PAPER,0
         BNE   XSAY5
         SVC   1
         B     XSAY6
XSAY5    SVC   8
         LTR   15,15               PICO/OS has said why
         BNZ   ERREXIT
XSAY6    LTR   4,4
         BP    XSAY3
         B     NEXTCL2
*
*  PULL a b, ARG a b, PARSE PULL, PARSE ARG and PARSE VAR name
*
XPULL    MVI   UPPER,1
XPULL1   LA    1,LINEIN
         SVC   2
         LA    1,LINEIN
         B     TEMPLATE
XARG     MVI   UPPER,1
XARG1    L     1,ARGTEXT
         L     0,ARGEND
         SR    0,1
         B     TEMPLATE
XPARSE   MVI   UPPER,0
XPARSE1  BAL   14,SKIPB
         LA    2,EPARSE
         BAL   14,ISSYMBOL
         BZ    ERROR
         BAL   14,GETWORD
         CLC   NAME(9),WPULL
         BE    XPULL1
         CLC   NAME(9),WARG
         BE    XARG1
         CLC   NAME(9),WUPPER
         BNE   XPARSE2
         MVI   UPPER,1
         B     XPARSE1
XPARSE2  CLC   NAME(9),WVAR
         BNE   ERROR
         BAL   14,SKIPB
         BAL   14,ISSYMBOL
         BZ    ERROR
         BAL   14,GETWORD
         BAL   14,GETVAR
         BAL   14,POPV
*
*  Give the words of the text at R1 (R0 = its length) to the variables
*  that are named next. The last one gets all that is left.
*
TEMPLATE LR    3,1
         LR    4,0
         BAL   14,ALLOC            Work on a copy
         LR    2,1
         LR    5,1
         LR    1,3
         LR    0,4
         BAL   14,COPY
         LR    3,5
         AR    4,3                 R3 = the next character, R4 = end
         CLI   UPPER,0
         BE    TMPL1
         LR    1,3
         LR    0,4
         BAL   14,CAPITALS
TMPL1    BAL   14,SKIPB
         CR    8,9
         BNL   NEXTCL2             No more variables
         LA    2,ENAME
         BAL   14,ISSYMBOL
         BZ    ERROR
         BAL   14,GETWORD
         BAL   14,SKIPB
         CR    8,9
         BNL   TMPL5
TMPL2    CR    3,4                 Step over blanks in the text
         BNL   TMPL3
         CLI   0(3),C' '
         BNE   TMPL3
         LA    3,1(,3)
         B     TMPL2
TMPL3    LR    5,3                 R5 = where this one starts
TMPL4    CR    3,4                 Take a word
         BNL   TMPL6
         CLI   0(3),C' '
         BE    TMPL6
         LA    3,1(,3)
         B     TMPL4
TMPL5    LR    5,3                 The last one: take it all, with any
         LR    3,4                   blanks in it
TMPL6    LR    1,5
         LR    0,3
         SR    0,5
         CR    3,4                 Step over the blank that ended it
         BNL   *+8
         LA    3,1(,3)
         CLC   NAMELEN,H1
         BNE   TMPL7
         CLI   NAME,C'.'           A period throws the word away
         BE    TMPL1
TMPL7    BAL   14,PUSHV
         BAL   14,SETVAR
         B     TMPL1
*
*  IF and WHEN. If it is not true, go where CLINK says.
*
XIF      BAL   14,TRUTH
         BNZ   NEXTCL2
GOLINK   L     2,CURRENT
         L     2,CLINK
         B     RUN
XELSE    EQU   GOLINK              We come here after the THEN part
XWHEN    L     3,LOOPTOP
         USING LOOP,3
         CLI   LDONE,0             Has another WHEN been true?
         BNE   XWHEN2
         BAL   14,TRUTH
         BZ    GOLINK
         MVI   LDONE,1
         B     NEXTCL2
XOTHER   L     3,LOOPTOP
         CLI   LDONE,0
         BE    NEXTCL2
XWHEN2   L     2,LCLAUSE           Yes, so go to the END
         L     2,CLINK
         B     RUN
XSELECT  LA    1,2
         BAL   14,NEWLOOP
         B     NEXTCL
XTHEN    EQU   NEXTCL
XNOP     EQU   NEXTCL
XLABEL   EQU   NEXTCL2
*
*  DO. R3 = its entry in LOOPS.
*
XDO      LA    1,0
         BAL   14,NEWLOOP
         BAL   14,SKIPB
         CR    8,9
         BNL   NEXTCL2             Just DO: once
         MVI   LTYPE,1
         ST    9,LCONDEND
         MVI   INDO,1
         LR    4,8
         BAL   14,ISSYMBOL
         BZ    XDOCOUNT
         BAL   14,GETWORD
         BAL   14,SKIPB
         CLC   NAME(9),WFOREVER
         BE    XDOOPT
         CLC   NAME(9),WWHILE
         BE    XDOBACK
         CLC   NAME(9),WUNTIL
         BE    XDOBACK
         CLI   0(8),C'='
         BE    XDOVAR
XDOCOUNT LR    8,4                 DO and a number
         BAL   14,EXPR1
         BAL   14,POPINT
         LTR   1,1
         BNM   XDOCNT1
         SR    1,1
XDOCNT1  ST    1,LCOUNT
         B     XDOOPT
XDOBACK  LR    8,4
         B     XDOOPT
XDOVAR   CR    8,9                 DO name = start
         BNL   XDOCOUNT
         LA    8,1(,8)
         MVC   HOLDNAME(NAMESIZE),NAME
         BAL   14,EXPR1
         LA    2,NUMA
         BAL   14,POPNUM
         BAL   14,PUSHNUMA
         MVC   NAME(NAMESIZE),HOLDNAME
         BAL   14,SETVAR
         ST    1,LVAR
         MVC   LBY,NUMONE
XDOOPT   BAL   14,SKIPB            TO, BY, WHILE and UNTIL
         CR    8,9
         BNL   XDOGO
         LA    2,EEXTRA
         BAL   14,ISSYMBOL
         BZ    ERROR
         BAL   14,GETWORD
         CLC   NAME(9),WTO
         BNE   XDOOPT2
         MVI   LHASTO,1
         BAL   14,EXPR1
         LA    2,LTO
         BAL   14,POPNUM
         B     XDOOPT
XDOOPT2  CLC   NAME(9),WBY
         BNE   XDOOPT3
         BAL   14,EXPR1
         LA    2,LBY
         BAL   14,POPNUM
         B     XDOOPT
XDOOPT3  LA    0,0
         CLC   NAME(9),WWHILE
         BE    XDOCOND
         LA    0,1
         CLC   NAME(9),WUNTIL
         BE    XDOCOND
         LA    2,EEXTRA
         B     ERROR
XDOCOND  STC   0,LUNTIL
         ST    8,LCOND
XDOGO    MVI   INDO,0
*
*  Is there another round? R3 = the loop
*
ROUND    L     1,LCOUNT
         LTR   1,1
         BM    ROUND1              There is no count
         BZ    LOOPOVER
         BCTR  1,0
         ST    1,LCOUNT
ROUND1   CLI   LHASTO,0
         BE    ROUND2
         BAL   14,LOOPVAR
         MVC   NUMB,LTO
         BAL   14,COMPARE
         CP    LBY(8),PZERO        Counting down?
         BL    ROUND1A
         C     15,F0
         BH    LOOPOVER
         B     ROUND2
ROUND1A  C     15,F0
         BL    LOOPOVER
ROUND2   L     8,LCOND
         LTR   8,8
         BZ    ROUND3
         CLI   LUNTIL,0
         BNE   ROUND3
         L     9,LCONDEND
         BAL   14,TRUTH
         BZ    LOOPOVER
ROUND3   L     2,LCLAUSE
         LA    2,CLAUSELN(,2)
         B     RUN
LOOPOVER L     2,LCLAUSE           Go on after the END
         L     2,CLINK
         LA    2,CLAUSELN(,2)
LOOPPOP  L     0,LOOPTOP
         S     0,LOOPSIZE
         ST    0,LOOPTOP
         B     RUN
*
*  END
*
XEND     L     3,LOOPTOP           A name may follow, and we ignore it
         CLI   LTYPE,1
         BE    XEND1
         L     2,NEXT
         B     LOOPPOP
XEND1    CLI   TRACING,0           Show the DO again, too
         BE    XEND1A
         L     2,LCLAUSE
         BAL   14,SHOWCL
XEND1A   L     8,LCOND
         LTR   8,8
         BZ    XEND2
         CLI   LUNTIL,1
         BNE   XEND2
         L     9,LCONDEND
         BAL   14,TRUTH
         BNZ   LOOPOVER
XEND2    L     1,LVAR
         LTR   1,1
         BZ    ROUND
         BAL   14,LOOPVAR
         MVC   NUMB,LBY
         BAL   14,ADDNUM
         BAL   14,PUSHNUM
         L     1,LVAR
         BAL   14,STORE
         B     ROUND
*
*  LOOPVAR: NUMA = the variable of the loop at R3
*
LOOPVAR  ST    14,LOOPRET
         L     1,LVAR
         LH    0,VLEN-VAR(,1)
         L     1,VTEXT-VAR(,1)
         BAL   14,PUSHV
         LA    2,NUMA
         BAL   14,POPNUM
         L     14,LOOPRET
         BR    14
*
*  LEAVE and ITERATE: look for the innermost real loop
*
XLEAVE   BAL   14,FINDLOOP
         B     LOOPOVER
XITERATE BAL   14,FINDLOOP
         B     XEND1
FINDLOOP L     3,LOOPTOP
         L     0,ALOOPS
FINDLP1  CR    3,0
         BL    FINDLP3
         CLI   LTYPE,1
         BE    FINDLP2
         S     3,LOOPSIZE
         B     FINDLP1
FINDLP2  ST    3,LOOPTOP
         BR    14
FINDLP3  LA    2,ELEAVE
         B     ERROR
*
*  NEWLOOP: R3 = a new entry in LOOPS. R1 = 0 DO, 2 SELECT
*
NEWLOOP  L     3,LOOPTOP
         A     3,LOOPSIZE
         L     0,ALOOPSND
         LA    2,EDEEP
         CR    3,0
         BNL   ERROR
         ST    3,LOOPTOP
         XC    0(LOOPLEN,3),0(3)
         STC   1,LTYPE
         MVC   LCLAUSE,CURRENT
         MVC   LCOUNT,FMINUS1
         BR    14
         DROP  3
*
*  CALL label, RETURN and EXIT
*
XCALL    BAL   14,SKIPB
         LA    2,ELABEL
         BAL   14,ISSYMBOL
         BZ    ERROR
         BAL   14,GETWORD
         BAL   14,SKIPB
         CR    8,9
         BL    LEFTOVER
         MVC   HOLDNAME(NAMESIZE),NAME
         L     2,ACLAUSES
XCALL1   C     2,CLAUSEND
         BNL   XCALL3
         CLI   CTYPE,TLABEL
         BNE   XCALL2
         L     8,CTEXT
         LH    9,CLEN
         AR    9,8
         BAL   14,GETWORD
         CLC   NAME(NAMESIZE),HOLDNAME
         BE    XCALL4
XCALL2   LA    2,CLAUSELN(,2)
         B     XCALL1
XCALL3   LA    2,ELABEL
         B     ERROR
XCALL4   L     1,CALLTOP
         L     0,ACALLSND
         CR    1,0
         BNL   XCALL5
         MVC   0(4,1),NEXT
         MVC   4(4,1),LOOPTOP
         LA    1,8(,1)
         ST    1,CALLTOP
         B     RUN
XCALL5   LA    2,EDEEP
         B     ERROR
XRETURN  L     1,CALLTOP
         L     0,ACALLS
         CR    1,0                 Without a CALL it means EXIT
         BE    XEXIT
         S     1,F8
         ST    1,CALLTOP
         MVC   LOOPTOP,4(1)
         MVC   NEXT,0(1)
         B     NEXTCL
XEXIT    BAL   14,SKIPB
         CR    8,9
         BNL   STOP
         BAL   14,FULLEXPR
         BAL   14,POPINT
         LR    15,1
         B     STOP2
XTRACE   BAL   14,SKIPB
         MVI   TRACING,0
         CR    8,9
         BNL   NEXTCL2
         BAL   14,GETWORD
         CLC   NAME(9),WOFF
         BE    NEXTCL
         MVI   TRACING,1
         CLC   NAME(9),WON
         BE    NEXTCL
         B     LEFTOVER
         DROP  2
*
*  SHOWCL: show the clause at R2, with the number of its line
*
SHOWCL   ST    14,SHOWRET
         LH    1,CLINE-CLAUSE(,2)
         CVD   1,PACKED
         MVC   SHOWNUM,PATTERN
         ED    SHOWNUM,PACKED+6
         MVC   SHOWTEXT,BLANKS
         LH    1,CLEN-CLAUSE(,2)
         LA    0,L'SHOWTEXT
         CR    1,0
         BNH   *+6
         LR    1,0
         LTR   1,1
         BZ    SHOWCL3
         L     15,CTEXT-CLAUSE(,2)
         BCTR  1,0
         EX    1,SHOWMOVE
         LA    1,1(,1)
         LA    15,SHOWTEXT         A continued line has X'25' in it
         LR    0,1
SHOWCL2  CLI   0(15),X'25'
         BNE   *+8
         MVI   0(15),C' '
         LA    15,1(,15)
         BCT   0,SHOWCL2
SHOWCL3  LA    0,SHOWTEXT-SHOWLINE
         AR    0,1
         LA    1,SHOWLINE
         SVC   1
         L     14,SHOWRET
         BR    14
SHOWMOVE MVC   SHOWTEXT(0),0(15)
* ---------------------------------------------------------------------
*  Errors. R2 = the message: its length less one, then the text.
* ---------------------------------------------------------------------
ERROR    L     1,CURRENT
         MVC   LINE,CLINE-CLAUSE(1)
         MVI   ERRSHOW,1
         B     ERRLINE1
ERRLINE  MVI   ERRSHOW,0
ERRLINE1 L     13,ASTACK
         LH    1,LINE
         CVD   1,PACKED
         MVC   ERRNUM,PATTERN
         ED    ERRNUM,PACKED+6
         MVC   ERRID,1(2)          The number, like PRX017E
         MVC   ERRTEXT,BLANKS
         SR    1,1
         IC    1,0(,2)
         S     1,F7
         EX    1,ERRMOVE
         LA    0,ERRTEXT-ERRID+1
         AR    0,1
         LA    1,ERRID
         SVC   9
         CLI   ERRSHOW,0
         BE    ERREXIT
         L     2,CURRENT           Show the clause as well
         BAL   14,SHOWCL
ERREXIT  LA    15,8
         SVC   0
ERRUSE   SR    0,0                 For EUSE, there is no line
         IC    0,0(,2)
         LA    1,1(,2)
         A     0,F1
         SVC   9
         B     ERREXIT
ERRMOVE  MVC   ERRTEXT(0),8(2)
* ---------------------------------------------------------------------
*  ENTER and LEAVE: for routines that may call themselves. ENTER saves
*  R2 to R7 and R14 on the stack.
* ---------------------------------------------------------------------
ENTER    STM   2,7,0(13)
         ST    14,24(,13)
         LA    13,28(,13)
         C     13,STACKMAX
         BLR   1
         LA    2,EDEEP
         B     ERROR
LEAVE    S     13,F28
         LM    2,7,0(13)
         L     14,24(,13)
         BR    14
* ---------------------------------------------------------------------
*  Small routines for reading a clause
* ---------------------------------------------------------------------
*  SKIPB: step over blanks. BLANKF = 1 if there were any.
*
SKIPB    MVI   BLANKF,0
SKIPB1   CR    8,9
         BNLR  14
         CLI   0(8),C' '
         BE    SKIPB2
         CLI   0(8),X'25'
         BNER  14
SKIPB2   MVI   BLANKF,1
         LA    8,1(,8)
         B     SKIPB1
*
*  ISSYMBOL: can the character at R8 be part of a name or a number?
*     Out:  condition code: zero if not
*
ISSYMBOL SR    1,1
         CR    8,9
         BNL   ISSYM1
         IC    1,0(,8)
         IC    1,SYMBOLS(1)
         N     1,F255
ISSYM1   LTR   1,1
         BR    14
*
*  CAPITALS: make the text from R1 up to R0 capitals
*
CAPITALS CR    1,0
         BNLR  14
         SR    15,15
         IC    15,0(,1)
         LA    15,SYMBOLS(15)
         CLI   0(15),0
         BE    *+8
         OI    0(1),X'40'
         LA    1,1(,1)
         B     CAPITALS
*
*  GETWORD: take the name or number at R8. NAME = it, in capitals, and
*  NAMELEN = its length.
*
GETWORD  ST    14,WORDRET
         MVC   NAME,BLANKS
         LA    15,NAME
GETWORD1 BAL   14,ISSYMBOL
         BZ    GETWORD2
         MVC   0(1,15),0(8)
         OI    0(15),X'40'
         LA    15,1(,15)
         LA    8,1(,8)
         LA    0,NAME+L'NAME-1
         CR    15,0
         BL    GETWORD1
         LA    2,ELONGNAM
         B     ERRLINE0
GETWORD2 LA    0,NAME
         SR    15,0
         STH   15,NAMELEN
         L     14,WORDRET
         BR    14
ERRLINE0 L     1,CURRENT           Are we running already?
         LTR   1,1
         BZ    ERRLINE
         B     ERROR
* ---------------------------------------------------------------------
*  Values and memory
* ---------------------------------------------------------------------
*  PUSHV: add the text at R1, R0 = its length, to VALUES
*  POPV:  take the last one off again
*
PUSHV    L     15,VALTOP
         ST    1,0(,15)
         ST    0,4(,15)
         LA    15,8(,15)
         ST    15,VALTOP
         C     15,VALMAX
         BLR   14
         LA    2,EDEEP
         B     ERROR
POPV     L     15,VALTOP
         S     15,F8
         ST    15,VALTOP
         L     1,0(,15)
         L     0,4(,15)
         BR    14
*
*  ALLOC: R1 = room for a text of R0 characters, for this clause only
*  HEAPGET: the same, for good
*
ALLOC    L     1,TEMPNOW
         LR    15,1
         AR    15,0
         C     15,TEMPMAX
         BH    NOROOM
         ST    15,TEMPNOW
         BR    14
HEAPGET  L     1,HEAPNOW
         LA    15,3(,1)
         AR    15,0
         N     15,FOURS
         C     15,HEAPMAX
         BH    NOROOM
         ST    15,HEAPNOW
         BR    14
NOROOM   LA    2,EROOM
         B     ERROR
*
*  COPY: copy R0 characters from R1 to R2, and move R2 past them
*
COPY     STM   4,7,COPYREGS
         LR    4,2
         LR    5,0
         LR    6,1
         LR    7,0
         AR    2,0
         MVCL  4,6
         LM    4,7,COPYREGS
         BR    14
* ---------------------------------------------------------------------
*  Variables. They are in one long list, which begins at VARS.
* ---------------------------------------------------------------------
*  FINDVAR: R1 = the variable whose name is at R2, R3 = its length, or
*  zero
*
         USING VAR,1
FINDVAR  L     1,VARS
FINDVAR1 LTR   1,1
         BZR   14
         CH    3,VNLEN
         BNE   FINDVAR2
         LR    15,3
         BCTR  15,0
         EX    15,FINDCLC
         BER   14
FINDVAR2 L     1,VNEXT
         B     FINDVAR1
FINDCLC  CLC   VNAME(0),0(2)
         DROP  1
*
*  RESOLVE: KEY = the full name of the variable in NAME. For LIST.I it
*  puts the value of I after the period.
*
RESOLVE  BAL   1,ENTER
         LA    2,NAME
         LR    4,2
         AH    4,NAMELEN           R4 = the end of the name
         LA    5,KEY               R5 = where the next part goes
RESOLV1  CR    2,4                 Up to and including the first period
         BNL   RESOLV9
         MVC   0(1,5),0(2)
         LA    2,1(,2)
         LA    5,1(,5)
         BCTR  5,0
         CLI   0(5),C'.'
         LA    5,1(,5)
         BNE   RESOLV1
RESOLV2  CR    2,4                 R2 = the next part
         BNL   RESOLV9
         LR    6,2                 R6 = its end
RESOLV3  CR    6,4
         BNL   RESOLV4
         CLI   0(6),C'.'
         BE    RESOLV4
         LA    6,1(,6)
         B     RESOLV3
RESOLV4  LR    3,6
         SR    3,2                 R3 = its length
         BZ    RESOLV7
         LR    7,2
         LR    0,3
         CLI   0(2),C'0'
         BNL   RESOLV5             A number stands for itself
         BAL   14,FINDVAR
         LR    0,3
         LTR   1,1
         BZ    RESOLV5
         LH    0,VLEN-VAR(,1)
         L     7,VTEXT-VAR(,1)
RESOLV5  LA    1,KEY+KEYMAX
         SR    1,5
         CR    0,1
         BH    RESOLVE8
         LR    1,7
         LR    2,5
         BAL   14,COPY
         LR    5,2
RESOLV7  LR    2,6
         CR    2,4
         BNL   RESOLV9
         MVI   0(5),C'.'
         LA    5,1(,5)
         LA    2,1(,2)
         B     RESOLV2
RESOLVE8 LA    2,ELONGNAM
         B     ERROR
RESOLV9  LA    0,KEY
         SR    5,0
         STH   5,KEYLEN
         B     LEAVE
*
*  GETVAR: push the value of the variable in NAME. If it has none, its
*  value is its own name.
*
GETVAR   BAL   1,ENTER
         BAL   14,RESOLVE
         LA    2,KEY
         LH    3,KEYLEN
         BAL   14,FINDVAR
         LTR   1,1
         BNZ   GETVAR3
         LA    4,KEY               Is it in a list with one value
         LR    5,3                   for all, like LIST. = 0 ?
GETVAR1  CLI   0(4),C'.'
         BE    GETVAR2
         LA    4,1(,4)
         BCT   5,GETVAR1
         B     GETVAR4
GETVAR2  LR    6,3
         LA    3,1(,4)
         SR    3,2
         BAL   14,FINDVAR
         LR    3,6
         LTR   1,1
         BZ    GETVAR4
GETVAR3  LH    0,VLEN-VAR(,1)
         L     1,VTEXT-VAR(,1)
         BAL   14,PUSHV
         B     LEAVE
GETVAR4  LR    0,3
         BAL   14,ALLOC
         LR    4,1
         LR    2,1
         LA    1,KEY
         BAL   14,COPY
         LR    1,4
         LR    0,3
         BAL   14,PUSHV
         B     LEAVE
*
*  SETVAR: give the variable in NAME the last value of VALUES, and take
*  that off. R1 = the variable.
*
SETVAR   BAL   1,ENTER
         BAL   14,RESOLVE
         LA    2,KEY
         LH    3,KEYLEN
         LA    1,KEY-1(3)
         CLI   0(1),C'.'
         BNE   SETVAR2
*  LIST. = 0  sets them all, so forget the ones we had
         L     4,VARS
         USING VAR,4
SETVAR1  LTR   4,4
         BZ    SETVAR2
         CH    3,VNLEN
         BNL   SETVAR1A
         LR    15,3
         BCTR  15,0
         EX    15,SETCLC
         BNE   SETVAR1A
         XC    VNLEN,VNLEN
SETVAR1A L     4,VNEXT
         B     SETVAR1
SETCLC   CLC   VNAME(0),0(2)
         DROP  4
SETVAR2  BAL   14,FINDVAR
         LTR   1,1
         BNZ   SETVAR3
         LA    0,VNAME-VAR(,3)     A new one
         BAL   14,HEAPGET
         USING VAR,1
         MVC   VNEXT,VARS
         ST    1,VARS
         XC    VTEXT(8),VTEXT
         STH   3,VNLEN
         LR    15,3
         BCTR  15,0
         EX    15,SETMOVE
         B     SETVAR3
SETMOVE  MVC   VNAME(0),0(2)
         DROP  1
SETVAR3  LR    4,1
         BAL   14,STORE
         LR    1,4
         B     LEAVE
*
*  STORE: give the variable at R1 the last value. If the new text needs
*  more room, take twice what it needs, so that we need not do this
*  each time a text grows a little.
*
STORE    ST    14,STORRET
         STM   2,4,STORREGS
         LR    4,1
         USING VAR,4
         BAL   14,POPV
         LR    3,1
         ST    0,STORLEN
         CH    0,VCAP
         BNH   STORE1
         LR    15,0
         SLL   15,1
         LA    0,8(,15)
         STH   0,VCAP
         BAL   14,HEAPGET
         ST    1,VTEXT
STORE1   L     0,STORLEN
         STH   0,VLEN
         L     2,VTEXT
         LR    1,3
         BAL   14,COPY
         DROP  4
         LM    2,4,STORREGS
         L     14,STORRET
         BR    14
* ---------------------------------------------------------------------
*  Expressions
* ---------------------------------------------------------------------
*  FULLEXPR: an expression that takes the whole rest of the clause
*  TRUTH:    the same, and it must be 1 or 0. Condition code: zero if 0
*  EXPR1:    an expression, as far as it goes
*
FULLEXPR ST    14,FULLRET
         BAL   14,EXPR1
         BAL   14,SKIPB
         CR    8,9
         BL    LEFTOVER
         L     14,FULLRET
         BR    14
TRUTH    ST    14,TRUTHRET
         BAL   14,FULLEXPR
         BAL   14,POPTRUTH
         L     14,TRUTHRET
         BR    14
POPTRUTH ST    14,TRUTHRT2
         BAL   14,POPV
         LA    2,ETRUTH
         C     0,F1
         BNE   ERROR
         CLI   0(1),C'0'
         BE    POPTRU1
         CLI   0(1),C'1'
         BNE   ERROR
POPTRU1  L     14,TRUTHRT2
         CLI   0(1),C'0'
         BR    14
EXPR1    BAL   1,ENTER
         LA    2,1
         BAL   14,EXPR
         B     LEAVE
*
*  EXPR: evaluate an expression, and push its value. R2 = how tightly
*  its operators must bind, at least: 1 for all of them.
*
EXPR     BAL   1,ENTER
         LR    5,2
         BAL   14,PRIMARY
EXPR2    BAL   14,SKIPB
         CR    8,9
         BNL   LEAVE
         CLI   0(8),C')'
         BE    LEAVE
         CLI   0(8),C','
         BE    LEAVE
         LA    3,OPERATRS          Which operator is this?
         SR    1,1
EXPR3    IC    1,3(,3)
         EX    1,EXPRCLC
         BE    EXPR5
         LA    3,6(,3)
         CLI   0(3),0
         BNE   EXPR3
         CLI   0(8),C''''          None. Two values side by side are
         BE    EXPR4                 put together.
         CLI   0(8),C'"'
         BE    EXPR4
         CLI   0(8),C'('
         BE    EXPR4
         CLI   0(8),X'E0'          or NOT in front of a value
         BE    EXPR4
         CLI   0(8),X'5F'
         BE    EXPR4
         CLI   0(8),X'B0'
         BE    EXPR4
         BAL   14,ISSYMBOL
         BZ    LEAVE
         CLI   INDO,0              In DO, some words are not values
         BE    EXPR4
         LR    4,8
         BAL   14,GETWORD
         LR    8,4
         CLC   NAME(9),WTO
         BE    LEAVE
         CLC   NAME(9),WBY
         BE    LEAVE
         CLC   NAME(9),WWHILE
         BE    LEAVE
         CLC   NAME(9),WUNTIL
         BE    LEAVE
EXPR4    LA    3,OPBLANK           With a blank between them,
         LR    1,8
         BCTR  1,0
         CLI   0(1),C' '
         BE    EXPR4A
         CLI   0(1),X'25'
         BE    EXPR4A
         LA    3,OPNEXTTO            or without
EXPR4A   LR    4,8
         B     EXPR6
EXPR5    LA    4,1(1,8)
EXPR6    SR    2,2
         IC    2,4(,3)
         CR    2,5                 Does it bind tightly enough?
         BL    LEAVE
         LR    8,4
         LA    2,1(,2)
         BAL   14,EXPR
         SR    2,2
         IC    2,5(,3)
         BAL   14,APPLY
         B     EXPR2
EXPRCLC  CLC   0(0,8),0(3)
*
*  PRIMARY: one value: a text, a number, a variable, a function or
*  something in parentheses
*
PRIMARY  BAL   1,ENTER
         BAL   14,SKIPB
         LA    2,EMISSING
         CR    8,9
         BNL   ERROR
         CLI   0(8),C''''
         BE    PRITEXT
         CLI   0(8),C'"'
         BE    PRITEXT
         CLI   0(8),C'('
         BE    PRIPAREN
         CLI   0(8),C'-'
         BE    PRIMINUS
         CLI   0(8),C'+'
         BE    PRIPLUS
         CLI   0(8),X'E0'          The three signs for NOT
         BE    PRINOT
         CLI   0(8),X'5F'
         BE    PRINOT
         CLI   0(8),X'B0'
         BE    PRINOT
         BAL   14,ISSYMBOL
         BZ    ERROR
         BAL   14,GETWORD
         CR    8,9
         BNL   PRIVAR
         CLI   0(8),C'('           Right after a name: a function
         BE    PRIFUNC
PRIVAR   CLI   NAME,C'0'
         BNL   PRINUM
         CLI   NAME,C'.'
         BE    PRINUM
         BAL   14,GETVAR
         B     LEAVE
PRINUM   LH    0,NAMELEN           It stands for itself
         LR    3,0
         BAL   14,ALLOC
         LR    4,1
         LR    2,1
         LR    0,3
         LA    1,NAME
         BAL   14,COPY
         LR    1,4
         LR    0,3
         BAL   14,PUSHV
         B     LEAVE
*
PRITEXT  MVC   QUOTE,0(8)
         LR    0,9
         SR    0,8
         BAL   14,ALLOC            More than enough
         LR    3,1
         LR    4,1
PRITEXT1 LA    8,1(,8)
         CLC   0(1,8),QUOTE
         BNE   PRITEXT2
         LA    8,1(,8)
         CLC   0(1,8),QUOTE        Two of them mean one
         BNE   PRITEXT3
         CR    8,9
         BNL   PRITEXT3
PRITEXT2 MVC   0(1,4),0(8)
         LA    4,1(,4)
         B     PRITEXT1
PRITEXT3 LR    1,3
         LR    0,4
         SR    0,3
         BAL   14,PUSHV
         B     LEAVE
*
PRIPAREN LA    8,1(,8)
         LA    2,1
         BAL   14,EXPR
         BAL   14,PRICLOSE
         B     LEAVE
PRICLOSE ST    14,CLOSERET
         BAL   14,SKIPB
         LA    2,EPAREN
         CR    8,9
         BNL   ERROR
         CLI   0(8),C')'
         BNE   ERROR
         LA    8,1(,8)
         L     14,CLOSERET
         BR    14
PRIMINUS LA    8,1(,8)
         BAL   14,PRIMARY
         LA    2,NUMA
         BAL   14,POPNUM
         ZAP   NUMR,PZERO
         SP    NUMR,NUMA(8)
         MVC   SCALER,NUMA+8
         BAL   14,PUSHNUM
         B     LEAVE
PRIPLUS  LA    8,1(,8)
         BAL   14,PRIMARY
         LA    2,NUMA
         BAL   14,POPNUM
         BAL   14,PUSHNUMA
         B     LEAVE
PRINOT   LA    8,1(,8)
         BAL   14,PRIMARY
         BAL   14,POPTRUTH
         BE    PRITRUE
PRIFALSE LA    1,CZERO
         B     PRITRU2
PRITRUE  LA    1,CONE
PRITRU2  LA    0,1
         BAL   14,PUSHV
         B     LEAVE
*
*  A function. R3 = its entry, R6 = where its values begin, R5 = how
*  many there are.
*
PRIFUNC  LA    3,FUNCTONS
PRIFUN1  CLC   NAME(9),0(3)
         BE    PRIFUN2
         LA    3,16(,3)
         CLI   0(3),0
         BNE   PRIFUN1
         LA    2,EFUNC
         B     ERROR
PRIFUN2  L     6,VALTOP
         SR    5,5
         LA    8,1(,8)
         BAL   14,SKIPB
         CLI   0(8),C')'
         BE    PRIFUN6
PRIFUN3  BAL   14,SKIPB
         CLI   0(8),C','
         BE    PRIFUN4
         CLI   0(8),C')'
         BE    PRIFUN4
         LA    2,1
         BAL   14,EXPR
         B     PRIFUN5
PRIFUN4  LA    1,BLANKS            One that was left out
         L     0,FMINUS1
         BAL   14,PUSHV
PRIFUN5  LA    5,1(,5)
         BAL   14,SKIPB
         CLI   0(8),C','
         BNE   PRIFUN6
         LA    8,1(,8)
         B     PRIFUN3
PRIFUN6  BAL   14,PRICLOSE
         LA    2,EARGS
         SR    0,0
         IC    0,9(,3)             How many it needs, at least
         CR    5,0
         BL    ERROR
         IC    0,10(,3)            and at most
         CR    5,0
         BH    ERROR
         L     15,12(,3)
         BALR  14,15               R1 and R0 = the result
         ST    6,VALTOP
         BAL   14,PUSHV
         B     LEAVE
* ---------------------------------------------------------------------
*  APPLY: take two values off, do operator R2 with them, and push the
*  result
* ---------------------------------------------------------------------
APPLY    BAL   1,ENTER
         LR    5,2
         SLL   5,2
         C     2,F11               Which kind is it?
         BL    APPLOGIC
         C     2,F20
         BNH   APPJOIN
         LA    2,NUMB              Arithmetic
         BAL   14,POPNUM
         LA    2,NUMA
         BAL   14,POPNUM
         L     15,OPJUMP-84(5)
         BALR  14,15
         BAL   14,PUSHNUM
         B     LEAVE
APPJOIN  BAL   14,POPV             Put two texts together
         LR    6,1
         LR    7,0
         BAL   14,POPV
         LR    3,1
         LR    4,0
         LR    0,7
         AR    0,4
         A     0,F1
         BAL   14,ALLOC
         LR    2,1
         ST    1,JOINED
         LR    1,3
         LR    0,4
         BAL   14,COPY
         C     5,F48               With a blank?
         BNE   APPJOIN2
         MVI   0(2),C' '
         LA    2,1(,2)
APPJOIN2 LR    1,6
         LR    0,7
         BAL   14,COPY
         L     1,JOINED
         LR    0,2
         SR    0,1
         BAL   14,PUSHV
         B     LEAVE
APPLOGIC C     2,F3
         BNL   APPCOMP
         BAL   14,POPTRUTH         | and &
         MVI   TRUTHB,0
         BE    *+8
         MVI   TRUTHB,1
         BAL   14,POPTRUTH
         BE    APPLOG2
         C     5,F4                1 | anything is 1
         BE    PRITRUE
         B     APPLOG3
APPLOG2  C     5,F8                0 & anything is 0
         BE    PRIFALSE
APPLOG3  CLI   TRUTHB,0
         BE    PRIFALSE
         B     PRITRUE
*
*  Comparisons. R15 = -1, 0 or 1.
*
APPCOMP  C     2,F9
         BNL   APPSTRCT
         BAL   14,POPV
         LR    6,1
         LR    7,0
         BAL   14,POPV
         LR    3,1
         LR    4,0
         BAL   14,PUSHV            If both are numbers, compare those
         LA    2,NUMA
         BAL   14,TRYNUM
         LTR   15,15
         BNZ   APPCMP2
         LR    1,6
         LR    0,7
         BAL   14,PUSHV
         LA    2,NUMB
         BAL   14,TRYNUM
         LTR   15,15
         BNZ   APPCMP2
         BAL   14,COMPARE
         B     APPCMP5
APPCMP2  LTR   4,4                 If not, compare the texts. Blanks
         BNP   APPCMP3               in front do not count.
         CLI   0(3),C' '
         BNE   APPCMP3
         LA    3,1(,3)
         BCTR  4,0
         B     APPCMP2
APPCMP3  LTR   7,7
         BNP   APPCMP4
         CLI   0(6),C' '
         BNE   APPCMP4
         LA    6,1(,6)
         BCTR  7,0
         B     APPCMP3
APPCMP4  LR    2,3
         LR    3,4
         LR    4,6
         LR    15,5
         LR    5,7
         O     5,PADBLANK
         CLCL  2,4
         LR    5,15
         LA    15,0
         BE    APPCMP5
         LA    15,1
         BH    APPCMP5
         L     15,FMINUS1
APPCMP5  LTR   15,15               Is that what the operator wants?
         B     COMPJUMP-12(5)
COMPJUMP B     COMPEQ              =
         B     COMPNE              \=
         B     COMPGT              >
         B     COMPLT              <
         B     COMPGE              >=
         B     COMPLE              <=
COMPEQ   BZ    PRITRUE
         B     PRIFALSE
COMPNE   BNZ   PRITRUE
         B     PRIFALSE
COMPGT   BP    PRITRUE
         B     PRIFALSE
COMPLT   BM    PRITRUE
         B     PRIFALSE
COMPGE   BNM   PRITRUE
         B     PRIFALSE
COMPLE   BNP   PRITRUE
         B     PRIFALSE
APPSTRCT BAL   14,POPV             ==  exactly the same text
         LR    6,1
         LR    7,0
         LR    4,2
         BAL   14,POPV
         LA    15,0
         CR    0,7
         BNE   APPSTR2
         LR    2,1
         LR    3,0
         CLCL  2,6
         BNE   APPSTR2
         LA    15,1
APPSTR2  C     4,F10
         BNE   *+8
         X     15,F1
         LTR   15,15
         BZ    PRIFALSE
         B     PRITRUE
* ---------------------------------------------------------------------
*  Numbers. We keep a number as 15 packed digits, and how many of them
*  come after the decimal point: 12 bytes. A result is in NUMR, 31
*  digits, and SCALER.
* ---------------------------------------------------------------------
*  TRYNUM: take the last value off, and put the number at R2. R15 = 0
*  if it is one.
*  POPNUM: the same, but it has to be one
*
POPNUM   ST    14,NUMRET
         BAL   14,TRYNUM
         L     14,NUMRET
         LTR   15,15
         BZR   14
         LA    2,ENUMBER
         B     ERROR
TRYNUM   BAL   1,ENTER
         BAL   14,POPV
         LR    3,1                 R3 = the next character
         LR    4,0
         AR    4,3                 R4 = the end
         SR    5,5                 R5 = digits so far
         SR    6,6                 R6 = digits after the point
         MVI   NUMFLAG,0           1 negative, 2 a digit, 4 the point
TRYNUM1  CR    3,4
         BNL   TRYBAD
         CLI   0(3),C' '
         BNE   TRYNUM2
         LA    3,1(,3)
         B     TRYNUM1
TRYNUM2  CLI   0(3),C'+'
         BE    TRYSIGN
         CLI   0(3),C'-'
         BNE   TRYDIG
         OI    NUMFLAG,1
TRYSIGN  LA    3,1(,3)
TRYSIGN1 CR    3,4                 Blanks may follow the sign
         BNL   TRYBAD
         CLI   0(3),C' '
         BNE   TRYDIG
         LA    3,1(,3)
         B     TRYSIGN1
TRYDIG   CR    3,4
         BNL   TRYDONE
         CLI   0(3),C'.'
         BE    TRYPOINT
         CLI   0(3),C'0'
         BL    TRYTAIL
         CLI   0(3),C'9'
         BH    TRYBAD
         OI    NUMFLAG,2
         LTR   5,5
         BNZ   TRYDIG1
         CLI   0(3),C'0'           Zeros in front do not count
         BE    TRYDIG2
TRYDIG1  C     5,F15
         BNL   TRYDIG3
         LA    1,ZONED(5)
         MVC   0(1,1),0(3)
         LA    5,1(,5)
TRYDIG2  TM    NUMFLAG,4
         BZ    TRYNEXT
         LA    6,1(,6)
TRYNEXT  LA    3,1(,3)
         B     TRYDIG
TRYDIG3  TM    NUMFLAG,4           Too many: ignore after the point
         BO    TRYNEXT
         B     TRYBAD
TRYPOINT TM    NUMFLAG,4
         BO    TRYBAD
         OI    NUMFLAG,4
         B     TRYNEXT
TRYTAIL  CR    3,4                 Only blanks may follow
         BNL   TRYDONE
         CLI   0(3),C' '
         BNE   TRYBAD
         LA    3,1(,3)
         B     TRYTAIL
TRYDONE  TM    NUMFLAG,2
         BZ    TRYBAD
         ZAP   0(8,2),PZERO
         ST    6,8(,2)
         LTR   5,5
         BZ    TRYZERO
         BCTR  5,0
         EX    5,TRYPACK
         ZAP   0(8,2),0(8,2)
         TM    NUMFLAG,1
         BZ    TRYGOOD
         NI    7(2),X'F0'
         OI    7(2),X'0D'
         B     TRYGOOD
TRYZERO  ST    5,8(,2)             Just 0, also for 0.00
TRYGOOD  SR    15,15
         B     LEAVE
TRYBAD   LA    15,4
         B     LEAVE
TRYPACK  PACK  0(8,2),ZONED(0)
*
*  PUSHNUMA: push the number in NUMA
*  PUSHNUM: push the number in NUMR, rounded if it is very long
*  PUSHINT: push the whole number in R1
*
PUSHINT  CVD   1,PACKED
         ZAP   NUMR,PACKED
         XC    SCALER,SCALER
         B     PUSHNUM
PUSHNUMA ZAP   NUMR,NUMA(8)
         MVC   SCALER,NUMA+8
PUSHNUM  BAL   1,ENTER
         BAL   14,NORMAL
         BAL   14,DIGITS           R4 = how many digits it has
         L     5,SCALER            R5 = how many after the point
         LA    0,40
         BAL   14,ALLOC
         LR    2,1
         LR    6,1
         CP    NUMR,PZERO
         BNL   PUSHN1
         MVI   0(2),C'-'
         LA    2,1(,2)
PUSHN1   LR    3,4
         SR    3,5                 R3 = how many before the point
         BP    PUSHN2
         MVI   0(2),C'0'
         LA    2,1(,2)
         B     PUSHN3
PUSHN2   LA    1,LONGZONE+31
         SR    1,4
         LR    0,3
         BAL   14,COPY
PUSHN3   LTR   5,5
         BZ    PUSHN4
         MVI   0(2),C'.'
         LA    2,1(,2)
         LA    1,LONGZONE+31
         SR    1,5
         LR    0,5
         BAL   14,COPY
PUSHN4   LR    1,6
         LR    0,2
         SR    0,6
         BAL   14,PUSHV
         B     LEAVE
*
*  DIGITS: LONGZONE = the digits of NUMR, R4 = how many there are,
*  without the zeros in front
*
DIGITS   UNPK  LONGZONE(9),NUMR(5)
         UNPK  LONGZONE+8(9),NUMR+4(5)
         UNPK  LONGZONE+16(15),NUMR+8(8)
         OI    LONGZONE+30,X'F0'
         LA    4,31
         LA    1,LONGZONE
DIGITS1  CLI   0(1),C'0'
         BNER  14
         LA    1,1(,1)
         BCT   4,DIGITS1
         BR    14
*
*  NORMAL: bring NUMR back to 15 digits. Only digits after the point
*  can go. DIGLIMIT is 9 after a division, as in any REXX.
*
NORMAL   BAL   1,ENTER
         BAL   14,DIGITS
         S     4,DIGLIMIT          R4 = how many too many
         MVC   DIGLIMIT,F15
         BNP   NORMAL3
         C     4,SCALER
         BNH   NORMAL2
         L     4,SCALER
NORMAL2  LTR   4,4
         BZ    NORMAL3
         L     1,SCALER
         SR    1,4
         ST    1,SCALER
         LNR   1,4
         N     1,F63               A shift to the right, with rounding
         SRP   NUMR,0(1),5
NORMAL3  L     1,SCALER            No more than 30 after the point
         S     1,F30
         BNP   NORMAL4
         MVC   SCALER,F30
         LNR   1,1
         N     1,F63
         SRP   NUMR,0(1),5
NORMAL4  BAL   14,DIGITS
         C     4,F15
         BNH   LEAVE
TOOBIG   LA    2,EBIG
         B     ERROR
*
*  ALIGN: BIGA and BIGB = NUMA and NUMB, with as many digits after the
*  point: SCALER
*
ALIGN    ZAP   BIGA,NUMA(8)
         ZAP   BIGB,NUMB(8)
         L     1,NUMA+8
         L     15,NUMB+8
         ST    1,SCALER
         SR    1,15                R1 = how many more A has
         BZR   14
         BP    ALIGN1
         ST    15,SCALER
         LPR   1,1
         C     1,F15
         BH    TOOBIG
         SRP   BIGA,0(1),0
         BR    14
ALIGN1   C     1,F15
         BH    TOOBIG
         SRP   BIGB,0(1),0
         BR    14
*
*  COMPARE: R15 = -1, 0 or 1 for NUMA and NUMB
*
COMPARE  ST    14,CMPRET
         BAL   14,ALIGN
         L     14,CMPRET
         SR    15,15
         CP    BIGA,BIGB
         BER   14
         LA    15,1
         BHR   14
         LNR   15,15
         BR    14
*
*  The seven kinds of arithmetic
*
ADDNUM   ST    14,CALCRET
         BAL   14,ALIGN
         ZAP   NUMR,BIGA
         AP    NUMR,BIGB
         B     CALCDONE
SUBNUM   ST    14,CALCRET
         BAL   14,ALIGN
         ZAP   NUMR,BIGA
         SP    NUMR,BIGB
         B     CALCDONE
MULNUM   ST    14,CALCRET
         ZAP   NUMR,NUMA(8)
         MP    NUMR,NUMB(8)
         L     1,NUMA+8
         A     1,NUMB+8
         ST    1,SCALER
CALCDONE L     14,CALCRET
         BR    14
DIVNUM   BAL   1,ENTER
         BAL   14,NOTZERO
         ZAP   NUMR,NUMB(8)
         BAL   14,DIGITS
         LR    3,4                 R3 = digits of B
         ZAP   NUMR,NUMA(8)
         BAL   14,DIGITS           R4 = digits of A
         LTR   4,4
         BZ    DIVZERO
         LA    1,14(,3)            Shift A until the result has 14 or
         SR    1,4                   15 digits
         BNM   *+6
         SR    1,1
         L     5,NUMA+8
         AR    5,1
         S     5,NUMB+8            R5 = its digits after the point
         SRP   NUMR,0(1),0
         DP    NUMR,NUMB(8)
         ZAP   NUMR,NUMR(8)
         LTR   5,5
         BNM   DIVNUM2
         LPR   1,5
         SRP   NUMR,0(1),0
         SR    5,5
DIVNUM2  ST    5,SCALER
         MVC   DIGLIMIT,F9
         BAL   14,NORMAL
DIVNUM3  L     5,SCALER            2.50000000 is just 2.5
         LTR   5,5
         BZ    LEAVE
         TM    NUMR+15,X'F0'
         BNZ   LEAVE
         SRP   NUMR,63,0
         BCTR  5,0
         ST    5,SCALER
         B     DIVNUM3
DIVZERO  XC    SCALER,SCALER
         B     LEAVE
NOTZERO  CP    NUMB(8),PZERO
         BNER  14
         LA    2,EZERO
         B     ERROR
WHOLEDIV ST    14,CALCRET          %  How many times does it fit?
         BAL   14,REMAIN2
         ZAP   NUMR,BIGA(8)
         XC    SCALER,SCALER
         B     CALCDONE
REMAINDR ST    14,CALCRET          //  And what is left?
         BAL   14,REMAIN2
         ZAP   NUMR,BIGA+8(8)
         B     CALCDONE
REMAIN2  BAL   1,ENTER
         BAL   14,NOTZERO
         BAL   14,ALIGN
         ZAP   NUMR,BIGB
         BAL   14,DIGITS
         C     4,F15
         BH    TOOBIG
         ZAP   NUMR,BIGA
         BAL   14,DIGITS
         C     4,F15
         BH    TOOBIG
         ZAP   PACKED,BIGB
         DP    BIGA,PACKED
         B     LEAVE
POWNUM   BAL   1,ENTER             **
         LA    2,EPOWER
         MVC   HOLDNUM,NUMA
         CLC   NUMB+8(4),F0
         BNE   ERROR
         CP    NUMB(8),PZERO
         BL    ERROR
         CP    NUMB(8),P999
         BH    ERROR
         ZAP   PACKED,NUMB(8)
         CVB   3,PACKED
         ZAP   NUMR,PONE
         XC    SCALER,SCALER
POWNUM1  LTR   3,3
         BZ    LEAVE
         ZAP   NUMA(8),NUMR
         MVC   NUMA+8(4),SCALER
         MVC   NUMB,HOLDNUM
         BAL   14,MULNUM
         BAL   14,NORMAL
         BCT   3,POWNUM1
         B     LEAVE
*
*  POPINT: R1 = the last value, which has to be a whole number
*
POPINT   ST    14,INTRET
         ST    2,INTR2
         LA    2,HOLDNUM
         BAL   14,POPNUM
         L     1,HOLDNUM+8         Drop the digits after the point, but
         LTR   1,1                   only if they are zeros
         BZ    POPINT2
         ZAP   PACKED,HOLDNUM(8)
         LNR   15,1
         N     15,F63
         SRP   HOLDNUM(8),0(15),0
         ZAP   BIGA,HOLDNUM(8)
         SRP   BIGA,0(1),0
         CP    BIGA,PACKED
         BNE   POPINTX
POPINT2  CP    HOLDNUM(8),PBIGINT
         BH    TOOBIG
         CP    HOLDNUM(8),PLOWINT
         BL    TOOBIG
         ZAP   PACKED,HOLDNUM(8)
         CVB   1,PACKED
         L     2,INTR2
         L     14,INTRET
         BR    14
POPINTX  LA    2,EWHOLE
         B     ERROR
* ---------------------------------------------------------------------
*  Functions. R6 = where their values begin, R5 = how many. Each one
*  returns the address and length of a text in R1 and R0.
* ---------------------------------------------------------------------
*  FARG: R1, R0 = value number R2, counted from 0. If it was left out,
*  R0 is less than zero.
*  FINT: R1 = value number R2 as a whole number. If it was left out,
*  R1 stays as it is.
*
FARG     CR    2,5
         BNL   FARG1
         LR    15,2
         SLL   15,3
         AR    15,6
         L     1,0(,15)
         L     0,4(,15)
         LTR   0,0
         BR    14
FARG1    L     0,FMINUS1
         LTR   0,0
         BR    14
FINT     ST    14,FINTRET
         ST    1,FINTDEF
         BAL   14,FARG
         BM    FINT1
         BAL   14,PUSHV
         BAL   14,POPINT
         L     14,FINTRET
         BR    14
FINT1    L     1,FINTDEF
         L     14,FINTRET
         BR    14
FINTPOS  ST    14,FPOSRET          The same, but not below zero
         BAL   14,FINT
         LTR   1,1
         BM    BADARGS
         L     14,FPOSRET
         BR    14
BADARGS  LA    2,EARGS
         B     ERROR
*
*  FRETINT: the result is the whole number in R1
*  FRETNUM: the result is the number in NUMR
*  FRETURN: the result is the last value
*
FRETINT  BAL   14,PUSHINT
FRETURN  BAL   14,POPV
         B     LEAVE
FRETNUM  BAL   14,PUSHNUM
         B     FRETURN
*
FLENGTH  BAL   1,ENTER
         SR    2,2
         BAL   14,FARG
         BM    BADARGS
         LR    1,0
         B     FRETINT
*
*  LEFT, RIGHT and SUBSTR: R3 = where to begin, R4 = how many, and
*  R7 = the character to fill with
*
FLEFT    BAL   1,ENTER
         LA    2,1
         L     1,FMINUS1
         BAL   14,FINTPOS
         LR    4,1
         SR    3,3
         LA    2,2
         B     FPIECE
FRIGHT   BAL   1,ENTER
         LA    2,1
         L     1,FMINUS1
         BAL   14,FINTPOS
         LR    4,1
         SR    2,2
         BAL   14,FARG
         BM    BADARGS
         LR    3,0
         SR    3,4                 Below zero: fill in front
         LA    2,2
         B     FPIECE
FSUBSTR  BAL   1,ENTER
         LA    2,1
         L     1,FMINUS1
         BAL   14,FINTPOS
         LTR   3,1
         BZ    BADARGS
         BCTR  3,0
         SR    2,2
         BAL   14,FARG
         BM    BADARGS
         LR    1,0
         SR    1,3                 If we are not told: all the rest
         BNM   *+6
         SR    1,1
         LA    2,2
         BAL   14,FINTPOS
         LR    4,1
         LA    2,3
FPIECE   MVI   PADCHAR,C' '
         BAL   14,FARG
         BM    FPIECE1
         C     0,F1
         BNE   BADARGS
         MVC   PADCHAR,0(1)
FPIECE1  LR    0,4
         BAL   14,ALLOC
         ST    1,JOINED
         LR    7,1
         SR    2,2
         BAL   14,FARG
         BM    BADARGS
         LR    2,1
         AR    0,1                 R0 = the end of the text
         AR    2,3                 R2 = the first one we want
         LTR   3,4
         BZ    FPIECE4
FPIECE2  MVC   0(1,7),PADCHAR
         CR    2,1
         BL    FPIECE3
         CR    2,0
         BNL   FPIECE3
         MVC   0(1,7),0(2)
FPIECE3  LA    7,1(,7)
         LA    2,1(,2)
         BCT   3,FPIECE2
FPIECE4  L     1,JOINED
         LR    0,4
         B     LEAVE
*
*  POS(what, text, start)
*
FPOS     BAL   1,ENTER
         LA    2,2
         LA    1,1
         BAL   14,FINTPOS
         LTR   7,1                 R7 = the place we look at
         BZ    BADARGS
         SR    2,2
         BAL   14,FARG
         BM    BADARGS
         LR    3,1                 R3, R4 = what we look for
         LTR   4,0
         BZ    FPOSNO
         LA    2,1
         BAL   14,FARG
         BM    BADARGS
         AR    0,1                 R0 = the end of the text
         SR    0,4                 R0 = the last place it can be
         LA    1,0(7,1)
         BCTR  1,0
FPOS1    CR    1,0
         BH    FPOSNO
         LR    2,4                 Compare them, one by one
         LR    15,1
         ST    3,JOINED
FPOS2    CLC   0(1,15),0(3)
         BNE   FPOS3
         LA    15,1(,15)
         LA    3,1(,3)
         BCT   2,FPOS2
         LR    1,7                 Found
         B     FRETINT
FPOS3    L     3,JOINED
         LA    1,1(,1)
         LA    7,1(,7)
         B     FPOS1
FPOSNO   SR    1,1
         B     FRETINT
*
*  WORDS(text) and WORD(text, which)
*
FWORDS   BAL   1,ENTER
         L     7,FBIG
         B     FWORD0
FWORD    BAL   1,ENTER
         LA    2,1
         L     1,FMINUS1
         BAL   14,FINTPOS
         LTR   7,1
         BZ    BADARGS
FWORD0   SR    2,2
         BAL   14,FARG
         BM    BADARGS
         LR    2,1
         LR    3,2
         AR    3,0                 R2 = the next one, R3 = the end
         SR    4,4                 R4 = words so far
FWORD1   CR    2,3
         BNL   FWORD5
         CLI   0(2),C' '
         BNE   FWORD2
         LA    2,1(,2)
         B     FWORD1
FWORD2   LA    4,1(,4)
         LR    1,2
FWORD3   CR    2,3
         BNL   FWORD4
         CLI   0(2),C' '
         BE    FWORD4
         LA    2,1(,2)
         B     FWORD3
FWORD4   CR    4,7
         BL    FWORD1
         LR    0,2                 This is the one
         SR    0,1
         B     LEAVE
FWORD5   LR    1,4
         C     7,FBIG              They want to know how many
         BE    FRETINT
         LA    1,BLANKS            There is no such word
         SR    0,0
         B     LEAVE
*
FSTRIP   BAL   1,ENTER
         SR    2,2
         BAL   14,FARG
         BM    BADARGS
         LR    2,1
         LR    3,1
         AR    3,0
FSTRIP1  CR    2,3
         BNL   FSTRIP3
         CLI   0(2),C' '
         BNE   FSTRIP2
         LA    2,1(,2)
         B     FSTRIP1
FSTRIP2  BCTR  3,0
         CLI   0(3),C' '
         BE    FSTRIP2
         LA    3,1(,3)
FSTRIP3  LR    1,2
         LR    0,3
         SR    0,2
         B     LEAVE
*
FREVERSE BAL   1,ENTER
         SR    2,2
         BAL   14,FARG
         BM    BADARGS
         LR    3,1
         LTR   4,0
         BZ    LEAVE
         BAL   14,ALLOC
         LR    0,4
         LA    15,0(4,1)
FREV1    BCTR  15,0
         MVC   0(1,15),0(3)
         LA    3,1(,3)
         BCT   4,FREV1
         B     LEAVE
*
FCOPIES  BAL   1,ENTER
         LA    2,1
         L     1,FMINUS1
         BAL   14,FINTPOS
         LR    7,1
         SR    2,2
         BAL   14,FARG
         BM    BADARGS
         LR    3,1
         LR    4,0
         C     7,F9999
         BH    NOROOM
         LR    1,0
         MR    0,7
         LR    0,1
         ST    0,STORLEN
         BAL   14,ALLOC
         ST    1,JOINED
         LR    2,1
FCOPIES1 LTR   7,7
         BZ    FCOPIES2
         LR    1,3
         LR    0,4
         BAL   14,COPY
         BCTR  7,0
         B     FCOPIES1
FCOPIES2 L     1,JOINED
         L     0,STORLEN
         B     LEAVE
*
FUPPER   BAL   1,ENTER
         SR    2,2
         BAL   14,FARG
         BM    BADARGS
         LR    3,1
         LR    4,0
         BAL   14,ALLOC
         LR    7,1
         LR    2,1
         LR    1,3
         BAL   14,COPY
         LR    1,7
         LR    0,2
         BAL   14,CAPITALS
         LR    1,7
         LR    0,4
         B     LEAVE
*
*  FNUMARG: NUMA = value number R2
*
FNUMARG  ST    14,FNUMRET
         BAL   14,FARG
         BM    BADARGS
         BAL   14,PUSHV
         LR    15,2
         ST    15,FINTDEF
         LA    2,NUMA
         BAL   14,POPNUM
         L     2,FINTDEF
         L     14,FNUMRET
         BR    14
FABS     BAL   1,ENTER
         SR    2,2
         BAL   14,FNUMARG
         MVC   SCALER,NUMA+8
         ZAP   NUMR,NUMA(8)
         BNM   FRETNUM
         ZAP   NUMR,PZERO
         SP    NUMR,NUMA(8)
         B     FRETNUM
FMAX     BAL   1,ENTER
         LA    7,1
         B     FMIN1
FMIN     BAL   1,ENTER
         L     7,FMINUS1
FMIN1    SR    2,2
         BAL   14,FNUMARG
FMIN2    MVC   HOLDNUM,NUMA        The best so far
FMIN3    LA    2,1(,2)
         CR    2,5
         BNL   FMIN4
         BAL   14,FNUMARG
         MVC   NUMB,HOLDNUM
         BAL   14,COMPARE
         CR    15,7
         BE    FMIN2
         B     FMIN3
FMIN4    MVC   NUMA,HOLDNUM
         BAL   14,PUSHNUMA
         B     FRETURN
*
*  TRUNC(number, digits)
*
FTRUNC   BAL   1,ENTER
         SR    1,1
         LA    2,1
         BAL   14,FINTPOS
         LR    7,1
         C     7,F15
         BH    BADARGS
         SR    2,2
         BAL   14,FNUMARG
         ZAP   NUMR,NUMA(8)
         L     1,NUMA+8
         SR    1,7                 How many digits have to go
         LNR   15,1
         LTR   1,1
         BNM   *+6
         LPR   15,1                Or come
         N     15,F63
         SRP   NUMR,0(15),0
         ST    7,SCALER
         B     FRETNUM
*
*  RANDOM(lowest, highest)
*
FRANDOM  BAL   1,ENTER
         C     5,F1                RANDOM(6) means 0 to 6
         BE    FRAND1
         SR    2,2
         SR    1,1
         BAL   14,FINT
         LR    3,1
         LA    2,1
         LA    1,999
         BAL   14,FINT
         B     FRAND2
FRAND1   SR    3,3
         SR    2,2
         LA    1,999
         BAL   14,FINT
FRAND2   LR    4,1
         SR    4,3
         BM    BADARGS
         LA    4,1(,4)             R4 = how many choices
         L     1,SEED+4
         M     0,RANDMULT          A classic recipe for numbers that
         AL    1,RANDADD             look like chance
         ST    1,SEED+4
         SR    0,0
         SRL   1,8
         DR    0,4
         LR    1,0
         AR    1,3
         B     FRETINT
*
*  DATE() is like 2026-12-26, and TIME() like 10:15:00
*
FDATE    LA    1,LINEIN
         LR    2,14
         SVC   3
         LA    1,LINEIN+10
         LA    0,10
         LR    14,2
         BR    14
FTIME    LA    1,LINEIN
         LR    2,14
         SVC   3
         LA    1,LINEIN+22
         LA    0,8
         LR    14,2
         BR    14
*
*  DATATYPE(text) is NUM or CHAR
*
FDATATYP BAL   1,ENTER
         SR    2,2
         BAL   14,FARG
         BM    BADARGS
         BAL   14,PUSHV
         LA    2,NUMA
         BAL   14,TRYNUM
         LA    1,CNUM
         LA    0,3
         LTR   15,15
         BZ    LEAVE
         LA    1,CCHAR
         LA    0,4
         B     LEAVE
* ---------------------------------------------------------------------
*  Tables and constants
* ---------------------------------------------------------------------
TCOMMAND EQU   0                   The types of clauses
TASSIGN  EQU   1
TLABEL   EQU   2
TIF      EQU   3
TWHEN    EQU   4
TDO      EQU   5
TSELECT  EQU   6
TEND     EQU   7
TSAY     EQU   8
TPRINT   EQU   9
TPULL    EQU   10
TARG     EQU   11
TPARSE   EQU   12
TLEAVE   EQU   13
TITERATE EQU   14
TCALL    EQU   15
TRETURN  EQU   16
TEXIT    EQU   17
TTRACE   EQU   18
TNOP     EQU   19
TOTHERW  EQU   20
TTHEN    EQU   21
TELSE    EQU   22
*
JUMPS    DC    A(XCOMMAND,XASSIGN,XLABEL,XIF,XWHEN,XDO,XSELECT,XEND)
         DC    A(XSAY,XPRINT,XPULL,XARG,XPARSE,XLEAVE,XITERATE,XCALL)
         DC    A(XRETURN,XEXIT,XTRACE,XNOP,XOTHER,XTHEN,XELSE)
KEYWORDS DC    CL9'IF',AL1(TIF)
         DC    CL9'WHEN',AL1(TWHEN)
         DC    CL9'DO',AL1(TDO)
         DC    CL9'SELECT',AL1(TSELECT)
         DC    CL9'END',AL1(TEND)
         DC    CL9'SAY',AL1(TSAY)
         DC    CL9'PRINT',AL1(TPRINT)
WPULL    DC    CL9'PULL',AL1(TPULL)
WARG     DC    CL9'ARG',AL1(TARG)
         DC    CL9'PARSE',AL1(TPARSE)
         DC    CL9'LEAVE',AL1(TLEAVE)
         DC    CL9'ITERATE',AL1(TITERATE)
         DC    CL9'CALL',AL1(TCALL)
         DC    CL9'RETURN',AL1(TRETURN)
         DC    CL9'EXIT',AL1(TEXIT)
         DC    CL9'TRACE',AL1(TTRACE)
         DC    CL9'NOP',AL1(TNOP)
         DC    CL9'OTHERWISE',AL1(TOTHERW)
WTHEN    DC    CL9'THEN',AL1(TTHEN)
         DC    CL9'ELSE',AL1(TELSE)
         DC    X'00'
WFOREVER DC    CL9'FOREVER'
WWHILE   DC    CL9'WHILE'
WUNTIL   DC    CL9'UNTIL'
WTO      DC    CL9'TO'
WBY      DC    CL9'BY'
WUPPER   DC    CL9'UPPER'
WVAR     DC    CL9'VAR'
WON      DC    CL9'ON'
WOFF     DC    CL9'OFF'
WRC      DC    CL9'RC'
COMBEG   DC    C'/*'
COMEND   DC    C'*/'
*
*  The operators: the text, its length less one, how tightly it binds,
*  and its number. The longer ones come first. Some signs, for NOT and
*  for OR, have more than one code: it depends on the keyboard.
*
OPERATRS DC    X'E0',C'==',AL1(2,3,10)
         DC    X'5F',C'==',AL1(2,3,10)
         DC    X'B0',C'==',AL1(2,3,10)
         DC    C'== ',AL1(1,3,9)
         DC    X'E0',C'= ',AL1(1,3,4)
         DC    X'5F',C'= ',AL1(1,3,4)
         DC    X'B0',C'= ',AL1(1,3,4)
         DC    C'<> ',AL1(1,3,4)
         DC    C'>< ',AL1(1,3,4)
         DC    C'>= ',AL1(1,3,7)
         DC    C'<= ',AL1(1,3,8)
         DC    X'E0',C'> ',AL1(1,3,8)
         DC    X'E0',C'< ',AL1(1,3,7)
         DC    X'4F4F40',AL1(1,4,11)
         DC    X'6A6A40',AL1(1,4,11)
         DC    C'** ',AL1(1,7,27)
         DC    C'// ',AL1(1,6,26)
         DC    X'4F4040',AL1(0,1,1)
         DC    X'6A4040',AL1(0,1,1)
         DC    X'504040',AL1(0,2,2)
         DC    C'=  ',AL1(0,3,3)
         DC    C'>  ',AL1(0,3,5)
         DC    C'<  ',AL1(0,3,6)
         DC    C'+  ',AL1(0,5,21)
         DC    C'-  ',AL1(0,5,22)
         DC    C'*  ',AL1(0,6,23)
         DC    C'/  ',AL1(0,6,24)
         DC    C'%  ',AL1(0,6,25)
         DC    X'00'
OPBLANK  DC    C'   ',AL1(0,4,12)
OPNEXTTO DC    C'   ',AL1(0,4,11)
         DS    0F
OPJUMP   DC    A(ADDNUM,SUBNUM,MULNUM,DIVNUM,WHOLEDIV,REMAINDR,POWNUM)
*
*  The functions: the name, how many values it needs, how many it can
*  take, and where it is
*
FUNCTONS DC    CL9'ABS',AL1(1,1),X'00',A(FABS)
         DC    CL9'COPIES',AL1(2,2),X'00',A(FCOPIES)
         DC    CL9'DATATYPE',AL1(1,1),X'00',A(FDATATYP)
         DC    CL9'DATE',AL1(0,0),X'00',A(FDATE)
         DC    CL9'LEFT',AL1(2,3),X'00',A(FLEFT)
         DC    CL9'LENGTH',AL1(1,1),X'00',A(FLENGTH)
         DC    CL9'MAX',AL1(1,20),X'00',A(FMAX)
         DC    CL9'MIN',AL1(1,20),X'00',A(FMIN)
         DC    CL9'POS',AL1(2,3),X'00',A(FPOS)
         DC    CL9'RANDOM',AL1(0,2),X'00',A(FRANDOM)
         DC    CL9'REVERSE',AL1(1,1),X'00',A(FREVERSE)
         DC    CL9'RIGHT',AL1(2,3),X'00',A(FRIGHT)
         DC    CL9'STRIP',AL1(1,1),X'00',A(FSTRIP)
         DC    CL9'SUBSTR',AL1(2,4),X'00',A(FSUBSTR)
         DC    CL9'TIME',AL1(0,0),X'00',A(FTIME)
         DC    CL9'TRANSLATE',AL1(1,1),X'00',A(FUPPER)
         DC    CL9'TRUNC',AL1(1,2),X'00',A(FTRUNC)
         DC    CL9'UPPER',AL1(1,1),X'00',A(FUPPER)
         DC    CL9'WORD',AL1(2,2),X'00',A(FWORD)
         DC    CL9'WORDS',AL1(1,1),X'00',A(FWORDS)
         DC    X'00'
CNUM     DC    C'NUM'
CCHAR    DC    C'CHAR'
CONE     DC    C'1'
CZERO    DC    C'0'
         DS    0F
ASOURCE  DC    A(SOURCE)
SRCSIZE  DC    F'16384'
ACLAUSES DC    A(CLAUSES)
CLAUSMAX DC    A(TEMP-16)
ATEMP    DC    A(TEMP)
TEMPMAX  DC    A(TEMPEND)
ASTACK   DC    A(STACK)
STACKMAX DC    A(STACKEND)
HEAPNOW  DC    A(HEAP)
HEAPMAX  DC    A(HEAPEND)
VALMAX   DC    A(VALEND)
AVALUES  DC    A(VALUES)
ACALLS   DC    A(CALLS)
ACALLSND DC    A(CALLSEND)
ANESTS   DC    A(NESTS)
ANESTSND DC    A(NESTSEND)
ALOOPS   DC    A(LOOPS)
ALOOPS0  DC    A(LOOPS-48)
ALOOPSND DC    A(LOOPSEND)
LOOPSIZE DC    A(LOOPLEN)
NESTSIZE DC    A(NESTLEN)
F0       DC    F'0'
F1       DC    F'1'
F3       DC    F'3'
F4       DC    F'4'
F7       DC    F'7'
F8       DC    F'8'
F9       DC    F'9'
F10      DC    F'10'
F11      DC    F'11'
F15      DC    F'15'
F20      DC    F'20'
F28      DC    F'28'
F30      DC    F'30'
F48      DC    F'48'
F63      DC    F'63'
F80      DC    F'80'
F130     DC    F'130'
F255     DC    F'255'
F9999    DC    F'9999'
FBIG     DC    F'1000000'
FMINUS1  DC    F'-1'
FOURS    DC    X'FFFFFFFC'
PADBLANK DC    X'40000000'
RANDMULT DC    F'1103515245'
RANDADD  DC    F'12345'
H1       DC    H'1'
NUMONE   DC    PL8'1',F'0'
PZERO    DC    P'0'
PONE     DC    P'1'
P999     DC    P'999'
PBIGINT  DC    P'2147483647'
PLOWINT  DC    P'-2147483647'
PATTERN  DC    X'40202120'
*
*  Which characters can be in a name
*
SYMBOLS  DC    256X'00'
         ORG   SYMBOLS+C'.'
         DC    X'01'
         ORG   SYMBOLS+C'!'
         DC    X'01'
         ORG   SYMBOLS+C'$'
         DC    X'01'
         ORG   SYMBOLS+C'_'
         DC    X'01'
         ORG   SYMBOLS+C'?'
         DC    X'01'
         ORG   SYMBOLS+C'#'
         DC    X'0101'             # and the at sign
         ORG   SYMBOLS+X'81'
         DC    9X'01'
         ORG   SYMBOLS+X'91'
         DC    9X'01'
         ORG   SYMBOLS+X'A2'
         DC    8X'01'
         ORG   SYMBOLS+X'C1'
         DC    9X'01'
         ORG   SYMBOLS+X'D1'
         DC    9X'01'
         ORG   SYMBOLS+X'E2'
         DC    8X'01'
         ORG   SYMBOLS+X'F0'
         DC    10X'01'
         ORG   SYMBOLS+256
*
*  What can go wrong. Each begins with its length, less one.
*
EUSE     DC    AL1(37),C'PRX001E USE REXX LIKE THIS: REXX HELLO'
EQUOTE   DC    AL1(29),C'PRX010E A QUOTE HAS NO PARTNER'
ECOMMENT DC    AL1(27),C'PRX011E A COMMENT HAS NO END'
ETHEN    DC    AL1(24),C'PRX012E THIS NEEDS A THEN'
ENOIF    DC    AL1(34),C'PRX013E THIS THEN OR ELSE HAS NO IF'
ENODO    DC    AL1(35),C'PRX014E THIS END HAS NO DO OR SELECT'
ENOEND   DC    AL1(22),C'PRX015E THIS HAS NO END'
EHALF    DC    AL1(27),C'PRX037E THIS IS NOT COMPLETE'
EWHEN    DC    AL1(39),C'PRX016E WHEN AND OTHERWISE NEED A SELECT'
EPAREN   DC    AL1(21),C'PRX017E A ) IS MISSING'
EMISSING DC    AL1(25),C'PRX018E A VALUE IS MISSING'
EEXTRA   DC    AL1(40),C'PRX019E I DO NOT UNDERSTAND THE LAST PART'
ENUMBER  DC    AL1(27),C'PRX020E I NEED A NUMBER HERE'
EWHOLE   DC    AL1(33),C'PRX021E I NEED A WHOLE NUMBER HERE'
EZERO    DC    AL1(32),C'PRX022E YOU CANNOT DIVIDE BY ZERO'
EBIG     DC    AL1(29),C'PRX023E THE NUMBER IS TOO LONG'
ETRUTH   DC    AL1(40),C'PRX024E I NEED 1 OR 0 HERE: TRUE OR FALSE'
EFUNC    DC    AL1(34),C'PRX025E I DO NOT KNOW THIS FUNCTION'
EARGS    DC    AL1(43),C'PRX026E THESE VALUES DO NOT FIT THE FUNCTION'
EPOWER   DC    AL1(44),C'PRX027E ** NEEDS A WHOLE NUMBER FROM 0 TO 999'
ELEAVE   DC    AL1(44),C'PRX028E LEAVE AND ITERATE ONLY WORK IN A LOOP'
ELABEL   DC    AL1(29),C'PRX029E THERE IS NO SUCH LABEL'
ENAME    DC    AL1(41),C'PRX030E I NEED THE NAME OF A VARIABLE HERE'
EPARSE   DC    AL1(33),C'PRX031E USE PARSE PULL, ARG OR VAR'
ELONGNAM DC    AL1(27),C'PRX032E THE NAME IS TOO LONG'
EMAX80   DC    AL1(42),C'PRX033E A COMMAND HAS AT MOST 80 CHARACTERS'
EDEEP    DC    AL1(40),C'PRX034E TOO MANY THINGS INSIDE EACH OTHER'
EROOM    DC    AL1(31),C'PRX035E I HAVE RUN OUT OF MEMORY'
ELONG    DC    AL1(30),C'PRX036E THE PROGRAM IS TOO LONG'
*
*  Work areas
*
         DS    0D
SEED     DC    XL8'00'
PACKED   DC    PL8'0'
NUMR     DC    PL16'0'
BIGA     DC    PL16'0'
BIGB     DC    PL16'0'
NUMA     DC    PL8'0',F'0'
         ORG   NUMA
         DS    XL12
NUMB     DC    XL12'00'
HOLDNUM  DC    XL12'00'
SCALER   DC    F'0'
DIGLIMIT DC    F'15'
VARS     DC    F'0'
TEMPNOW  DC    F'0'
VALTOP   DC    F'0'
LOOPTOP  DC    F'0'
CALLTOP  DC    F'0'
CLAUSEND DC    F'0'
CURRENT  DC    F'0'                The clause we are doing
NEXT     DC    F'0'                and the one after it
ARGTEXT  DC    F'0'
ARGEND   DC    F'0'
JOINED   DC    F'0'
COPYREGS DC    4F'0'
STORREGS DC    3F'0'
STORRET  DC    F'0'
STORLEN  DC    F'0'
WORDRET  DC    F'0'
FULLRET  DC    F'0'
TRUTHRET DC    F'0'
TRUTHRT2 DC    F'0'
CLOSERET DC    F'0'
NUMRET   DC    F'0'
CMPRET   DC    F'0'
CALCRET  DC    F'0'
INTRET   DC    F'0'
INTR2    DC    F'0'
FINTRET  DC    F'0'
FINTDEF  DC    F'0'
FPOSRET  DC    F'0'
FNUMRET  DC    F'0'
LOOPRET  DC    F'0'
SHOWRET  DC    F'0'
LINE     DC    H'0'
COMLINE  DC    H'0'
NAME     DC    CL52' '             The name we have just read
NAMELEN  DC    H'0'
NAMESIZE EQU   *-NAME
HOLDNAME DC    CL54' '
KEYLEN   DC    H'0'
KEY      DC    CL100' '
KEYMAX   EQU   98
QUOTE    DC    X'00'
BLANKF   DC    X'00'
UPPER    DC    X'00'
PAPER    DC    X'00'
INDO     DC    X'00'
TRACING  DC    X'00'
ERRSHOW  DC    X'00'
TRUTHB   DC    X'00'
NUMFLAG  DC    X'00'
PADCHAR  DC    X'00'
ZONED    DC    CL16' '
LONGZONE DC    CL31' '
LINEIN   DC    CL80' '
BLANKS   DC    CL110' '
SHOWLINE DC    C'-- '
SHOWNUM  DC    CL4' '
         DC    C': '
SHOWTEXT DC    CL100' '
ERRID    DC    CL7' '
         DC    C' LINE'
ERRNUM   DC    CL4' '
         DC    C':'
ERRTEXT  DC    CL60' '
FINISH   DS    0D
*
CLAUSE   DSECT
CTEXT    DS    A
CLEN     DS    H
CLINE    DS    H                   Its line
CTYPE    DS    X
         DS    XL3
CLINK    DS    A                   Another clause it leads to
CLAUSELN EQU   *-CLAUSE
*
NEST     DSECT
NTYPE    DS    X
         DS    XL3
NCLAUSE  DS    A
NWHEN    DS    A                   The last WHEN of a SELECT
NESTLEN  EQU   *-NEST
*
VAR      DSECT
VNEXT    DS    A
VTEXT    DS    A                   Its value
VLEN     DS    H                   The length of that
VCAP     DS    H                   and what there is room for
VNLEN    DS    H                   The length of the name
VNAME    DS    0C
*
LOOP     DSECT
LTYPE    DS    X                   0 DO, 1 DO that repeats, 2 SELECT
LDONE    DS    X                   1 if a WHEN was true
LHASTO   DS    X
LUNTIL   DS    X                   1 if LCOND is UNTIL
LCLAUSE  DS    A                   The DO or SELECT
LCOUNT   DS    F                   Rounds to go, or -1
LVAR     DS    A                   Its variable
LCOND    DS    A                   The text after WHILE or UNTIL
LCONDEND DS    A
LTO      DS    XL12
LBY      DS    XL12
LOOPLEN  EQU   *-LOOP
         END
