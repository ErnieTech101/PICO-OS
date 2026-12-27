# LISTDS, PERMIT and SEND. Runs after gen.py.
s=open('syscore.asm').read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a); s=s.replace(a,b)
# where things are kept
r("FILETIME DS    XL4                 When it was saved\n         DS    XL4\n","FILETIME DS    XL4                 When it was saved\nFILEPERM DS    XL4                 1 for each user who has a permit to\n*                                    read it, in the order of the users\n")
r("TFILL    DS    X                   1 to fill in the last command\n         DS    X\n","TFILL    DS    X                   1 to fill in the last command\nTSLOT    DS    X                   Which user, 0 to 3: see FILEPERM\n")
r("         MVC   ULAST,TSINCE\n         BAL   10,USRKEEP\n","         MVC   ULAST,TSINCE\n         LR    1,8                 Which of the users is this?\n         S     1,AFILEBUF\n         SRL   1,6\n         STC   1,TSLOT\n         BAL   10,USRKEEP\n")
# a user who goes loses the permits, or the next one would get them
r("""         BZ    CMDDELU3
         XC    0(USRLEN,8),0(8)
""","""         BZ    CMDDELU3
         LR    2,8                 Their permits go too, or the next user
         S     2,AFILEBUF            in this place would have them
         SRL   2,6
         L     1,ALIST
         LA    4,NFILES
CMDDELU0 LA    1,FILELEN(,1)
         LA    3,FILEPERM-FILE(2,1)
         MVI   0(3),0
         BCT   4,CMDDELU0
         XC    0(USRLEN,8),0(8)
""")
r("""         BAL   10,USRKEEP
         L     9,ATERMTAB          If they""","""         BAL   10,USRKEEP
         BAL   11,WRITLIST
         L     9,ATERMTAB          If they""")
