s=open('../m18/syscore.asm').read()
def r(o,n,c=1):
    global s
    assert s.count(o)==c,(s.count(o),o); s=s.replace(o,n)
r("MILESTONE 18","MILESTONE 19")
# PF4 cleans the screen (and so does Clear, where there is one)
r("KEYPF3   EQU   X'F3'\n","KEYPF3   EQU   X'F3'\nKEYPF4   EQU   X'F4'\nKEYPA1   EQU   X'6C'\n")
r("""CMDCLEAR CLI   KEY,KEYCLEAR
         BNE   CMDPF1
""","""CMDCLEAR CLI   KEY,KEYPF4
         BE    CMDWIPE
         CLI   KEY,KEYCLEAR        Some keyboards have this one, too
         BNE   CMDPF1
CMDWIPE  DS    0H
""")
r("""GETCLEAR CLI   KEY,KEYCLEAR
         BNE   GETENTER
""","""GETCLEAR CLI   KEY,KEYPF4
         BE    GETWIPE
         CLI   KEY,KEYCLEAR
         BNE   GETENTER
GETWIPE  DS    0H
""")
r("CL48'PF12 = Last command   Clear = Wipe screen'","CL48'PF4 = Clear screen   PF12 = Last command'")
r("To stop a program: Reset, then PA1'","PF3 = Stop the program'")
# PF3 stops a program. For that the keyboard must not stay locked, so a
# second after the last key, if a program still runs, we unlock it.
r("""         LA    3,L'ISTEXT
         B     SAYDONE
*
""","""         LA    3,L'ISTEXT
         B     SAYDONE
*
*  A key was pressed at the terminal of a program that is running, or it
*  is a second since the last one. USERREGS and USERPSW hold the program.
*
PROGKEY  LA    1,TERMSTOP-TERMADM
         B     PROGTERM
PROGTIME LA    1,TERMOPEN-TERMADM
PROGTERM BAL   14,TERMGO           R3 = 1 to stop the program
         LTR   3,3
         BNZ   EXTSTOP
         B     RESUME
*
""")
r("""         LCTL  0,0,CR0KEY
         SSM   KEYON
         SSM   DISABLED
RESUME   L     9,CURTERM ""","""         LCTL  0,0,CR0KEY
         SSM   KEYON
         SSM   DISABLED
RESUME   LCTL  0,0,CR0PROG
         L     9,CURTERM """)
r("""         CLI   TATTN-TERM(9),0
         BNE   EXTATTN
RESUME2""","""         CLI   TATTN-TERM(9),0
         BNE   PROGKEY
RESUME2""")
r("""         C     9,CURTERM           From this terminal? Then stop it.
         BE    EXTATTN
""","""         C     9,CURTERM           From this terminal? Then see which
         BNE   IOMORE
         MVC   USERREGS(64),IOSAVE
         MVC   USERPSW,IOOLD
         B     PROGKEY
""")
r("""         MVI   ALARM,1
         NI    EXTOLD,X'FE' ""","""         TM    EXTOLD+1,X'01'      During a program?
         BZ    EXTALARM
         MVC   USERREGS(64),REGSAVE
         MVC   USERPSW,EXTOLD
         B     PROGTIME
EXTALARM MVI   ALARM,1
         NI    EXTOLD,X'FE' """)
