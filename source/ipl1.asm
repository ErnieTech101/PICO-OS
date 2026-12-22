         TITLE 'MILESTONE 1 - IPL, RUN OUR OWN CODE, AND HALT'
* ---------------------------------------------------------------------
*  Original work. ESA/390, 31-bit. Runs on the bare machine.
*
*  Halt codes (the last word of the wait PSW):
*     600D  success: our code ran to the end
*     0BAD  a program check: our code had a bug
* ---------------------------------------------------------------------
IPL1     START 0
         USING IPL1,0              Low memory needs no base register
*
*  The first 24 bytes. IPL reads these from card 1 into address 0.
*
IPLPSW   DC    X'00080000',X'80000200'   Start at 200, 31-bit mode
IPLCCW1  DC    X'02000200',X'60000050'   Read card 2 into 200, go on
IPLCCW2  DC    X'02000250',X'20000050'   Read card 3 into 250, stop
*
*  Places in low memory that the hardware defines
*
         ORG   IPL1+X'68'
PGMNEW   DS    XL8                 Program-check new PSW
         ORG   IPL1+X'B8'
IPLSID   DS    F                   Identity of the device we IPLed from
*
*  Our program. IPL starts the machine here.
*
         ORG   IPL1+X'200'
ENTRY    DS    0H
         MVC   PGMNEW(8),BADPSW    From now on, a bug halts with 0BAD
         L     1,IPLSID            R1 = the IPL device's identity
         LA    2,1                 A little work to prove we are alive:
         LA    3,2                 R2 = 1, R3 = 2
         AR    2,3                 R2 should now be 3
         LPSW  GOODPSW             Halt, with 600D
*
         DS    0D
GOODPSW  DC    X'000A0000',X'0000600D'   Disabled wait: all is well
BADPSW   DC    X'000A0000',X'00000BAD'   Disabled wait: program check
         ORG   IPL1+X'2A0'         Two full cards of program, 200-29F
         END   IPL1
