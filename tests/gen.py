s=open('../m20/syscore.asm').read()
def r(a,b,n=1):
    global s
    assert s.count(a)==n,(s.count(a),a); s=s.replace(a,b)
r("PCR001I MILESTONE 20","PCR001I MILESTONE 21"); r("SYSCORE - MILESTONE 20","SYSCORE - MILESTONE 21")
# LIST pattern
r("""*  LIST: show the files, then the totals. At a 3270 one sees only one's
*  own files and those of the system.
*
CMDLIST  LR    5,6
         USING CMDLIST,5
         BAL   11,OPENLIST
""","""*  LIST pattern: show the files, then the totals. At a 3270 one sees
*  only one's own files and those of the system. In the pattern, an
*  asterisk stands for any characters, or none. Without an asterisk, it
*  can be anywhere in the name.
*
CMDLIST  LR    7,5                 R7 = how much was typed
         LR    5,6
         USING CMDLIST,5
         MVC   LISTPAT,BLANKS80
         MVI   LISTPAT,C'*'
         LA    2,LISTPAT+1         R2 = where the next letter goes
         SR    3,3                 R3 = 1 once there was an asterisk
LISTPAT1 LTR   7,7
         BNP   LISTPAT4
         CLI   0(4),C' '
         BNE   LISTPAT2
         C     2,LISTPATA          Blanks in front do not count, and a
         BNE   LISTPAT4              blank after it is the end
         B     LISTPAT3
LISTPAT2 C     2,LISTPATZ          Longer than any name?
         BNL   LISTPAT3
         MVC   0(1,2),0(4)
         OI    0(2),X'40'          Capitals
         CLI   0(2),C'*'
         BNE   *+8
         LA    3,1
         LA    2,1(,2)
LISTPAT3 LA    4,1(,4)
         BCT   7,LISTPAT1
LISTPAT4 C     2,LISTPATA          Nothing: all files, so just the *
         BE    LISTPAT5
         MVI   0(2),C'*'
         LTR   3,3
         BZ    LISTPAT5
         MVI   0(2),C' '           It has its own, so take ours away
         MVC   LISTPAT(LISTPATL-1),LISTPAT+1
LISTPAT5 BAL   11,OPENLIST
""")
r("""         LTR   1,1
         BZ    LISTSKIP
         L     7,LISTREGS
         LA    7,1(,7)
""","""         LTR   1,1
         BZ    LISTSKIP
*
*  Does it match? R2 moves along the pattern, and R3 along the name. At
*  an asterisk, first let it stand for nothing. If that does not work
*  out, come back, and let it stand for one character more.
*
         LA    2,LISTPAT
         LA    3,FNAME
         SR    6,6                 R6 = the last asterisk, R7 = how far
LISTMAT1 CLI   0(3),C' '             in the name it reaches
         BE    LISTMAT4
         CLI   0(2),C'*'
         BE    LISTMAT3
         CLC   0(1,2),0(3)
         BNE   LISTMAT2
         LA    2,1(,2)
         LA    3,1(,3)
         B     LISTMAT1
LISTMAT2 LTR   6,6                 Is there an asterisk to go back to?
         BZ    LISTSKIP
         LA    7,1(,7)
         LR    3,7
         LA    2,1(,6)
         B     LISTMAT1
LISTMAT3 LR    6,2
         LR    7,3
         LA    2,1(,2)
         B     LISTMAT1
LISTMAT4 CLI   0(2),C'*'           The name is at its end. Is the
         BNE   LISTMAT5              pattern?
         LA    2,1(,2)
         B     LISTMAT4
LISTMAT5 CLI   0(2),C' '
         BNE   LISTSKIP
         L     7,LISTREGS
         LA    7,1(,7)
""")
r("LISTMAY  DC    A(USRMAY)\n","LISTMAY  DC    A(USRMAY)\nLISTPATA DC    A(LISTPAT+1)\nLISTPATZ DC    A(LISTPAT+45)\nLISTPAT  DC    CL48' '\nLISTPATL EQU   L'LISTPAT\n         DS    0F\n")
r("CL44'LIST     List the files'","CL44'LIST     List the files: LIST or LIST pattern'")
# COPY old new
r("""*  RENAME old new. The name is all that changes: the text stays where
*  it is on the disk. The type of the old name is added to a new one
*  without a type. GETNAME needs R4 and R5, so the base here is R7.
*
CMDREN   L     7,AINFOADM
         USING INFOADM,7
""","""*  RENAME old new. The name is all that changes: the text stays where
*  it is on the disk. The type of the old name is added to a new one
*  without a type. GETNAME needs R4 and R5, so the base here is R7.
*
*  COPY old new. The rules for the new name are the same. For the old
*  one it is enough if they may read it.
*
         USING INFOADM,7
CMDCOPY  L     7,AINFOADM
         MVI   ICOPY,1
         B     RENBOTH
CMDREN   L     7,AINFOADM
         MVI   ICOPY,0
RENBOTH  DS    0H
""")
r("""         STM   4,5,ISAVE
         L     9,AUSRWRIT          May they change it?
         BALR  9,9
         BAL   11,FINDFILE
""","""         STM   4,5,ISAVE
         CLI   ICOPY,1
         BE    RENREAD
         CLC   FNAME,LOGFILE       The system needs that one
         BE    SYSFILE
         L     9,AUSRWRIT          May they change it?
         BALR  9,9
RENREAD  BAL   11,FINDFILE
""")
r("""         USING FILE,9
         CLC   FNAME,LOGFILE       The system needs that one
         BE    SYSFILE
         CLI   FILETYPE,2
""","""         USING FILE,9
         CLI   FILETYPE,2
""")
r("""         BNZ   RENUSED
         L     9,ISAVE+8
""","""         BNZ   RENUSED
         L     9,ISAVE+8
         CLI   ICOPY,1
         BE    COPYIT
""")
r("""RENUSED  LA    2,IMUSED
""","""COPYIT   MVC   NEWTYPE,FILETYPE    Read the one, and write the other
         XC    OLDENTRY,OLDENTRY
         BAL   11,FINDFREE
         LTR   9,9
         BZ    LISTFULL
         L     9,ISAVE+8
         MVI   LOCFILE,X'06'
         MVI   FMOVE,X'42'
         BAL   11,FILEIO
         L     7,FILEBYTS          PUTFILE wants the length here
         BAL   11,PUTFILE
         L     7,AINFOADM
         LA    2,IMCOPIED
         LA    3,L'IMCOPIED
         B     RENSAY
RENUSED  LA    2,IMUSED
""")
r("""RENUSE   LA    2,IMRENUSE
         LA    3,L'IMRENUSE
""","""RENUSE   LA    2,IMRENUSE
         LA    3,L'IMRENUSE
         CLI   ICOPY,1
         BNE   *+12
         LA    2,IMCOPUSE
         LA    3,L'IMCOPUSE
""")
r("IMDONE   DC ","""IMCOPUSE DC    C'PDS043E USE COPY LIKE THIS: COPY NOTES NEWNOTES'
IMCOPIED DC    C'PDS044I COPIED. THE NEW FILE IS'
IMDONE   DC """)
r("IWASON   DC    X'00'\n","IWASON   DC    X'00'\nICOPY    DC    X'00'               1 for COPY, 0 for RENAME\n")
r("         DC    CL8'RENAME',A(CMDREN)\n","         DC    CL8'RENAME',A(CMDREN)\n         DC    CL8'COPY',A(CMDCOPY)\n")
r("         DC    CL44'RENAME   Rename a file: RENAME old new'\n","         DC    CL44'COPY     Copy a file: COPY old new'\n         DC    CL44'RENAME   Rename a file: RENAME old new'\n")
# APPEND from to
r("CMDREN   L     7,AINFOADM\n         MVI   ICOPY,0\n","CMDAPP   L     7,AINFOADM\n         MVI   ICOPY,2\n         B     RENBOTH\nCMDREN   L     7,AINFOADM\n         MVI   ICOPY,0\n")
r("""*  COPY old new. The rules for the new name are the same. For the old
*  one it is enough if they may read it.
*
""","""*  COPY old new. The rules for the new name are the same. For the old
*  one it is enough if they may read it.
*
*  APPEND from to. This adds the first text to the end of the second.
*  They must be allowed to change the second one, and it must exist.
*
""")
r("         CLI   ICOPY,1\n         BE    RENREAD\n","         CLI   ICOPY,0\n         BNE   RENREAD\n")
r("""         L     9,ISAVE+8
         CLI   FILETYPE,1          Only a program can be called PROG,
""","""         CLI   ICOPY,2
         BE    APPENDIT
         L     9,ISAVE+8
         CLI   FILETYPE,1          Only a program can be called PROG,
""")
r("COPYIT   MVC   NEWTYPE,FILETYPE ","""APPENDIT CLC   FNAME,LOGFILE
         BE    SYSFILE
         BAL   11,FINDFILE
         LTR   9,9
         BZ    NOFILE
         CLI   FILETYPE,0          Two texts?
         BNE   APPKIND
         ST    9,OLDENTRY
         L     8,FILEBYTS          R8 = the length of the second one
         L     9,ISAVE+8
         CLI   FILETYPE,0
         BNE   APPKIND
         LR    1,8
         A     1,FILEBYTS
         C     1,FILEMAX
         BH    APPBIG
         MVI   NEWTYPE,0
         MVI   LOCFILE,X'06'
         MVI   FMOVE,X'42'
         BAL   11,FILEIO           Read the first one, and put it aside
         L     2,APPBUF
         L     3,FILEBYTS
         LR    5,3
         L     4,AFILEBUF
         MVCL  2,4
         L     2,APPBUF            How many lines is that?
         LR    3,2
         A     3,FILEBYTS
         SR    4,4
         SR    1,1
APPCOUNT CR    2,3
         BNL   APPREAD
         IC    1,0(,2)
         LA    2,1(1,2)
         BCTR  4,0
         B     APPCOUNT
APPREAD  LPR   4,4
         ST    4,INUMBER
         L     6,FILEBYTS          Now the second one. Then the first
         L     9,OLDENTRY            goes behind it.
         BAL   11,FILEIO
         L     2,AFILEBUF
         AR    2,8
         LR    3,6
         L     4,APPBUF
         LR    5,6
         MVCL  2,4
         LA    7,0(6,8)            PUTFILE wants the length here
         BAL   11,PUTFILE
         L     7,ANAMEADM
         L     5,AINFOADM
         USING INFOADM,5           Its routines help with the message
         MVC   ILINE,BLANKS80      12 LINES ADDED TO
         MVC   ILINE(8),IMADDED
         LA    1,ILINE+8
         L     3,INUMBER
         BAL   10,INFONUM
         MVC   0(5,1),IMLINE
         LA    1,5(,1)
         CLC   INUMBER,ONE
         BE    *+12
         MVI   0(1),C'S'
         LA    1,1(,1)
         MVC   0(10,1),IMADDTO
         MVC   10(44,1),FNAME
         LA    1,54(,1)
APPTRIM  BCTR  1,0
         CLI   0(1),C' '
         BE    APPTRIM
         LA    3,1(,1)
         LA    2,ILINE
         SR    3,2
         B     SAYLINE
         DROP  5
APPKIND  LA    2,IMTEXTS
         LA    3,L'IMTEXTS
         B     SAYLINE
APPBIG   LA    2,IMTOOBIG
         LA    3,L'IMTOOBIG
         B     SAYLINE
COPYIT   MVC   NEWTYPE,FILETYPE """)
r("""         LA    2,IMCOPUSE
         LA    3,L'IMCOPUSE
""","""         LA    2,IMCOPUSE
         LA    3,L'IMCOPUSE
         CLI   ICOPY,2
         BNE   *+12
         LA    2,IMAPPUSE
         LA    3,L'IMAPPUSE
""")
r("ICOPY    DC    X'00'               1 for COPY, 0 for RENAME\n","ICOPY    DC    X'00'               0 RENAME, 1 COPY, 2 APPEND\n")
r("IMDONE   DC ","""IMAPPUSE DC    C'PDS045E USE APPEND LIKE THIS: APPEND NOTES DIARY'
IMTEXTS  DC    C'PDS046E APPEND IS ONLY FOR TEXTS'
IMTOOBIG DC    C'PDS047E TOGETHER THEY ARE TOO LONG. NOTHING WAS ADDED'
IMADDED  DC    C'PDS048I '
IMLINE   DC    C' LINE'
IMADDTO  DC    C' ADDED TO '
IMDONE   DC """)
r("         DC    CL8'COPY',A(CMDCOPY)\n","         DC    CL8'COPY',A(CMDCOPY)\n         DC    CL8'APPEND',A(CMDAPP)\n")
r("         DC    CL44'COPY     Copy a file: COPY old new'\n","         DC    CL44'COPY     Copy a file: COPY old new'\n         DC    CL44'APPEND   Add a text to another: APPEND from to'\n")
# These three commands get a module of their own
i=s.index("*  RENAME old new. The name is all"); e="         DROP  7,9\n"; j=s.index(e,i)+len(e)
code=s[i:j]; s=s[:i].rstrip('*\n')+"\n"+s[j:]
data=''
for n in('IMRENUSE','IMCOPUSE','IMCOPIED','IMAPPUSE','IMTEXTS','IMTOOBIG','IMADDED','IMLINE','IMADDTO','IMDONE','IMUSED','IMKIND','ICOPY','APPBUF'):
    if n=='APPBUF': data="         DS    0F\nAPPBUF   DC    X'00018000'         32 KB, just after FILEBUF\nNSAVE    DC    4F'0'\n"+data; continue
    k=s.index(f"\n{n:8} DC ")+1; l=s.index("\n",k)+1; data+=s[k:l]; s=s[:k]+s[l:]
