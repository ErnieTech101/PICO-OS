/* LETTER: ask some questions, and print a letter on the paper */

SAY 'Who is the letter for?'
PARSE PULL name
SAY 'And who is it from?'
PARSE PULL sender
SAY 'Type the letter. An empty line ends it.'

lines = 0
DO FOREVER
   PARSE PULL text
   IF text = '' THEN LEAVE
   lines = lines + 1
   line.lines = text
END

IF lines = 0 THEN DO
   SAY 'You typed nothing, so there is nothing to print.'
   EXIT
END

PRINT DATE()
PRINT
PRINT 'Dear' name','
PRINT
DO i = 1 TO lines
   PRINT line.i
END
PRINT
PRINT 'Best wishes,'
PRINT sender

SAY 'Lines in your letter:' lines'. Look at the printer.'
