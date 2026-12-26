s=open('../m17/syscore.asm').read()
def r(o,n,c=1):
    global s
    assert s.count(o)==c,(s.count(o),o); s=s.replace(o,n)
# room: the core may take 112 blocks, up to F000 in memory and block 129
r("up to block 103","up to block 129"); r("*     Blocks 104-  the","*     Blocks 130-  the")
r("""*  Before milestone 12, files could begin at block 72. The core needs
*  blocks 72 to 103 now, so files there move out of the way first.
""","""*  Before milestone 18, files could begin at block 104, or even 72. The
*  core needs blocks 72 to 129 now, so files there move out first.
""")
r("SYSLAST  DC    F'103'","SYSLAST  DC    F'129'"); r("FIRSTBLK DC    F'104'","FIRSTBLK DC    F'130'")
r("BLOCKS 0 TO 103 ARE","BLOCKS 0 TO 129 ARE",2)
r("X'40000000',2F'0',F'103'     Blocks 0 to 103","X'40000000',2F'0',F'129'     Blocks 0 to 129")
# which version, and what to do first
r("C'PCR001I LOADED FROM DEVICE '","C'PCR001I MILESTONE 18, LOADED FROM DEVICE '")
r("""         LA    3,L'HINT2
         BAL   10,TELL
""","""         LA    3,L'HINT2
         BAL   10,TELL
         L     7,AUSERADM          If there are no users yet, say how
         BAL   14,USRFIRST-USERADM(,7)   to add one
""")
r("""*
*  USRFIND: read the users,""","""*
*  USRFIRST: at an IPL, if there is no list of users yet, say what to do
*     Uses: everything but R12, R13 and R15
*
USRFIRST ST    14,USRRET
         CLC   DSKSID,ZERO
         BE    USRFIRS2
         L     9,ALIST
         CLC   0(8,9),LISTMARK
         BNE   USRFIRS2
         MVC   NAMEWORK(8),BLANKS
         BAL   10,USRFIND2
         CLC   USRENT,ZERO
         BNE   USRFIRS2
         LA    2,USRMFRST
         LA    3,L'USRMFRST
         BAL   10,TELLABS
USRFIRS2 L     14,USRRET
         BR    14
*
*  USRFIND: read the users,""")
r("USRMADD  DC    C'PUS010I ADDED USER'","USRMADD  DC    C'PUS010I ADDED. NEXT, LOG ON AT A 3270 AS'\nUSRMFRST DC    C'PUS019I NO USERS YET. ADD YOURSELF, LIKE:  /ADDUSER ANNA'")
# a sample job of PICO1 is for everybody, as RUN and REXX do it
r("""         BAL   11,FINDFILE
         LTR   9,9
         BZ    NOFILE
         USING FILE,9
         CLI   FILETYPE,0
         BNE   SHOWPROG
         MVI   LOCFILE,X'06'
         MVI   FMOVE,X'42'
         BAL   11,FILEIO
         L     7,FILEBYTS
         DROP  9
         B     SUBCOPY
""","""         L     1,AJOBFILE          Theirs, or else one of PICO1
         BALR  14,1
         USING FILE,9
         CLI   FILETYPE,0
         BNE   SHOWPROG
         MVI   LOCFILE,X'06'
         MVI   FMOVE,X'42'
         BAL   11,FILEIO
         L     7,FILEBYTS
         DROP  9
         B     SUBCOPY
""")
r("AJOBOPT  DC","AJOBFILE DC    A(JOBFILE)\nAJOBOPT  DC")
r("""*  JOBOPT: SUBMIT name CHECK,""","""*  JOBFILE: find the file of a job. If the owner was left out, and they
*  have none, take the one of PICO1.
*     Out:  R9 = its entry in the file list. Returns through R14, or
*           ends the command if there is none.
*
         USING JOBFILE,1
JOBFILE  LR    8,1
         DROP  1
         USING JOBFILE,8
         ST    14,JOBFRET
         BAL   11,FINDFILE
         LTR   9,9
         BNZ   JOBFILE2
         CLC   PARTS,ONE
         BNE   NOFILE
         MVC   HOLDOWN,OWNER
         MVC   OWNER,SYSOWNER
         BAL   11,FULLNAME
         MVC   OWNER,HOLDOWN
         BAL   11,FINDFILE
         LTR   9,9
         BNZ   JOBFILE2
         BAL   11,FULLNAME         No: complain about the first name
         B     NOFILE
JOBFILE2 L     14,JOBFRET
         BR    14
JOBFRET  DC    F'0'
         DROP  8
*
*  JOBOPT: SUBMIT name CHECK,""")
open('syscore.asm','w').write(s)
