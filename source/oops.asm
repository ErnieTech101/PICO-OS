         TITLE 'OOPS - A PROGRAM THAT MISBEHAVES'
* ---------------------------------------------------------------------
*  Try:  RUN OOPS         overwrite part of PICO/OS
*        RUN OOPS LOOP    run for ever (type EXT at Hercules to stop it)
*
*  Either way, PICO/OS should survive.
* ---------------------------------------------------------------------
OOPS     START X'20000'
         DC    CL8'PROGRAM1'
         DC    A(FINISH-OOPS)
         DC    A(BEGIN-OOPS)
*
BEGIN    DS    0H
         LR    12,15
         USING BEGIN,12
         LTR   0,0
         BNZ   LOOP
         LA    1,TRYING
         LA    0,L'TRYING
         SVC   1
         LA    3,X'100'
         SLL   3,4                 R3 = 1000, where PICO/OS lives
         MVC   0(8,3),ZEROS        The hardware should refuse this
         LA    1,OHNO
         LA    0,L'OHNO
         SVC   1                   We must never get here
         SVC   0
*
LOOP     LA    1,LOOPING
         LA    0,L'LOOPING
         SVC   1
FOREVER  B     FOREVER
*
ZEROS    DC    XL8'00'
TRYING   DC    C'This program now tries to overwrite PICO/OS.'
OHNO     DC    C'It worked, and it should not have!'
LOOPING  DC    C'This runs for ever. To stop it: PF3, or ext at Hercules.'
FINISH   DS    0D
         END   OOPS
