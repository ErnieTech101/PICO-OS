s=open('../m15/syscore.asm').read()
def r(o,n,c=1):
    global s
    assert s.count(o)==c,(s.count(o),o); s=s.replace(o,n)
DASH="* ---------------------------------------------------------------------\n"
p=open('rexadm.inc').read()
k=s.index("BTCORE "); b=s.rindex(DASH,0,s.rindex(DASH,0,k)); s=s[:b]+p+s[b:]
r("""PROMPT   CLI   JOBON,0 ""","""PROMPT   CLI   ENDHOOK,0           Is there a REXX program to go back
         BE    PROMPT2               to, or something to print?
         L     1,ASUBBACK
         BR    1
PROMPT2  CLI   JOBON,0 """)
r("SERVICES DC    A(SVCEND,SVCPRINT,SVCREAD,SVCTIME,SVCGET,SVCPUT)\n","SERVICES DC    A(SVCEND,SVCPRINT,SVCREAD,SVCTIME,SVCGET,SVCPUT)\n         DC    A(SVCCMD,SVCFILE,SVCPAPER,SVCTELL)\n")
r("ZERO     DC    F'0'\n","ZERO     DC    F'0'\nASUBBACK DC    A(SUBBACK)\n")
r("HALTING  DC    X'00' ","ENDHOOK  DC    X'00'               1 if PROMPT must go to SUBBACK\nSUBLEVEL DC    X'00'               Programs waiting for a command\nHALTING  DC    X'00' ")
r("         DC    CL8'RUN',A(CMDRUN)\n","         DC    CL8'RUN',A(CMDRUN)\n         DC    CL8'REXX',A(CMDREXX)\n")
r("         DC    CL44'RUN      Run a program: RUN name text'\n","         DC    CL44'RUN      Run a program: RUN name text'\n         DC    CL44'REXX     Run a REXX program: REXX name text'\n")
r("PICO/OS MILESTONE 15","PICO/OS MILESTONE 16",s.count("PICO/OS MILESTONE 15"))
r("""         LM    3,4,PRTREGS+12
         BAL   10,PRTTEXT
         BAL   11,PRTEJECT         Leave the paper at a new page
""","""         LM    3,4,PRTREGS+12
         MVC   PRTMORE,PRTCONT     Does it go on where it ended?
         BAL   10,PRTTEXT
         MVI   PRTMORE,0
         CLI   PRTKEEP,0           Will there be more?
         BNE   PRTBACK
         BAL   11,PRTEJECT         No: leave the paper at a new page
""")
r("PRTWORD  DC    F'0'\n","PRTWORD  DC    F'0'\nPRTKEEP  DC    X'00'               1 if PRTFILE will get more lines\nPRTCONT  DC    X'00'               1 if these are more lines\n")
r("DECKEND  L     11,DECKRET\n","DECKEND  L     1,ADECKERR          It returns if this is just the end\n         BALR  14,1\n         L     11,DECKRET\n")
r("ASUBBACK DC","ADECKERR DC    A(DECKERR)\nASUBBACK DC")
r("""         MVI   TREADY,1
         B     IORET
IOTERM3 ""","""         MVI   TREADY,1
         TM    IOOLD+1,X'01'       Did they leave a program running?
         BZ    IORET
         C     9,CURTERM
         BNE   IORET
         L     1,AKEYLOST          Then stop it
         BR    1
IOTERM3 """)
r("ASUBBACK DC","AKEYLOST DC    A(KEYLOST)\nASUBBACK DC")
r("""         MVC   1(79,4),BLANKS80
         BCTR  3,0
         EX    3,ADDMOVE
""","""         MVC   1(79,4),BLANKS80
         LA    1,1(,4)             R1 = where the text goes
         CLI   CENTER,0            On the first screen, center it
         BE    ADDLEFT
         LA    8,78
         SR    8,3
         BNP   ADDLEFT
         SRL   8,1
         AR    1,8
ADDLEFT  BCTR  3,0
         EX    3,ADDMOVE
""")
r("ADDMOVE  MVC   1(0,4),0(7)\n","ADDMOVE  MVC   0(0,1),0(7)\n")
r("""         BAL   10,SIZE
         BAL   10,SHOWASK
INITLOG""","""         BAL   10,SIZE
         BAL   10,WELCOME          Again, for the size it really has
         BAL   10,SHOWASK
INITLOG""")
r("""         MVI   ATTR,PLAIN
         LA    7,LOGO
         LA    8,NLOGO
""","""         MVI   ATTR,PLAIN
         LH    1,TNROWS            Leave half of the free lines above
         LA    0,NLOGO+2
         SR    1,0
         SRL   1,1
         STH   1,TROW
         MVI   CENTER,1
         LA    7,LOGO
         LA    8,NLOGO
""")
i=s.index("LOGO     DS    0CL50"); j=s.index("NLOGO    EQU",i)
s=s[:i]+"""LOGO     DS    0CL61
"""+"".join("         DC    CL61'"+l+"'\n" for l in [" "*8+x for x in [
"PPPP   III   CCC   OOO      /   OOO    SSSS",
"P   P   I   C   C O   O    /   O   O  S",
"PPPP    I   C     O   O   /    O   O   SSS",
"P       I   C   C O   O  /     O   O      S",
"P      III   CCC   OOO  /       OOO   SSSS"]]+[" ","Personal Interactive Control Operating System for IBM ESA/390"," "])+s[j:]
r("""         BAL   10,ADDROW
         L     10,WELRET
""","""         BAL   10,ADDROW
         MVI   CENTER,0
         L     10,WELRET
""")
r("""         LA    3,L'OFFMSG
         BAL   10,ADDROW
""","""         LA    3,L'OFFMSG
         MVI   CENTER,1
         BAL   10,ADDROW
         MVI   CENTER,0
""")
r("MOVED    DC    X'00'\n","MOVED    DC    X'00'\nCENTER   DC    X'00'               1 to center what ADDROW adds\n")
open('syscore.asm','w').write(s)