r("""EXTATTN  MVI   TATTN-TERM(9),0
EXTSTOP ""","""EXTSTOP """)
r("CR0KEY   DC    X'00000040'         Only the interrupt key may interrupt\n","CR0KEY   DC    X'00000040'         Only the interrupt key may interrupt\nCR0PROG  DC    X'00000840'         That key, or the alarm\n")
r("""KEYREAD  MVI   TATTN,0
""","""KEYREAD  MVI   TATTN,0
         STCK  STOPWORK            Pressing a key locks the keyboard. See
         L     1,STOPWORK            TERMOPEN for what happens then.
         LA    1,1(,1)
         ST    1,STOPWORK
         SCKC  STOPWORK
""")
r("""*
*  TERMFULL: show a screen""","""*
*  TERMSTOP: a key was pressed while a program is running
*     Out:  R3 = 1 if it says stop, and otherwise 0
*  TERMOPEN: a program has been running for a second. Unlock the keyboard,
*  so that there is a way to stop it.
*     Out:  R3 = 0
*
TERMSTOP ST    14,TERMRET
         BAL   10,GETKEY
         LA    3,1
         ST    3,TERMREGS+12
         CLI   KEY,KEYPF3
         BE    STOPEXIT
         CLI   KEY,KEYPA1
         BE    STOPEXIT
         B     STOPOPEN
TERMOPEN ST    14,TERMRET
STOPOPEN SR    3,3
         ST    3,TERMREGS+12
         SCKC  NEVER               No more alarms until the next key
         L     9,CURTERM
         LTR   9,9
         BZ    STOPEXIT            The console needs no unlocking
         L     6,ATERMOUT
         MVI   0(6),UNLOCK
         MVI   OUTCCW,X'01'        Write nothing but that
         LA    6,1(,6)
         BAL   10,SEND
STOPEXIT L     14,TERMRET
         BR    14
*
*  TERMFULL: show a screen""")
r("ASKTIME  DC    XL8'00'\n","ASKTIME  DC    XL8'00'\nSTOPWORK DC    XL8'00'\nNEVER    DC    8X'FF'\n")
# PF1 is F1
r("C'PCR009W THE OPERATOR STOPPED THE PROGRAM'","C'PCR009W THE PROGRAM WAS STOPPED'")
r("013WSTOPPED BY THE OPERATOR'","013WSTOPPED ON REQUEST'")
r("PTM005E LOGOFF IS FOR A 3270. HERE, USE /HALT'\n","PTM005E LOGOFF IS FOR A 3270. HERE, USE /HALT'\nPFMSG    DC    C'PTM006I PF1 TO PF12 ARE THE KEYS F1 TO F12 ON YOUR PC'\n")
r("""         BAL   10,TELLABS
         LTR   4,4                 They only""","""         BAL   10,TELLABS
         LTR   4,4
         BNZ   USRAGAI3
         LA    2,PFMSG-MSGS        The first time here
         LA    3,L'PFMSG
         BAL   10,TELL
USRAGAI3 LTR   4,4                 They only""")
r("""         LA    4,L'HELPTEXT(,4)
         BCT   5,HELPNEXT
         B     PROMPT
""","""         LA    4,L'HELPTEXT(,4)
         BCT   5,HELPNEXT
         CLC   CURTERM,ZERO
         BE    PROMPT
         LA    2,PFMSG-MSGS
         LA    3,L'PFMSG
         B     SAYDONE
""")
# PICO/OS does not speak in the first person
r('I EXPECTED A JOB, EXEC OR DD STATEMENT','THIS IS NOT A JOB, EXEC OR DD STATEMENT')
r('I DO NOT KNOW WHAT COMES AFTER EXEC OR DD','WHAT COMES AFTER EXEC OR DD IS NOT VALID')
r('AFTER THE NAME I KNOW ONLY CHECK AND EXPLAIN','AFTER THE NAME, USE ONLY CHECK OR EXPLAIN')
r('I have read the whole job. It is correct, so I start.','The whole job has been read. It is correct, so it starts now.')
r(' steps. I do them one after the other.',' steps. They run one after the other.')
r("C'I skip the step '","C'Step '")
r("C', because something went wrong before it.'","C' is skipped, because something went wrong before it.'")
r("C'. It is only for when something has gone wrong.'","C' is skipped. It is only for when something has gone wrong.'")
r('I copy it into memory, and let it run until it ends.','It is copied into memory, and runs until it ends.')
r('. That is a warning, but I can go on.','. That is a warning, but the job can go on.')
r('This step was cut short, so I count it as failed.','This step was cut short, so it counts as failed.')
r('Now I run only steps with WHEN=FAILED or WHEN=ALWAYS.','Only steps with WHEN=FAILED or WHEN=ALWAYS run from here on.')
r('TO SEE WHAT I CAN EXPLAIN','FOR A LIST OF WORDS')
r("X6       DC    C'I found '\n",'')
r("X6A      DC    C' on the disk: '","X6A      DC    C' was found on the disk: '")
r("         LA    2,X6\n         LA    3,L'X6\n         BAL   11,XTEXT\n         LA    2,FILENAME\n",'         LA    2,FILENAME\n')
for a,b in [('I AM WORKING', 'THE MACHINE IS WORKING'), ('I AM WAITING', 'THE MACHINE IS WAITING'), ('MAY NOT INTERRUPT ME', 'MAY NOT INTERRUPT'), ('MAY INTERRUPT ME', 'MAY INTERRUPT'), ('  I AM THE SYSTEM         AND MAY DO ANYTHING', '  SYSTEM MODE             ANYTHING IS ALLOWED'), ('  I AM A PROGRAM          AND MAY DO LESS', '  PROGRAM MODE            LESS IS ALLOWED')]:
    assert a in s,a; s=s.replace(a,b)
