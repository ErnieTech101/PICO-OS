         TITLE 'SYSTOOL COPY - COPY LINES FROM ONE PLACE TO ANOTHER'
* ---------------------------------------------------------------------
*  Runs in a job. It copies every line of the DD statement SYSIN to the
*  DD statement SYSOUT, and says how many there were.
*
*  Return codes: 0 it worked, 4 there was nothing to copy, 8 it failed
* ---------------------------------------------------------------------
COPY     START X'20000'
         DC    CL8'PROGRAM1'
         DC    A(FINISH-COPY)
         DC    A(BEGIN-COPY)
*
BEGIN    DS    0H
         LR    12,15
         USING BEGIN,12
         SR    7,7                 R7 = lines copied
*
NEXT     MVC   DDNAME,SYSIN        Get a line. R0 is set to its length.
         LA    1,LINE
         SVC   4
         LTR   15,15
         BNZ   NOMORE
         MVC   DDNAME,SYSOUT       Put it, with the same length
         SVC   5
         LTR   15,15
         BNZ   DONE                R15 is 8, a good return code for us
         LA    7,1(,7)
         B     NEXT
*
NOMORE   C     15,FOUR             4 means the end of the lines
         BNE   DONE
         LTR   7,7
         BZ    EMPTY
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
DONE     SVC   0
*
WORK     DS    D
FOUR     DC    F'4'
SYSIN    DC    CL8'SYSIN'
SYSOUT   DC    CL8'SYSOUT'
DIGITS   DC    X'4020202020202120'
MESSAGE  DC    C'PTL001I COPY: LINES COPIED'
COUNT    DC    CL8' '
MSGLEN   EQU   *-MESSAGE
NOTHING  DC    C'PTL002W COPY: NOTHING TO COPY'
LINE     DS    0C                  What SVC 4 and SVC 5 want:
DDNAME   DS    CL8                   the name of a DD statement,
TEXT     DS    CL130                 then the text of the line
FINISH   DS    0D
         END   COPY
