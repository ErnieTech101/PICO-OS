         TITLE 'SYSTOOL SORT - PUT LINES IN ORDER'
* ---------------------------------------------------------------------
*  Runs in a job. It reads every line of the DD statement SYSIN, puts
*  them in order, and writes them to the DD statement SYSOUT.
*  PARM=DOWN sorts from last to first.
*
*  The order is that of the EBCDIC codes: blank, then most punctuation,
*  then a to z, then A to Z, then 0 to 9.
*
*  Return codes: 0 it worked, 4 there was nothing to sort, 8 it failed
*
*  Each line is kept in a 132-byte place of its own: a halfword with
*  its length, then the text, padded with blanks. We never move those.
*  We keep a table with the address of each line and put that in order.
* ---------------------------------------------------------------------
SORT     START X'20000'
         DC    CL8'PROGRAM1'
         DC    A(FINISH-SORT)
         DC    A(BEGIN-SORT)
*
BEGIN    DS    0H
         LR    12,15
         USING BEGIN,12
         OC    0(4,1),BLANKS       The PARM text, in capitals
         CLC   0(4,1),DOWN
         BNE   START
         MVI   SWAPIF+1,X'40'      Change "branch if high" to "if low"
*
*  Read the lines. R7 = how many, R8 = place for the next line,
*  R9 = place for the next address in the table
*
START    SR    7,7
         L     8,ALINES
         L     9,ATABLE
READ     MVC   DDNAME,SYSIN
         LA    1,AREA
         SVC   4
         LTR   15,15
         BNZ   NOMORE
         C     7,MOST
         BNL   TOOMANY
         STH   0,0(,8)
         MVC   2(130,8),TEXT
         ST    8,0(,9)
         LA    7,1(,7)
         LA    8,132(,8)
         LA    9,4(,9)
         B     READ
NOMORE   C     15,FOUR             4 means the end of the lines
         BNE   DONE
         LTR   7,7
         BZ    EMPTY
*
*  Sort the table. Take each address in turn, and move it up past every
*  line that belongs after it.
*
         L     9,ATABLE            R9 = the one we are placing
         LR    6,7                 R6 = how many are left to place
PLACE    BCT   6,PLACE1
         B     WRITE
PLACE1   LA    9,4(,9)
         LR    5,9                 R5 = where it is now
         L     3,0(,5)             R3 = its line
MOVEUP   C     5,ATABLE
         BE    PLACED              It is at the top already
         LR    4,5
         S     4,FOUR              R4 = the place above
         L     2,0(,4)             R2 = the line there
         CLC   2(130,2),2(3)
SWAPIF   BC    2,SWAP              That line belongs after ours
         B     PLACED
SWAP     ST    2,0(,5)
         LR    5,4
         B     MOVEUP
PLACED   ST    3,0(,5)
         B     PLACE
*
*  Write them out in the new order
*
WRITE    L     9,ATABLE
         MVC   DDNAME,SYSOUT
         LR    6,7
PUT      L     3,0(,9)
         LH    0,0(,3)
         MVC   TEXT,2(3)
         LA    1,AREA
         SVC   5
         LTR   15,15
         BNZ   DONE
         LA    9,4(,9)
         BCT   6,PUT
         CVD   7,WORK
         MVC   COUNT,DIGITS
         ED    COUNT,WORK+4
         LA    1,MESSAGE
         LA    0,MSGLEN
         SVC   1
         SR    15,15
         B     DONE
EMPTY    LA    1,NOTHING
         LA    0,L'NOTHING
         SVC   1
         LA    15,4
         B     DONE
TOOMANY  LA    1,LIMIT
         LA    0,L'LIMIT
         SVC   1
         LA    15,8
DONE     SVC   0
*
WORK     DS    D
ALINES   DC    A(SORT+X'2000')     132 bytes for each line
ATABLE   DC    A(SORT+X'1800')     4 bytes for each address
MOST     DC    F'400'              Which is what fits in our 64K
FOUR     DC    F'4'
BLANKS   DC    CL4' '
DOWN     DC    CL4'DOWN'
SYSIN    DC    CL8'SYSIN'
SYSOUT   DC    CL8'SYSOUT'
DIGITS   DC    X'4020202020202120'
MESSAGE  DC    C'PTL003I SORT: LINES SORTED'
COUNT    DC    CL8' '
MSGLEN   EQU   *-MESSAGE
NOTHING  DC    C'PTL004W SORT: NOTHING TO SORT'
LIMIT    DC    C'PTL005E SORT: MORE THAN 400 LINES'
AREA     DS    0C                  What SVC 4 and SVC 5 want:
DDNAME   DS    CL8                   the name of a DD statement,
TEXT     DS    CL130                 then the text of the line
FINISH   DS    0D
         END   SORT