r("         LA    2,48(,6)            and if it is 1\n         LA    3,46\n","         LA    2,50(,6)            and if it is 1\n         LA    3,48\n")
r("         LA    6,94(,6)\n         BCT   7,EXPDEC1","         LA    6,98(,6)\n         BCT   7,EXPDEC1")
r("(*-EXPTAB)/94","(*-EXPTAB)/98")
i=s.index('EXPTAB   DC'); j=s.index('NEXPTAB  EQU'); s=s[:i]+s[i:j].replace('CL46','CL48')+s[j:]
# Colors: cyan, and white for what is bright or can be typed
r("TERMIN   EQU   X'99000'            What a 3270 sends to us\n","TERMIN   EQU   X'99000'            What a 3270 sends to us\nTERMCOL  EQU   X'94000'            TERMOUT again, with colors added\n")
r("""*     Uses: R1, R2, R6, R14
*
SEND     CLI   TREADY,0            Someone else may be there now
         BNE   SENDNONE
         S     6,ATERMOUT
         STH   6,OUTCCW+6
""","""*     Uses: R1, R2, R6, R14
*
*  The orders in TERMOUT say only where a field starts, and if one can
*  type in it. If the terminal has colors, SEND makes a copy in TERMCOL
*  that also gives each field its color: white if it is bright or one
*  can type in it, and cyan for the rest.
*
SEND     CLI   TREADY,0            Someone else may be there now
         BNE   SENDNONE
         L     1,ATERMOUT
         LR    2,1
         CLI   TCOLOR,0
         BE    SENDPLAI
         L     2,ATERMCOL
SENDCOL1 CR    1,6
         BNL   SENDCOL4
         CLI   0(1),X'1D'          Does a field start here?
         BE    SENDCOL2
         MVC   0(1,2),0(1)
         LA    1,1(,1)
         LA    2,1(,2)
         B     SENDCOL1
SENDCOL2 MVC   0(6,2),CYAN         The same field, but with a color
         MVC   3(1,2),1(1)
         CLI   1(1),NUMHERE        The editor's line numbers
         BE    SENDCOL3
         TM    1(1),X'20'
         BZ    *+12                One can type here
         TM    1(1),X'08'
         BZ    *+8
         MVI   5(2),X'F7'          White
SENDCOL3 LA    1,2(,1)
         LA    2,6(,2)
         B     SENDCOL1
SENDCOL4 LR    6,2
         L     2,ATERMCOL
SENDPLAI SR    6,2
         STH   6,OUTCCW+6
         STCM  2,7,OUTCCW+1
""")
r("ASKSIZE  DC    X'000501FF02'\n","ASKSIZE  DC    X'000501FF02'\nCYAN     DC    X'2902C0F042F5'     Start a field, with two properties\n")
r("ATERMOUT DC    A(TERMOUT)\n","ATERMOUT DC    A(TERMOUT)\nATERMCOL DC    A(TERMCOL)\n")
r("TNEW     DS    XL40                A new password, not yet confirmed\n","TNEW     DS    XL40                A new password, not yet confirmed\nTCOLOR   DS    X                   1 if it can show colors\n")
r("""*  SIZE: ask the terminal how many lines it can show
*     Out:  TNROWS
""","""*  SIZE: ask the terminal how many lines it can show, and if it has
*  colors
*     Out:  TNROWS, TCOLOR
""")
r("         MVC   TNROWS,HNROWS\n         MVI   TATTN,0\n","         MVC   TNROWS,HNROWS\n         MVI   TCOLOR,0\n         MVI   TATTN,0\n")
r("""*  and what it is about. 81 again is the size of the screen.
""","""*  and what it is about. 81 again is the size of the screen, and 86 is
*  about colors.
""")
r("""         BE    SIZEGOT
         MVC   HALFWORK,0(1)
""","""         BE    SIZEGOT
         CLC   2(2,1),COLRMARK
         BNE   SIZENEXT
         MVI   TCOLOR,1
SIZENEXT MVC   HALFWORK,0(1)
""")
r("SIZEMARK DC    X'8181'\n","SIZEMARK DC    X'8181'\nCOLRMARK DC    X'8186'\n")
r("""         CLC   HALFWORK,H80
         BNE   SIZEEXIT
         MVC   HALFWORK,8(1)       Lines
         LH    1,HALFWORK
         S     1,FOUR
         CH    1,HNROWS
         BNH   SIZEEXIT
         CH    1,HMAXROWS
         BNH   SIZESET
         LH    1,HMAXROWS
SIZESET  STH   1,TNROWS
""","""         CLC   HALFWORK,H80
         BNE   SIZENEXT
         MVC   HALFWORK,8(1)       Lines
         LH    2,HALFWORK
         S     2,FOUR
         CH    2,HNROWS
         BNH   SIZENEXT
         CH    2,HMAXROWS
         BNH   SIZESET
         LH    2,HMAXROWS
SIZESET  STH   2,TNROWS
         B     SIZENEXT
""")
r("EDDRAW7  MVI   0(6),X'1D'\n         MVI   1(6),TYPEHERE\n","EDDRAW7  MVI   0(6),X'1D'\n         MVI   1(6),NUMHERE\n")
r("TYPEHERE EQU   X'40'               Attribute: one can type here\n","TYPEHERE EQU   X'40'               Attribute: one can type here\nNUMHERE  EQU   X'C0'               The same, but SEND makes it cyan\n")
r('         LA    7,LOGO\n','         L     7,ALOGO\n')
r('ATERMCOL DC    A(TERMCOL)\n','ATERMCOL DC    A(TERMCOL)\nALOGO    DC    A(LOGO)\n')
open('syscore.asm','w').write(s)
