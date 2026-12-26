s=open('../m16/syscore.asm').read()
def r(o,n,c=1):
    global s
    assert s.count(o)==c,(s.count(o),o); s=s.replace(o,n)
DASH="* ---------------------------------------------------------------------\n"
i=s.index("CMDEXPL  MVC"); j=s.index(DASH,i); a=s.rindex("         B     ",0,i); a=s.index("\n",a)+1
print(s[a:i]); s=s[:a]+"*\n"+s[j:]
k=s.index("BTCORE "); b=s.rindex(DASH,0,s.rindex(DASH,0,k)); s=s[:b]+open('expadm.inc').read()+s[b:]
i=s.index("UNKNOWN  LA    2"); j=s.index("RUNCMD   L",i)
s=s[:i]+"UNKNOWN  L     1,AEXPUNKN          Say so, or whom it is for\n         BR    1\n"+s[j:]
r("ASUBBACK DC","AEXPUNKN DC    A(EXPUNKN)\nASUBBACK DC")
i=s.index("EXPLUSEM DC"); s=s[:i]+s[s.index("\n",i)+1:]
r("GOODBYE  DC    C'PCR003I GOODBYE'","GOODBYE  DC    C'PCR003I GOODBYE. THE CODE 600D MEANS THAT ALL IS WELL'")
r("HINT     DC    C'PCN001I START EVERY LINE WITH /  TYPE /HELP FOR HELP'","HINT     DC    C'PCN001I WITH A / IT GOES TO PICO/OS, LIKE:  /HELP'\nHINT2    DC    C'PCN002I WITHOUT / IT GOES TO HERCULES, LIKE:  IPL 120'")
r("""         LA    3,L'HINT
         BAL   10,TELL
""","""         LA    3,L'HINT
         BAL   10,TELL
         LA    2,HINT2-MSGS
         LA    3,L'HINT2
         BAL   10,TELL
""")
r("         LPSW  BADPSW              The system failed: halt with 0BAD\n","""         L     2,AFAILED           The system failed: say so, and halt
         LA    3,L'FAILED            with code 0BAD
         BAL   10,PANIC
         LPSW  BADPSW
""")
r("AEXPUNKN DC","AFAILED  DC    A(FAILED)\nAEXPUNKN DC")
r("NOEXPLM  DC","FAILED   DC    C'PCR901S PICO/OS FAILED, AND STOPS WITH CODE 0BAD. IPL AGAIN'\nNOEXPLM  DC")
r("CL44'EXPLAIN  Explain a message: EXPLAIN PCR002'","CL44'EXPLAIN  Explain a word: EXPLAIN TOPICS'")
r("         DC    CL44'HALT     Stop the system'\n","""         DC    CL44'HALT     Stop the system'
         DC    CL44'These go to Hercules, without the slash:'
         DC    CL44'ipl 120  Start PICO/OS from its disk'
         DC    CL44'ipl 00c  Start it from its card deck'
         DC    CL44'devinit  Fill the reader: EXPLAIN DEVINIT'
         DC    CL44'ext      Stop a program or a job'
         DC    CL44'quit     Leave Hercules, after HALT'
""")
r("         LA    1,SUBSAVE\n","         L     1,ASUBSAVE\n",2)
r("SUBSAVE  DC    320X'00'            4 programs: registers, PSW, LASTID\n","")
r("USERMEM  EQU","SUBSAVE  EQU   X'F000'             Programs that wait for a command:\n*                                    registers, PSW, LASTID\nUSERMEM  EQU")
r("ASUBBACK DC","ASUBSAVE DC    A(SUBSAVE)\nASUBBACK DC")

