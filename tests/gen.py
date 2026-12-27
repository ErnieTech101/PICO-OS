s=open('../m19/syscore.asm').read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a); s=s.replace(a,b)
r("MILESTONE 19","MILESTONE 20")
# Each terminal, and the console, has a last message of its own
r("CURTERM  DC    F'0'                Who we work for: zero, the console\n","""CURTERM  DC    F'0'                Who we work for: zero, the console
LASTOWN  DC    F'0'                Whose last message is in LASTID, and
LASTCON  DC    CL8' '                where that of the console waits
""")
r("""         L     7,AUSERADM
         MVC   OWNER,COWNER
         LA    4,MSGLINE           R4 = where the next letter goes
         L     9,CURTERM
         LTR   9,9
         BZ    USRNOTE             The console
""","""         L     7,AUSERADM
         MVC   OWNER,COWNER
         LA    4,MSGLINE           R4 = where the next letter goes
         L     9,LASTOWN           EXPLAIN alone is about the last message
         LTR   9,9                   that was seen here. Put away that of
         BZ    USRLAST1              the last device, and get our own.
         MVC   TLASTID,LASTID
         B     *+10
USRLAST1 MVC   LASTCON,LASTID
         L     9,CURTERM
         ST    9,LASTOWN
         MVC   LASTID,LASTCON
         LTR   9,9
         BZ    USRNOTE             The console
         MVC   LASTID,TLASTID
         CLI   TON,1
         BE    *+10
         MVC   LASTID,BLANKS       A new user begins with a clean slate
""")
r("         MVC   TUSER(9),BLANKS\n         MVC   TNROWS,HNROWS\n","         MVC   TUSER(9),BLANKS\n         MVC   TLASTID,BLANKS\n         MVC   TNROWS,HNROWS\n")
r("TCOLOR   DS    X                   1 if it can show colors\n","TCOLOR   DS    X                   1 if it can show colors\nTLASTID  DS    CL8                 LASTID, while others are at work\n")
r("""KEYLOST  XC    CURTERM,CURTERM
""","""KEYLOST  XC    CURTERM,CURTERM
         XC    LASTOWN,LASTOWN
""")
r("""         MVC   JWORD,LASTID        Nothing: take the last message
         CLI   JWORD,C' '
         BNE   EXPMSG
""","""         MVC   JWORD,LASTID        Nothing: take the last message
         CLI   JWORD,C' '
         BE    EXPLIST
         LA    2,EXPLAST
         LA    3,L'EXPLAST
         BAL   10,PRINT
         B     EXPMSG
EXPLIST  DS    0H
""")
r("EXPMORE  DC ","EXPLAST  DC    C'THE LAST WARNING OR ERROR HERE WAS:'\nEXPMORE  DC ")
r("SHOWRUN  LA    1,LEGRUN\n","SHOWRUN  L     1,ALEGRUN\n")
r("         LA    1,LEGHALT\n","         L     1,ALEGHALT\n")
r("ALOGO    DC    A(LOGO)\n","ALOGO    DC    A(LOGO)\nALEGRUN  DC    A(LEGRUN)\nALEGHALT DC    A(LEGHALT)\n")
# SYSSTAT, PROFILE and RENAME
inc=open('infoadm.inc').read()
h="* ---------------------------------------------------------------------\n*  USERADM: User Administration\n"
r(h,inc+h)
r("         DC    CL8'DELETE',A(CMDDEL)\n","         DC    CL8'DELETE',A(CMDDEL)\n         DC    CL8'RENAME',A(CMDREN)\n")
r("         DC    CL8'USER',A(CMDUSER)\n","         DC    CL8'USER',A(CMDUSER)\n         DC    CL8'PROFILE',A(CMDPROF)\n         DC    CL8'SYSSTAT',A(CMDSTAT)\n")
r("         DC    CL44'DELETE   Delete a file: DELETE name'\n","         DC    CL44'DELETE   Delete a file: DELETE name'\n         DC    CL44'RENAME   Rename a file: RENAME old new'\n")
r("         DC    CL44'EXPLAIN  Explain a word: EXPLAIN TOPICS'\n","         DC    CL44'PROFILE  Show who you are and what you have'\n         DC    CL44'SYSSTAT  Look at the system and its parts'\n         DC    CL44'EXPLAIN  Explain a word: EXPLAIN TOPICS'\n")
r("AUSERADM DC    A(USERADM)\n","AUSERADM DC    A(USERADM)\nAINFOADM DC    A(INFOADM)\n")
r("USRFIRST ST    14,USRRET\n","USRFIRST ST    14,USRRET\n         L     1,AIPLTIME          For SYSSTAT\n         STCK  0(1)\n")
r("USRFILE  DC    CL44'PICO1.USERS'\n","USRFILE  DC    CL44'PICO1.USERS'\n         DS    0F\nAIPLTIME DC    A(IPLTIME)\n")
r("""USRIN    MVI   TLOG,0
         MVI   TON,1
""","""USRIN    MVI   TLOG,0
         MVI   TON,1
         MVC   TBEFORE,ULAST       Keep the time, for PROFILE
         STCK  TSINCE
         MVC   ULAST,TSINCE
         BAL   10,USRKEEP
""")
r("         DS    XL8\nUSRLEN   EQU","ULAST    DS    XL8                 When they last logged on\nUSRLEN   EQU")
r("TLASTID  DS    CL8                 LASTID, while others are at work\n","TLASTID  DS    CL8                 LASTID, while others are at work\nTSINCE   DS    XL8                 When they logged on,\nTBEFORE  DS    XL8                   and the time before that\n")
r("         DC    CL61'Personal Interactive Control Operating System for IBM ESA/390'\n","         DC    CL61'Personal Interactive Control Operating System for IBM ESA/390'\n         DC    CL61'            PIE: the PICO Interactive Environment'\n")
# A key pressed while the console waits was lost: the write to see if the
# terminal is still there also makes it forget the key
r("""KEYAWAKE SSM   DISABLED
""","""KEYAWAKE SSM   DISABLED
         CLI   TATTN,0             Read the key first: a write would make
         BNE   KEYREAD               the terminal forget it
""")
r("TITLE 'PICO/OS SYSCORE - MILESTONE 11'","TITLE 'PICO/OS SYSCORE - MILESTONE 20'")
open('syscore.asm','w').write(s)
