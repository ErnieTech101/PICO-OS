BIG      START X'20000'
         DC    CL8'PROGRAM1'
         DC    A(FINISH-BIG)
         DC    A(BEGIN-BIG)
BEGIN    DS    0H
         LR    12,15
         USING BEGIN,12
         LA    7,1
NEXT     CVD   7,WORK
         UNPK  TEXT(5),WORK
         OI    TEXT+4,C'0'
         MVC   DDNAME,A
         LA    1,LINE
         LA    0,130
         SVC   5
         MVC   DDNAME,B
         LA    1,LINE
         LA    0,9
         SVC   5
         LA    7,1(,7)
         C     7,MOST
         BNH   NEXT
         LTR   6,6
         DC    H'0'
WORK     DS    D
MOST     DC    F'3000'
A        DC    CL8'A'
B        DC    CL8'B'
LINE     DS    0C
DDNAME   DS    CL8
TEXT     DC    CL130' '
         ORG   TEXT+5
         DC    125C'x'
FINISH   DS    0D
         END   BIG