r("         CLC   NAMEWORK(8),SYSOWNER\n         BE    USRBADNM\n","""         CLC   NAMEWORK(8),SYSOWNER
         BE    USRBADNM
         CLC   NAMEWORK(8),USRALL  These two mean something to SEND
         BE    USRBADNM
         CLC   NAMEWORK(8),USROPER
         BE    USRBADNM
""")
r("USRMNOT  DC ","USRALL   DC    CL8'ALL'\nUSROPER  DC    CL8'OPERATOR'\nUSRMNOT  DC ")
r("*     Out:  R1 = 0 nothing, 1 read it, 2 anything\n*     Uses: R2, R3. Returns through R10.\n","*     Out:  R1 = 0 nothing, 1 read it, 2 anything\n*     Uses: R2, R3, R6, R8. Returns through R10.\n")
r("""USRMAY4  SR    1,1
         BR    10
""","""USRMAY4  L     6,ALIST             Someone else's. Is there a permit?
         LA    8,NFILES
USRMAY6  LA    6,FILELEN(,6)
         CLC   FILENAME-FILE(44,6),FNAME
         BE    USRMAY7
         BCT   8,USRMAY6
USRMAY8  SR    1,1
         BR    10
USRMAY7  L     2,CURTERM
         SR    3,3
         IC    3,TSLOT-TERM(,2)
         AR    3,6
         CLI   FILEPERM-FILE(3),1
         BNE   USRMAY8
         LA    1,1
         BR    10
""")
r("""         LA    2,USRMSYS
         LA    3,L'USRMSYS
         B     SAYLINE
""","""         LA    2,USRMSYS
         LA    3,L'USRMSYS
         CLC   FNAME(6),PICO1DOT
         BE    SAYLINE
         LA    2,USRMREAD
         LA    3,L'USRMREAD
         B     SAYLINE
""")
r("USRMONLY DC ","USRMREAD DC    C'PUS020E YOU MAY READ THAT FILE, BUT NOT CHANGE IT'\nUSRMONLY DC ")
# LISTDS and PERMIT
r("RENAME, COPY and APPEND: the commands that take two names.","RENAME, COPY, APPEND, PERMIT and LISTDS: what one can do to a file\n*  as a whole.")
r("""         DS    0F
APPBUF ""","""*
*  PERMIT file user READ: let one other user read a file. With NONE,
*  it takes that back. The file list has a byte for every user.
*
CMDPERM  L     7,ANAMEADM
         MVC   DEFTYPE,TTEXT
         BAL   11,OPENLIST
         BAL   11,GETNAME
         LTR   8,8
         BZ    PERMUSE
         BM    RENBAD
         MVC   NFILE,FNAME
         BAL   11,GETNAME          Who?
         LTR   8,8
         BNP   PERMUSE
         CLC   PARTS,ONE
         BNE   PERMUSE
         MVC   NUSER(8),NAMEWORK
         MVI   NRIGHT,1
         BAL   11,GETNAME          READ, if they do not say
         LTR   8,8
         BZ    PERM1
         BM    PERMUSE
         CLC   NAMEWORK(9),NREAD
         BE    PERM0
         MVI   NRIGHT,0
         CLC   NAMEWORK(9),NNONE
         BNE   PERMUSE
PERM0    BAL   11,GETNAME          And nothing after it
         LTR   8,8
         BNZ   PERMUSE
PERM1    MVC   FNAME,NFILE
         CLC   FNAME(6),PICO1DOT   Everybody may read those, or nobody
         BE    SYSFILE
         L     9,AUSRWRIT          Only the owner decides
         BALR  9,9
         BAL   11,FINDFILE
         LTR   9,9
         BZ    NOFILE
         LA    1,FNAME             The owner does not need one
         LA    2,NUSER
PERM2    CLC   0(1,1),0(2)
         BNE   PERM3
         LA    1,1(,1)
         LA    2,1(,2)
         B     PERM2
PERM3    CLI   0(1),C'.'
         BNE   PERM4
         CLI   0(2),C' '
         BNE   PERM4
         LA    2,NMOWNER
         LA    3,L'NMOWNER
         B     SAYLINE
PERM4    MVC   NAMEWORK(8),NUSER
         L     7,AUSERADM          Look for the user
         LA    1,USRFIND2-USERADM(,7)
         BALR  10,1
         L     7,ANAMEADM
         MVC   NAMEWORK(8),NUSER
         LTR   8,8
         BNZ   PERM5
         L     7,AUSERADM
         LA    1,CMDDELU3-USERADM(,7)
         BR    1                   There is none
PERM5    S     8,AFILEBUF
         SRL   8,6                 R8 = their number, 0 to 3
         LA    1,FILEPERM(8)
         MVC   0(1,1),NRIGHT
         BAL   11,WRITLIST
         L     5,AINFOADM
         USING INFOADM,5
         MVC   ILINE,BLANKS80
         LA    1,ILINE
         LA    2,NMMAY
         LA    3,L'NMMAY
         CLI   NRIGHT,1
         BE    PERM6
         LA    2,NMNOT
PERM6    LR    4,2
         BAL   10,INFOTXT
         LA    2,NUSER
         BAL   10,NAMEADD
         LA    2,NMAYREAD
         LA    3,L'NMAYREAD
         CLI   NRIGHT,1
         BE    PERM7
         LA    2,NMAYNOT
         LA    3,L'NMAYNOT
PERM7    BAL   10,INFOTXT
         LA    2,NFILE
         BAL   10,NAMEADD
         LA    2,ILINE
         LR    3,1
         SR    3,2
         B     SAYLINE
PERMUSE  LA    2,NMPUSE
         LA    3,L'NMPUSE
         B     SAYLINE
*
*  NAMEADD: add the name at R2 to the line at R1. It ends at a blank,
*  and an owner or a type at a period too, if R0 is not zero.
*     Uses: R2. Returns through R10.
*
NAMEADD  SR    0,0
NAMEADD1 CLI   0(2),C' '
         BER   10
         LTR   0,0
         BZ    *+10
         CLI   0(2),C'.'
         BER   10
         MVC   0(1,1),0(2)
         LA    1,1(,1)
         LA    2,1(,2)
         B     NAMEADD1
*
*  LISTDS file: all there is to know about one file
*
CMDLDS   L     7,ANAMEADM
         MVC   DEFTYPE,TTEXT
         BAL   11,OPENLIST
         BAL   11,NEEDNAME
         BAL   11,FINDFILE
         LTR   9,9
         BZ    NOFILE
         ST    9,NSAVE
         MVC   NFILE,FNAME
         L     5,AINFOADM
         MVC   ILINE,BLANKS80
         LA    1,ILINE
         MVC   0(NLABEL,1),NLNAME
         LA    1,NLABEL(,1)
         LA    2,NFILE
         BAL   10,NAMEADD
         BAL   11,INFOPUT
         MVC   0(NLABEL,1),NLOWNER
         LA    1,NLABEL(,1)
         LA    2,NFILE
         LA    0,1
         BAL   10,NAMEADD1
         BAL   11,INFOPUT
         MVC   0(NLABEL,1),NLTYPE
         LA    1,NLABEL(,1)
         LA    2,NFILE+44          The type is after the last period
LDSTYPE1 BCTR  2,0
         CLI   0(2),C'.'
         BNE   LDSTYPE1
         LA    2,1(,2)
         BAL   10,NAMEADD
         SR    4,4
         IC    4,FILETYPE
         CH    4,NTHREE
         BNH   *+8
         LA    4,3
         MH    4,NKINDLEN
         LA    2,NKINDS(4)
         LA    3,L'NKINDS
         BAL   10,INFOTXT
         BAL   11,INFOPUT
         MVC   0(NLABEL,1),NLSIZE
         LA    1,NLABEL(,1)
         L     3,FILEBYTS
         BAL   10,INFONUM
         LA    2,NBYTES
         LA    3,L'NBYTES
         BAL   10,INFOTXT
         BAL   10,INFOS
         CLI   FILETYPE,0          Count the lines of a text
         BNE   LDSSIZE2
         ST    1,NSAVE+4
         MVI   LOCFILE,X'06'
         MVI   FMOVE,X'42'
         BAL   11,FILEIO
         L     2,AFILEBUF
         LR    4,2
         A     4,FILEBYTS
         SR    3,3
         SR    6,6
LDSLINES CR    2,4
         BNL   LDSSIZE1
         IC    6,0(,2)
         LA    2,1(6,2)
         LA    3,1(,3)
         B     LDSLINES
LDSSIZE1 L     1,NSAVE+4
         MVC   0(4,1),NIN
         LA    1,4(,1)
         BAL   10,INFONUM
         MVC   0(5,1),NLINET
         LA    1,5(,1)
         BAL   10,INFOS
LDSSIZE2 BAL   11,INFOPUT
         MVC   0(NLABEL,1),NLSAVED
         LA    1,NLABEL(,1)
         MVC   WORK(4),FILETIME
         XC    WORK+4(4),WORK+4
         BAL   11,INFOTIM          This changes R6 to R9
         L     7,ANAMEADM
         L     9,NSAVE
         BAL   11,INFOPUT
         MVC   0(NLABEL,1),NLDISK
         LA    1,NLABEL(,1)
         MVC   0(6,1),VOLUME
         LA    1,6(,1)
         LA    2,NBLOCK
         LA    3,L'NBLOCK
         BAL   10,INFOTXT
         LH    8,FILEBLKS          R8 = the last block
         A     8,FILESTRT
         BCTR  8,0
         CLI   FILETYPE,2          The nucleus is in two pieces
         BNE   *+8
         LA    8,PART1+1
         CLC   FILEBLKS,ONE+2
         BE    LDSDISK1
         MVI   0(1),C's'
         LA    1,1(,1)
LDSDISK1 MVI   0(1),C' '
         LA    1,1(,1)
         L     3,FILESTRT
         BAL   10,INFONUM
         CLC   FILEBLKS,ONE+2
         BE    LDSDISK2
         MVC   0(4,1),NTO
         LA    1,4(,1)
         LR    3,8
         BAL   10,INFONUM
         CLI   FILETYPE,2
         BNE   LDSDISK2
         LA    2,NAND
         LA    3,L'NAND
         BAL   10,INFOTXT
         LA    3,71+PART2
         BAL   10,INFONUM
LDSDISK2 BAL   11,INFOPUT
         MVC   0(NLABEL,1),NLREAD
         LA    1,NLABEL(,1)
         LA    2,NREVERY
         LA    3,L'NREVERY
         CLC   NFILE,LOGFILE
         BE    LDSCON
         CLI   FILETYPE,3
         BE    LDSCON
         CLC   NFILE(6),PICO1DOT
         BE    LDSREAD9
         LA    2,NRYOU
         LA    3,L'NRYOU
         MVC   FNAME,NFILE         Is it theirs?
         LR    6,1
         L     1,NUSRMAY
         ST    9,NSAVE
         BALR  10,1                It changes R2, R3, R6 and R8
         C     1,TWO
         LA    1,ILINE+NLABEL
         LA    2,NRYOU
         LA    3,L'NRYOU
         BNE   LDSREAD9
         LA    2,NROWNER
         LA    3,L'NROWNER
         BAL   10,INFOTXT
         CLC   FILEPERM,ZERO
         BE    LDSREAD8
         ST    1,NSAVE+4           Then who else?
         MVC   NAMEWORK(8),BLANKS
         L     7,AUSERADM
         LA    1,USRFIND2-USERADM(,7)
         BALR  10,1
         L     7,ANAMEADM
         L     1,NSAVE+4
         L     8,AFILEBUF
         LA    6,FILEPERM
         LA    4,MAXUSR
LDSREAD1 CLI   0(6),1
         BNE   LDSREAD2
         MVC   0(2,1),NCOMMA
         LA    1,2(,1)
         MVC   NUSER(8),0(8)
         LA    2,NUSER
         BAL   10,NAMEADD
LDSREAD2 LA    6,1(,6)
         LA    8,USRLEN(,8)
         BCT   4,LDSREAD1
LDSREAD8 BAL   11,INFOPUT
         B     PROMPT
LDSCON   LA    2,NRCON
         LA    3,L'NRCON
LDSREAD9 BAL   10,INFOTXT
         B     LDSREAD8
         DROP  5
         DS    0F
NUSRMAY  DC    A(USRMAY)
NTHREE   DC    H'3'
NKINDLEN DC    AL2(L'NKINDS)
NFILE    DC    CL44' '
         DC    C' '                Always a blank
NUSER    DC    CL9' '
NRIGHT   DC    X'00'
NREAD    DC    CL9'READ'
NNONE    DC    CL9'NONE'
NMPUSE   DC    C'PUS021E USE PERMIT LIKE THIS: PERMIT NOTES ANNA READ'
NMOWNER  DC    C'PUS022E THE OWNER DOES NOT NEED A PERMIT'
NMMAY    DC    C'PUS023I '
NMNOT    DC    C'PUS024I '
NMAYREAD DC    C' MAY NOW READ '
NMAYNOT  DC    C' HAS NO PERMIT FOR '
NLNAME   DC    CL12'Name'
NLABEL   EQU   L'NLNAME
NLOWNER  DC    CL12'Owner'
NLTYPE   DC    CL12'Type'
NLSIZE   DC    CL12'Size'
NLSAVED  DC    CL12'Saved'
NLDISK   DC    CL12'On disk'
NLREAD   DC    CL12'Readers'
NKINDS   DC    CL22': lines of text'
         DC    CL22': a program'
         DC    CL22': the nucleus'
         DC    CL22': a list of the system'
NBYTES   DC    C' character'
NIN      DC    C' in '
NLINET   DC    C' line'
NBLOCK   DC    C', block'
NTO      DC    C' to '
NAND     DC    C', and 72 to '
NCOMMA   DC    C', '
NRCON    DC    C'only the console'
NREVERY  DC    C'everybody'
NRYOU    DC    C'the owner, and you'
NROWNER  DC    C'the owner'
         DS    0F
APPBUF """)
# SEND
r("* ---------------------------------------------------------------------\n*  USERADM: User Administration\n","""* ---------------------------------------------------------------------
*  MSGADM: Message Administration
*
*  SEND user text: put a line on the screen of someone else. SEND
*  OPERATOR is for the console, and SEND ALL for everybody.
*
*  Only one command runs at a time, so everyone else is sitting at the
*  prompt, perhaps halfway through typing a command. We write only the
*  lines of text above that, and leave what they typed alone.
*
*  The base is R11, because TERMADM's routines use the others.
* ---------------------------------------------------------------------
         DS    0D
MSGADM   DS    0H
         USING MSGADM,11
         USING TERMADM,5
         USING TERM,9
CMDSEND  MVC   DEFTYPE,TTEXT
         BAL   11,OPENLIST
         BAL   11,GETNAME          Who?
         L     11,AMSGADM
         LTR   8,8
         BNP   SENDUSE
         CLC   PARTS,ONE
         BNE   SENDUSE
         MVC   MUSER(8),NAMEWORK
         MVC   MLINE,BLANKS80      FROM DAVE:
         MVC   MLINE(5),MFROM
         LA    1,MLINE+5
         LA    2,MOPER
         L     9,CURTERM
         LTR   9,9
         BZ    *+8
         LA    2,TUSER
         LA    3,8
SENDFROM CLI   0(2),C' '
         BE    SENDFRO2
         MVC   0(1,1),0(2)
         LA    1,1(,1)
         LA    2,1(,2)
         BCT   3,SENDFROM
SENDFRO2 MVI   0(1),C':'
         LA    1,2(,1)
SENDSKIP LTR   5,5                 The text, without the blanks in
         BNP   SENDUSE               front of it
         CLI   0(4),C' '
         BNE   SENDTRIM
         LA    4,1(,4)
         BCT   5,SENDSKIP
         B     SENDUSE
SENDTRIM LA    2,0(4,5)            R2 = just after its end
         BCTR  2,0
         CLI   0(2),C' '
         BNE   SENDQUOT
         BCT   5,SENDTRIM
SENDQUOT CLI   0(4),C''''          Quotes around it are not part of it
         BNE   SENDCOPY
         CLI   0(2),C''''
         BNE   SENDCOPY
         LA    4,1(,4)
         S     5,TWO
         BNP   SENDUSE
SENDCOPY C     5,MMOST
         BH    SENDLONG
         BCTR  5,0
         EX    5,SENDMVC
         LA    1,1(5,1)
         LA    2,MLINE
         SR    1,2
         ST    1,MLENGTH
         XC    MCOUNT,MCOUNT
         L     5,ATERMADM
         CLC   MUSER(8),MOPER
         BE    SENDCON
         L     9,ATERMTAB          Look at each of the terminals
         LA    1,MAXTERM
SENDTERM ST    1,MTERMS
         CLI   TON,1
         BNE   SENDNEXT
         CLI   TCONN,1
         BNE   SENDNEXT
         CLC   TUSER(8),MUSER
         BE    SENDTHIS
         CLC   MUSER(8),MALL
         BNE   SENDNEXT
         C     9,CURTERM           ALL means all the others
         BE    SENDNEXT
SENDTHIS MVC   MTLINES,TLINES      A message does not count for MORE
         MVI   ATTR,BRIGHT
         LA    7,MLINE
         L     3,MLENGTH
         BAL   10,ADDROW
         MVC   TLINES,MTLINES
         CLI   TATTN,0             If they have just pressed a key, they
         BNE   SENDDONE              get a new screen soon
         L     6,ATERMOUT
         MVI   0(6),BEEP
         LA    6,1(,6)
         LA    1,160               The third line of the screen
         BAL   10,GOTO
         LA    4,TROWS
         LH    1,TNROWS
SENDROWS MVI   0(6),X'1D'
         MVC   1(80,6),0(4)
         LA    6,81(,6)
         LA    4,80(,4)
         BCT   1,SENDROWS
         MVI   OUTCCW,X'01'        Write, and leave the rest alone
         BAL   10,SEND
         CLI   TCONN,1
         BNE   SENDNEXT            They have left
SENDDONE L     1,MCOUNT
         LA    1,1(,1)
         ST    1,MCOUNT
SENDNEXT LA    9,TERMLEN(,9)
         L     1,MTERMS
         BCT   1,SENDTERM
         CLC   MUSER(8),MALL
         BNE   SENDEND
SENDCON  L     9,CURTERM           The console
         LTR   9,9
         BNZ   SENDCON2
         CLC   MUSER(8),MALL
         BE    SENDEND
SENDCON2 XC    CURTERM,CURTERM
         LA    2,MLINE
         L     3,MLENGTH
         BAL   10,PRINT
         ST    9,CURTERM
         MVC   MCOUNT,ONE
SENDEND  MVC   FNAME,BLANKS80
         MVC   FNAME(8),MUSER
         LA    2,MSENT
         LA    3,L'MSENT
         CLC   MCOUNT,ZERO
         BNE   SENDSAY
         LA    2,MNOTON
         LA    3,L'MNOTON
         CLC   MUSER(8),MALL
         BNE   SENDSAY
         LA    2,MNOBODY
         LA    3,L'MNOBODY
         B     SAYLINE
SENDSAY  S     2,AMSGS             SAYNAME adds this again
         B     SAYNAME
SENDUSE  LA    2,MSGUSE
         LA    3,L'MSGUSE
         B     SAYLINE
SENDLONG LA    2,MSGLONG
         LA    3,L'MSGLONG
         B     SAYLINE
SENDMVC  MVC   0(0,1),0(4)
         DS    0F
MMOST    DC    F'63'
MLENGTH  DC    F'0'
MCOUNT   DC    F'0'                How many have seen it
MTERMS   DC    F'0'
MTLINES  DC    H'0'
MUSER    DC    CL8' '
MFROM    DC    C'FROM '
MOPER    DC    CL8'OPERATOR'
MALL     DC    CL8'ALL'
MLINE    DC    CL80' '
BEEP     EQU   X'C5'               Leave the keyboard, sound the alarm
MSGUSE   DC    C'PTM007E USE SEND LIKE THIS: SEND ANNA LUNCH?'
MSGLONG  DC    C'PTM008E THAT IS TOO LONG. USE AT MOST 63 LETTERS'
MSENT    DC    C'PTM009I SENT TO'
MNOBODY  DC    C'PTM011E NOBODY ELSE IS LOGGED ON'
MNOTON   DC    C'PTM010E NOT LOGGED ON:'
         DS    0H
         DROP  5,9,11
* ---------------------------------------------------------------------
*  USERADM: User Administration
""")
r("ANAMEADM DC    A(NAMEADM)\n","ANAMEADM DC    A(NAMEADM)\nAMSGADM  DC    A(MSGADM)\n")
r("         DC    CL8'RENAME',A(CMDREN)\n","         DC    CL8'RENAME',A(CMDREN)\n         DC    CL8'LISTDS',A(CMDLDS)\n         DC    CL8'PERMIT',A(CMDPERM)\n         DC    CL8'SEND',A(CMDSEND)\n")
i=s.index("HELPTEXT DC    CL44'"); j=s.index("NHELPT   EQU"); con={}
import re
for l in s[i:j].split('\n'):
    m=re.search(r"CL44'(.*)'",l)
    if m: con[m[1].split()[0]]=m[1]