# ---- the logon screen: nothing typed is echoed there, and it goes away
r("""         BAL   10,GETTEXT
         B     CMDGOT
CMDLOG1 ""","""         BAL   10,GETTEXT
         B     CMDLOG3
CMDLOG1 """)
r("""         CLI   KEY,KEYENTER        A name
         BNE   CMDGOT
""","""         CLI   KEY,KEYENTER        A name
         BNE   CMDLOG3
""")
r("""CMDLOG3  ST    3,TERMREGS+12
         B     CMDEXIT
""","""CMDLOG3  ST    3,TERMREGS+12
         CLI   TON,1
         BE    CMDEXIT
         BAL   10,WELCOME          Without any earlier message
         B     CMDEXIT
""")
r("""TASKSHOW DS    0H
         BAL   10,SHOWASK
""","""TASKSHOW LH    1,THINT             Is this the logon screen? Then say
         LTR   1,1                   what we want, below the logo
         BZ    TASKASK
         LH    6,TROW
         STH   1,TROW
         MVI   ATTR,PLAIN
         MVI   CENTER,1
         L     7,AMSGS
         LA    7,TERMHINT-MSGS(,7)
         LA    3,L'TERMHINT
         CLI   TLOG,0
         BE    TASKHINT
         LA    7,ECHO              A password: say whose
         MVC   ECHO(6),TASKUSER
         MVC   ECHO+6(9),TUSER     A blank comes after it
         LA    1,ECHO+6
         LA    3,6
TASKLEN  CLI   0(1),C' '
         BE    TASKHINT
         LA    1,1(,1)
         BCT   3,TASKLEN
TASKHINT BAL   10,ADDROW
         STH   6,TROW
         MVI   CENTER,0
TASKASK  BAL   10,SHOWASK
""")
r("""         LA    3,6
TASKLEN  CLI   0(1),C' '
         BE    TASKHINT
         LA    1,1(,1)
         BCT   3,TASKLEN
""","""         LA    3,6                 R3 = the length of it all
TASKLEN  CLI   0(1),C' '
         BE    TASKHINT
         LA    1,1(,1)
         LA    3,1(,3)
         B     TASKLEN
""")
r("""HELPWORD DC    C'HELP'
""","""HELPWORD DC    C'HELP'
TASKUSER DC    C'USER: '
""")
r("""PUTSCRN  DS    0H
""","""PUTSCRN  CLI   TON,1               Just logged on? Then the logo goes
         BNE   PUTSCRN2
         OC    THINT,THINT
         BE    PUTSCRN2
         BAL   10,WIPE
PUTSCRN2 DS    0H
""")
r("""PUTFITS  STM   7,8,PUTREGS
         BAL   10,ADDROW
""","""PUTFITS  STM   7,8,PUTREGS
         MVC   CENTER,THINT+1      Center it on the logon screen
         BAL   10,ADDROW
         MVI   CENTER,0
""")
r("""WIPE     XC    TROW,TROW
""","""WIPE     XC    TROW,TROW
         XC    THINT,THINT
""")
r("""         LR    7,2
         BAL   10,ADDROW
         L     7,AMSGS
         LA    7,TERMHINT-MSGS(,7)
         LA    3,L'TERMHINT
         BAL   10,ADDROW
         MVI   CENTER,0
""","""         LR    7,2
         BAL   10,ADDROW
         MVI   CENTER,0
         LH    1,TROW              TASKSHOW fills this line. Messages
         STH   1,THINT               come below it, after an empty one.
         LA    1,2(,1)
         STH   1,TROW
""")
r("""TFILL    DS    X                   1 to fill in the last command
""","""TFILL    DS    X                   1 to fill in the last command
         DS    X
THINT    DS    H                   On the logon screen, the line that
*                                    says what to type. Zero elsewhere.
""")
r("""         LA    2,USRMSET
         LA    3,L'USRMSET
         BAL   10,TELLABS
         CLI   TON,1               They only wanted another password
         BNE   USRIN
""","""         SR    4,4
         IC    4,TON
         MVI   TON,1
         LA    2,USRMSET
         LA    3,L'USRMSET
         BAL   10,TELLABS
         LTR   4,4                 They only wanted another password?
         BZ    USRIN
""")
# the logon screen is known by THINT, so CENTER can go
for l in ("         MVI   CENTER,0\n","         MVC   CENTER,THINT+1      Center it on the logon screen\n"):
    s=s.replace(l,"")
r("""         STH   1,TROW
         MVI   CENTER,1
         LA    7,LOGO
""","""         STH   1,TROW
         MVI   THINT+1,1           This is the logon screen
         LA    7,LOGO
""")
s=s.replace("         MVI   CENTER,1\n","")
r("         CLI   CENTER,0            On the first screen, center it","         CLI   THINT+1,0           On the logon screen, center it")
r("         OC    THINT,THINT","         CLI   THINT+1,0")
r("CENTER   DC    X'00'               1 to center what ADDROW adds\n","")
r("""         BAL   10,WELCOME          Without any earlier message
         B     CMDEXIT
CMDCLEAR""","""         BAL   10,WELCOME          Without any earlier message
CMDEXIT  L     14,TERMRET
         BR    14
CMDCLEAR""")
r("""         BAL   10,PUTECHO
         BAL   10,SHOWRUN
CMDEXIT  L     14,TERMRET
""","""         BAL   10,PUTECHO
         BAL   10,SHOWRUN
         L     14,TERMRET
""")
r("""*     Uses: R1, R2
*
WIPE ""","""*     Uses: R1, R7
*
WIPE """)
r("         LA    2,MAXROWS\nWIPEROW","         LA    7,MAXROWS\nWIPEROW")
r("         BCT   2,WIPEROW","         BCT   7,WIPEROW")
open('syscore.asm','w').write(s)