code=code.replace("AINFOADM\n         MVI   ICOPY","ANAMEADM\n         MVI   ICOPY").replace("USING INFOADM,7","USING NAMEADM,7").replace("ISAVE","NSAVE").replace("         MVC   IOWNER(44),FNAME\n","")
code=code.replace("         ST    4,INUMBER\n","         ST    4,NSAVE\n").replace("L     3,INUMBER\n","L     3,NSAVE\n")
code=code.replace("         B     COPYDONE\n","")
code=code.replace("         BAL   11,PUTFILE\n         L     7,AINFOADM\n","         BAL   11,PUTFILE\n         L     7,ANAMEADM\n")
mod="""* ---------------------------------------------------------------------
*  NAMEADM: Name Administration
*
*  RENAME, COPY and APPEND: the commands that take two names.
* ---------------------------------------------------------------------
         DS    0D
NAMEADM  DS    0H
*
"""+code.replace("         DROP  7,9\n","")+data+"         DS    0H\n         DROP  7,9\n"
h="* ---------------------------------------------------------------------\n*  USERADM: User Administration\n"
r(h,mod+h)
r("AINFOADM DC    A(INFOADM)\n","AINFOADM DC    A(INFOADM)\nANAMEADM DC    A(NAMEADM)\n")
open('syscore.asm','w').write(s)