U="""APPEND   Add a file to another: APPEND from to
COPY     Copy a file: COPY old new
DELETE   Delete a file: DELETE filename
DISK     Show the disk usage
ECHO     Repeat the text you type after it
EDIT     Edit a file in a 3270 session: EDIT filename
EXPLAIN  Explain a word: EXPLAIN TOPICS
HELP     HELP for this list, or HELP command
LIST     List the files: LIST or LIST pattern, i.e. LIST *.TEXT
LISTDS   Describe a file: LISTDS filename
LOAD     Read a file from a card deck: LOAD filename
LOGOFF   Leave the 3270 session. Return to login screen
PASSWORD Choose a new password
PERMIT   Share a file: PERMIT filename user READ
PRINT    Print to the virtual 1403 printer: PRINT filename
PROFILE  Show your user profile and information
RENAME   Rename a file: RENAME old new
REXX     Run a REXX program: REXX filename text
RUN      Run a program: RUN filename text
SAVE     Type in a new file: SAVE filename
SEND     Send a message: SEND user 'text'
SHOW     Show a file on the screen: SHOW filename
SUBMIT   Run a job: SUBMIT filename
SYSSTAT  Show system stats
TIME     Show the day, date and time
USER     Show or set the owner of your files
WAIT     Sleep: WAIT seconds (1 to 60)""".split('\n')
C=[con[k] for k in 'These ADDUSER CRASH DELUSER FORMAT HALT INSTALL LOG MEM READ USERS WRITE'.split()]
k=list(con); H=[v for l in s[i:j].split('\n') for v in re.findall(r"CL44'(.*)'",l)]; H=H[H.index('These go to Hercules, without the slash:'):]
assert U==sorted(U)
C[0]='These work only on the console:'
def dc(lab,ls): return ''.join(f"{lab if n==0 else '':8} DC    CL{WID}'{x.replace(chr(39),chr(39)*2)}'\n" for n,x in enumerate(ls))
WID=64
s=s[:i]+dc('HELPTEXT',U)+dc('HELPCON',C+H)+s[j:]
r("CMDHELP  L     4,AHELP\n","CMDHELP  LTR   5,5                 HELP LIST is the same as EXPLAIN LIST\n         BZ    HELPALL\n         L     6,AEXPLAIN\n         BR    6\nHELPALL  L     4,AHELP\n")
r("""         BCT   5,HELPNEXT
         CLC   CURTERM,ZERO
         BE    PROMPT
         LA    2,PFMSG-MSGS
         LA    3,L'PFMSG
         B     SAYDONE
""","""         BCT   5,HELPNEXT
         B     PROMPT
""")
r("AEXPUNKN DC ","AEXPLAIN DC    A(CMDEXPL)\nAEXPUNKN DC ")
open('syscore.asm','w').write(s)
