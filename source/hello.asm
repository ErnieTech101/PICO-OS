         TITLE 'HELLO - A FIRST PROGRAM FOR PICO/OS'
* ---------------------------------------------------------------------
*  Try:  RUN HELLO        or  RUN HELLO any text you like
*
*  What a program is given when it starts
*     R0   length of the text typed after its name (zero if none)
*     R1   address of that text
*     R14  where to go when it has finished
*     R15  its own starting address
*
*  What it can ask PICO/OS to do
*     SVC 0   finish. R15 = return code, 0 to 4095
*     SVC 1   print a line. R1 = its address, R0 = its length
*     SVC 2   read a line. R1 = an 80-byte area. R0 = length typed
*     SVC 3   get the day, date and time. R1 = a 30-byte area
* ---------------------------------------------------------------------
HELLO    START X'20000'            Programs always run at 20000
         DC    CL8'PROGRAM1'       These 16 bytes start every program
         DC    A(FINISH-HELLO)     Its length
         DC    A(BEGIN-HELLO)      Where it starts
*
BEGIN    DS    0H
         LR    12,15               R12 = our base register
         USING BEGIN,12
         LR    5,0                 Keep the text we were given
         LR    6,1
*
         LA    1,GREET
         LA    0,L'GREET
         SVC   1                   Print the greeting
*
         LA    1,NOW
         SVC   3                   Ask for the time
         LA    1,TIMELINE
         LA    0,TIMELEN
         SVC   1                   Print it
*
         LTR   5,5                 Were we given any text?
         BZ    DONE
         LA    1,YOUSAID
         LA    0,L'YOUSAID
         SVC   1
         LR    1,6
         LR    0,5
         SVC   1                   Print it back
*
DONE     SR    15,15               Return code zero: all is well
         SVC   0                   Finish
*
GREET    DC    C'Hello from a program.'
TIMELINE DC    C'PICO/OS says it is '
NOW      DC    CL30' '
TIMELEN  EQU   *-TIMELINE
YOUSAID  DC    C'You typed:'
FINISH   DS    0D
         END   HELLO
