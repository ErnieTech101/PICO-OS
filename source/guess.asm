         TITLE 'GUESS - A NUMBER GAME FOR PICO/OS'
* ---------------------------------------------------------------------
*  Try:  RUN GUESS
*
*  It thinks of a number from 1 to 100, and you find it. A period on
*  its own gives up. The return code is the number of guesses, or zero
*  if you gave up.
* ---------------------------------------------------------------------
GUESS    START X'20000'
         DC    CL8'PROGRAM1'
         DC    A(FINISH-GUESS)
         DC    A(BEGIN-GUESS)
*
BEGIN    DS    0H
         LR    12,15
         USING BEGIN,12
*
*  Pick a number: divide part of the clock by 100, keep the remainder
*
         STCK  CLOCK
         L     3,CLOCK+4
         SRL   3,12                These bits change every microsecond
         SR    2,2
         D     2,HUNDRED
         LA    7,1(,2)             R7 = the secret number, 1 to 100
         SR    8,8                 R8 = guesses so far
*
         LA    1,INTRO
         LA    0,L'INTRO
         SVC   1
*
ASK      LA    1,PROMPT
         LA    0,L'PROMPT
         SVC   1
         LA    1,ANSWER
         SVC   2                   R0 = length of the answer
         LTR   5,0                 R5 = characters left
         BZ    ASK
         CLI   ANSWER,C'.'
         BE    GIVEUP
*
*  Turn the answer into a number
*
         LA    4,ANSWER            R4 = next character
         SR    3,3                 R3 = the number so far
DIGIT    CLI   0(4),C'0'
         BL    BADNUM
         CLI   0(4),C'9'
         BH    BADNUM
         MH    3,TEN
         SR    1,1
         IC    1,0(,4)
         N     1,LOWBITS           The digit 7 is F7, so keep the 7
         AR    3,1
         C     3,HUNDRED
         BH    BADNUM
         LA    4,1(,4)
         BCT   5,DIGIT
         LTR   3,3
         BZ    BADNUM
*
         LA    8,1(,8)
         CR    3,7
         BE    RIGHT
         BL    LOW
         LA    1,TOOHIGH
         LA    0,L'TOOHIGH
         B     TELL
LOW      LA    1,TOOLOW
         LA    0,L'TOOLOW
         B     TELL
BADNUM   LA    1,HINT
         LA    0,L'HINT
TELL     SVC   1
         B     ASK
*
RIGHT    LA    1,WELLDONE
         LA    0,L'WELLDONE
         SVC   1
         LR    15,8                Return code = number of guesses
         SVC   0
*
GIVEUP   CVD   7,CLOCK
         UNPK  SECRET,CLOCK
         OI    SECRET+2,C'0'
         LA    1,ITWAS
         LA    0,ITWASLEN
         SVC   1
         SR    15,15
         SVC   0
*
CLOCK    DS    D
HUNDRED  DC    F'100'
LOWBITS  DC    X'0000000F'
TEN      DC    H'10'
INTRO    DC    C'I am thinking of a number from 1 to 100.'
PROMPT   DC    C'Your guess? Type it like /50, or /. to give up.'
TOOHIGH  DC    C'Too high.'
TOOLOW   DC    C'Too low.'
HINT     DC    C'Please type a number from 1 to 100, such as /50.'
WELLDONE DC    C'That is it! The return code is your number of guesses.'
ITWAS    DC    C'It was '
SECRET   DC    CL3' '
ITWASLEN EQU   *-ITWAS
ANSWER   DS    CL80
FINISH   DS    0D
         END   GUESS
