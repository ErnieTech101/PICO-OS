REXX is a programming language made to be easy to read and easy to write. Mike Cowlishaw began it at IBM in 1979, and people still use it on mainframes every day. PICO/OS has a small REXX of its own. This guide teaches you that one from the beginning, and you need no experience with programming.

Every program in this guide was run on PICO/OS 1.0, and the screens show what it answered. Type the programs in as you read, because that is the fastest way to learn. If you already know REXX, begin with section 13, which lists the differences.

You need a 3270 terminal, and you must be logged on. The screens here come from the user GUEST. Your own file names begin with your own user name.

## 1 Your first program

1. Type `edit hi.rexx` and press Enter. The `.rexx` at the end matters: it tells PICO/OS that the file is a REXX program.
2. Type these lines, with Enter after each one:

```rexx hi
/* HI: says hello */
SAY 'What is your name?'
PULL name
SAY 'Hello,' name
```

3. Press Enter once more on the empty line, and then F3 to save.
4. Type `rexx hi` and press Enter. When the program asks, type your name.

[[run|hi||Anna|Your first program. The line that begins with a colon is what you typed.]]

The program answers in capitals because `PULL` changes what you type. Section 2 shows how to prevent that.

That is all there is to it: write it with EDIT, and run it with REXX. To change the program, type `edit hi.rexx` again.

[[DRAWING]]

| Part | What it is |
| --- | --- |
| Comment | Anything between `/*` and `*/` is a note for people. REXX skips it. |
| Instruction | The first word says what to do. `SAY` shows a line, and `PULL` reads one. |
| Text | Words between quotes are shown exactly as you typed them |
| Variable | A name that you made up. It stands for a value, here for what was typed. |

Three rules will save you trouble:

- **Capitals make no difference**, except between quotes. `SAY`, `say` and `Say` are the same. This guide writes the words of REXX in capitals, and the names you choose in small letters.
- **One instruction goes on one line.** For a long one, end the line with a comma and go on in the next line. For two short ones on a line, put a semicolon between them.
- **Text needs quotes**, single or double, on both ends. For an apostrophe in the text, use double quotes: `"It's me"`.

**Note:** Three programs come with PICO/OS: `rexx hello`, `rexx primes` and `rexx letter`. To read one, type `show pico1.primes.rexx`. REXX looks for a program of your own first, and then for one of the system.

**Note:** You can also write a program on your PC. Save it as `hi.rexx` in the folder `system`. In the Hercules window, type `devinit 000c hi.rexx ascii`, and then `/load guest.hi.rexx`, with your own user name in place of `guest`. To run a program in that window, type `/rexx hi`, and begin your answers with a slash, too.

## 2 Talking and listening

### SAY shows a line

After `SAY` comes what you want to show. Put several things after each other, and REXX joins them with one blank between them. If a quote touches the name, there is no blank:

```rexx joins
/* JOINS: how texts are put together */
animal = 'cat'
SAY 'One' animal
SAY 'Two' animal's'
SAY 'Three' animal || 's'
```

[[run|joins|||A blank between the parts gives one blank. No blank, or two bars, gives none.]]

Look at the last line of the program. The two bars `||` join two texts without a blank, even though there are blanks around the bars.

`SAY` by itself shows an empty line.

### PULL reads a line

`PULL name` waits until somebody types a line, and puts it in `name`. It changes the letters to capitals, which makes answers easy to compare: YES, Yes and yes all become YES. To keep the letters as they were typed, use `PARSE PULL`:

```rexx names
/* NAMES: read two names from one line */
SAY 'Type your first name and your last name.'
PARSE PULL first last
SAY 'Good evening,' first'.'
SAY 'In a phone book you are' last',' first'.'
```

[[run|names||Grace Hopper|One line, taken apart into two variables]]

With several names after `PULL`, each one gets a word, and the last one gets all that is left. A period in place of a name throws a word away: `PULL . second .` keeps only the second word.

### ARG takes what came after the name

A program can also get its text at the start. `ARG` works just like `PULL`, but it takes the words that were typed after the program's name:

```rexx greet
/* GREET: rexx greet Anna */
PARSE ARG who
IF who = '' THEN who = 'stranger'
SAY 'Hello,' who
```

[[run|greet|Anna||The word after the name goes to the program]]

`ARG who` gives you capitals, and `PARSE ARG who` leaves the letters alone.

### PRINT writes on paper

`PRINT` works like `SAY`, but the line goes to the 1403 printer. The paper comes out when the program ends. You find it in the file `printer.txt`, in the folder `printer` on your PC. Section 6 has an example.

**Note:** `PRINT` is an invention of PICO/OS. Other REXXes do not have it.

## 3 Remembering: variables

A variable is a name with a value. The equal sign gives it one, and you can give it a new one at any time:

```rexx count
/* COUNT: a variable can change */
apples = 3
SAY 'I have' apples 'apples.'
apples = apples + 2
SAY 'Now I have' apples 'apples.'
SAY 'I have' pears 'pears.'
```

[[run|count|||Nobody gave a value to pears]]

Read `apples = apples + 2` from right to left: take the value of apples, add 2, and keep the result as the new value of apples.

The last line shows something typical of REXX. A variable that has no value yet stands for its own name, in capitals. If you see a word in capitals where you expected something else, you probably forgot to give it a value, or typed the name differently.

A name can have up to 50 characters. Use letters, digits and `_ ! ? # @ $`, but begin with a letter. There are no types to declare: a value is always a text, and if that text looks like a number, you can calculate with it.

## 4 Calculating

| You write | You get | What it does |
| --- | --- | --- |
| `7 + 2` | `9` | Adds |
| `7 - 2` | `5` | Subtracts |
| `7 * 2` | `14` | Multiplies |
| `7 / 2` | `3.5` | Divides |
| `7 % 2` | `3` | Divides, and drops what is left over |
| `7 // 2` | `1` | Gives only what is left over |
| `7 ** 2` | `49` | Raises to a power: 7 times 7 |
| `(7 + 2) * 3` | `27` | Does the part in parentheses first |
| `7 + 2 * 3` | `13` | Multiplying goes before adding, as in school |

Here is a program that does something useful with that:

```rexx temp
/* TEMP: Celsius to Fahrenheit. Try:  rexx temp 21 */
ARG c
IF DATATYPE(c) \= 'NUM' THEN DO
   SAY 'Type a number after the name, like:  rexx temp 21'
   EXIT 8
END
f = c * 9 / 5 + 32
SAY c 'degrees Celsius is' f 'degrees Fahrenheit.'
```

[[run|temp|21||With a number]]

[[run|temp|warm||With something else. The program checks first, and ends with return code 8.]]

`DATATYPE(c)` tells whether the value is a number, and `\=` means "is not equal to". `EXIT` ends the program, and the 8 after it is a return code. By custom, 0 means that all went well and 8 means that it did not.

A number can have up to 15 digits. The result of a division is rounded to 9 digits, so `1 / 3` is `0.333333333`. To cut off digits after the point, use `TRUNC`: `TRUNC(2 / 3, 2)` is `0.66`.

## 5 Deciding

### IF, THEN and ELSE

```rexx age
/* AGE: may you drive? */
SAY 'How old are you?'
PULL age
IF age >= 16 THEN
   SAY 'You can learn to drive.'
ELSE DO
   wait = 16 - age
   SAY 'Not yet. Years to go:' wait
END
```

[[run|age||12|The part after ELSE has two instructions, so they are between DO and END]]

After `THEN` and after `ELSE` there is room for one instruction. If you need more, put them between `DO` and `END`.

| You write | It means |
| --- | --- |
| `a = b` | Equal. Capitals count, but blanks at the ends do not. |
| `a \= b` | Not equal. `a <> b` is the same. |
| `a > b` and `a < b` | Greater, less |
| `a >= b` and `a <= b` | At least, at most |
| `a == b` | Exactly the same text, with the same blanks |
| `x & y` | Both are true |
| `x \| y` | At least one is true |
| `\x` | Not true. `\(a = b)` is the same as `a \= b`. |

A comparison has a value, too: 1 if it is true, and 0 if it is false. So a program can keep the answer, as in `adult = (age >= 18)`, and later ask `IF adult THEN`.

**Note:** Put `ELSE` on a line of its own. After `SAY 'yes' ELSE SAY 'no'` on one line, REXX takes the word ELSE as something more to say. If it must be one line, put a semicolon before `ELSE`.

### SELECT, for more than two ways

`SELECT` goes through the list from the top, and does the first one that is true. If none is, it does what comes after `OTHERWISE`:

```rexx sizes
/* SIZES: rexx sizes 250 */
ARG lines
SELECT
   WHEN lines < 50   THEN SAY 'A small program'
   WHEN lines < 500  THEN SAY 'A good size'
   OTHERWISE
      SAY 'That is a big one.'
      SAY 'Can you cut it in two?'
END
```

[[run|sizes|250||The second WHEN is the first one that is true]]

[[run|sizes|900||OTHERWISE can have several instructions, without DO]]

## 6 Repeating

Everything between `DO` and `END` can be done again and again. What you write after `DO` says how often:

| You write | How often |
| --- | --- |
| `DO 10` | Ten times |
| `DO i = 1 TO 10` | Ten times, and `i` counts: 1, 2, 3 and so on |
| `DO i = 10 TO 1 BY -1` | The same, but counting down |
| `DO WHILE money > 0` | As long as it is true. REXX looks before each round. |
| `DO UNTIL answer = 'YES'` | Until it is true. REXX looks after each round, so there is always at least one. |
| `DO FOREVER` | Until something inside says `LEAVE` |

```rexx launch
/* LAUNCH: a countdown */
DO i = 5 TO 1 BY -1
   SAY i
END
SAY 'Lift-off!'
```

[[run|launch|||A loop that counts down]]

`LEAVE` ends the loop at once, and the program goes on after `END`. `ITERATE` skips the rest of this round, and begins the next one.

```rexx adder
/* ADDER: adds up what you type */
total = 0
SAY 'Type numbers. An empty line ends it.'
DO FOREVER
   PULL n
   IF n = '' THEN LEAVE
   IF DATATYPE(n) \= 'NUM' THEN DO
      SAY 'That is not a number.'
      ITERATE
   END
   total = total + n
END
SAY 'Together:' total
```

[[run|adder||12/six/30.5/|LEAVE and ITERATE at work]]

A loop can be inside another one. This program prints a table of ten rows. For each row, the inner loop makes ten numbers:

```rexx table
/* TABLE: prints a multiplication table */
DO row = 1 TO 10
   line = ''
   DO col = 1 TO 10
      line = line RIGHT(row * col, 4)
   END
   PRINT line
END
SAY 'Look at the printer.'
```

[[paper|table||The paper in the printer. PICO/OS adds the heading.]]

`RIGHT(x, 4)` makes the number four places wide, so that the columns line up.

**If a loop never ends:** wait a second, and press F3. That stops the program.

## 7 Lists

A list keeps many values under one name. Put a period and a number after the name: `item.1` is the first, `item.2` the second. The number can be a variable, and that makes lists useful:

```rexx pack
/* PACK: make a list, and show it */
count = 0
SAY 'What are you taking along? An empty line ends it.'
DO FOREVER
   PARSE PULL thing
   IF thing = '' THEN LEAVE
   count = count + 1
   item.count = thing
END
SAY 'You have' count 'things:'
DO i = 1 TO count
   SAY RIGHT(i, 3)'.' item.i
END
```

[[run|pack||Tent/Lantern/Matches/|Three things in a list]]

When `count` is 2, `item.count` means `item.2`. The program has to count for itself, because REXX does not know how long a list is.

What follows the period need not be a number. After `who = 'ANNA'`, the name `phone.who` means `phone.ANNA`. In this way you can look things up by name.

`score. = 0`, with a period and nothing after it, gives every member of the list the value 0, also those that you have not used yet.

## 8 Working with text

### Functions

A function takes something and gives something back. Its name has a `(` right after it, without a blank. You can use one wherever a value can stand:

| You write | You get | What it does |
| --- | --- | --- |
| `LENGTH('mainframe')` | `9` | Counts the characters |
| `UPPER('Tape 7')` | `TAPE 7` | Changes to capitals |
| `LEFT('mainframe', 4)` | `main` | Takes characters from the left |
| `RIGHT('mainframe', 5)` | `frame` | Takes characters from the right |
| `SUBSTR('mainframe', 5, 3)` | `fra` | Takes 3 characters, beginning at the 5th |
| `POS('frame', 'mainframe')` | `5` | Tells where a text begins in another, or 0 |
| `WORDS('one two three')` | `3` | Counts the words |
| `WORD('one two three', 2)` | `two` | Takes one word |
| `STRIP('  tape  ')` | `tape` | Takes the blanks off both ends |
| `COPIES('=', 8)` | `========` | Repeats a text |
| `REVERSE('disk')` | `ksid` | Turns a text around |

Functions can be inside each other. This one draws a box around a text:

```rexx box
/* BOX: rexx box any text */
PARSE ARG text
line = COPIES('*', LENGTH(text) + 4)
SAY line
SAY '*' text '*'
SAY line
```

[[run|box|PICO/OS says hello||The box is always as wide as it must be]]

### PARSE VAR takes a text apart

`PARSE VAR text first rest` puts the first word of `text` in `first`, and what is left in `rest`. If you put what is left back in `text`, you can go through a text word by word:

```rexx longest
/* LONGEST: find the longest word in a line */
SAY 'Type a line.'
PARSE PULL text
longest = ''
DO WHILE text \= ''
   PARSE VAR text word text
   IF LENGTH(word) > LENGTH(longest) THEN longest = word
END
SAY 'The longest word is' longest'.'
```

[[run|longest||The operator mounted another tape|Each round takes one word off the front, until nothing is left]]

## 9 Parts of a program

When a program grows, give each part a name. `CALL cheer` goes to the line `cheer:`, does what is there, and comes back at `RETURN`:

```rexx party
/* PARTY: the same part, used twice */
who = 'Anna'
CALL cheer
who = 'Fred'
CALL cheer
SAY 'That was all.'
EXIT

cheer:
   DO 2
      SAY 'Hip hip'
   END
   SAY 'Hooray for' who'!'
RETURN
```

[[run|party|||One part, called two times]]

- The name with the colon is called a **label**.
- **Put `EXIT` before the first label.** Without it, the program walks on into the part below, although nobody called it.
- A part shares all variables with the rest of the program. To give it something, set a variable first, as `who` does here. It can leave its answer in a variable, too.

## 10 Commanding PICO/OS

### Commands in a program

A line that is not a REXX instruction goes to PICO/OS as a command. Put it in quotes. Afterward, the variable `RC` has the return code: 0 if it went well, 4 after a warning, and 8 after an error.

```rexx backup
/* BACKUP: rexx backup notes */
ARG name
IF name = '' THEN DO
   SAY 'Which file? Type it after the name.'
   EXIT 8
END
'COPY' name name'OLD'
IF RC = 0 THEN SAY 'Your copy is safe.'
ELSE SAY 'There is no copy. The return code is' RC
EXIT RC
```

[[run|backup|notes||The first line of the answer comes from COPY, and the second from the program]]

[[run|backup|nothing||The same program, with a file that does not exist]]

`name` is outside the quotes because it is a variable. REXX puts its value in first, and then sends the whole line to PICO/OS: here, `COPY NOTES NOTESOLD`. If you run it a second time, COPY refuses, because there is a file NOTESOLD already.

- Quotes prevent surprises. `'PRINT NOTES'` is the command that prints a file, but `PRINT notes` is the REXX instruction that prints one line.
- A program can start another one: `'REXX HI'`. Counting the first, five programs can be inside each other. They do not share their variables.
- These commands do not work in a program: `SUBMIT`, `EDIT`, `LOGOFF`, `PASSWORD` and `HALT`.
- What a command shows goes to the screen. A program cannot catch it, only its return code.

### A program in a job

In a job, `PGM=REXX` runs your program, and `PARM` holds its name and the text for it:

```text nightly.job
//NIGHTLY  JOB
//SAVE     EXEC PGM=REXX,PARM='BACKUP DIARY'
//SORRY    EXEC CMD='ECHO NO BACKUP TONIGHT',WHEN=FAILED
```

[[job|nightly|The job looks at the return code from EXIT. There is no file DIARY here, so the second step runs.]]

This is why `EXIT RC` is worth the trouble. A code of 8 or more tells the job that the step failed.

## 11 When something goes wrong

This program works out an average, but it has a weak spot:

```rexx average
/* AVERAGE: rexx average 7 8 9 */
ARG numbers
n = WORDS(numbers)
total = 0
DO i = 1 TO n
   total = total + WORD(numbers, i)
END
SAY 'The average is' total / n
```

[[run|average|7 8 9||So far, so good]]

[[run|average|||Without numbers, n is 0]]

You see three things: what is wrong, the number of the line, and the line itself. If you would like to know more, type `explain`:

[[explain||EXPLAIN tells more about the last message]]

### Watch it work

If a program does something you do not understand, put the line `TRACE ON` in it. REXX then shows each line just before it does it, with its number. `TRACE OFF` ends that.

```rexx watch
/* WATCH: see what a loop does */
TRACE ON
DO i = 1 TO 2
   SAY i * i
END
```

[[run|watch|||The lines with two dashes come from TRACE]]

A simple `SAY` can be just as good. `SAY 'n is' n` in the right place often shows the mistake.

### Stop a program

| The program is | Do this |
| --- | --- |
| Running, and does not end | Wait a second, and press F3 |
| Showing `MORE...` at the bottom | Press Enter to go on, or F3 to skip the rest |
| Waiting for you to type something | Answer it. F3 answers with a period, so a program can use that as a sign to stop. |
| Out of control, whatever you press | Type `ext` in the Hercules window, without a slash |

### Mistakes that everybody makes

| The message says | Look for |
| --- | --- |
| `PRX010E` A QUOTE HAS NO PARTNER | A quote missing at one end, or an apostrophe inside single quotes. Write `"It's"`. |
| `PRX013E` THIS THEN OR ELSE HAS NO IF | Two instructions between `THEN` and `ELSE`. Put them between `DO` and `END`. |
| `PRX015E` THIS HAS NO END | A `DO` or `SELECT` without its `END`. Indent the lines in between, and you will see it. |
| `PRX018E` A VALUE IS MISSING | A line that stops too early, such as `x = 3 +` |
| `PRX019E` THE LAST PART MAKES NO SENSE HERE | Something extra at the end, often a word from a bigger REXX |
| `PRX020E` THIS NEEDS A NUMBER | Calculating with a text, or with a variable that has no value yet |
| `PRX024E` THIS NEEDS 1 OR 0 | An `IF` without a comparison, such as `IF x THEN` when x is 7 |
| `PRX025E` THERE IS NO SUCH FUNCTION | A misspelled function, or one that this REXX does not have |
| `PRX029E` THERE IS NO SUCH LABEL | A `CALL` with a name that has no line with a colon |
| `PCR002E` THAT IS NOT A COMMAND | A misspelled instruction, such as `SYA`. REXX did not know the word, so it sent the line to PICO/OS. |

The program goes on after `PCR002E`, so that message can be far away from other trouble. All the other messages in this table end the program.

## 12 All together: a quiz

This program uses nearly everything in this guide: `ARG`, a loop, `SELECT`, functions and two parts with a name of their own.

```rexx sums
/* SUMS: a quiz. Try:  rexx sums   or:  rexx sums 3 */
ARG many
IF many = '' THEN many = 5
IF DATATYPE(many) \= 'NUM' THEN DO
   SAY 'Type a number after the name, like:  rexx sums 3'
   EXIT 8
END

good = 0
DO i = 1 TO many
   CALL ask
   IF answer = '.' THEN LEAVE           /* F3 was pressed */
   CALL check
END
SAY 'Good answers:' good
EXIT

ask:
   a = RANDOM(2, 10)
   b = RANDOM(2, 10)
   SAY 'Question' i': how much is' a 'times' b'?'
   PULL answer
RETURN

check:
   SELECT
      WHEN answer = a * b THEN DO
         SAY 'Yes!'
         good = good + 1
      END
      WHEN answer = '' THEN SAY 'It is' a * b'.'
      OTHERWISE SAY 'No, it is' a * b'.'
   END
RETURN
```

[[quiz|sums|3|Three questions, with one mistake]]

Ideas for making it your own:

- Let it ask for subtraction, too. `RANDOM(1, 2)` can choose which.
- Print a certificate with `PRINT` if every answer was good.
- Remember the wrong ones in a list, and ask them again at the end.

## 13 If you already know REXX

Nearly everything in this guide works as you expect. This is what PICO/OS does not have, or does in its own way:

| In other REXXes | In PICO/OS 1.0 |
| --- | --- |
| Functions of your own, `CALL part x`, `RETURN x`, `PROCEDURE` | Not there. `CALL` takes only the name of a label, and all variables are shared. |
| `PARSE VAR x a ',' b`, `PARSE VALUE`, `PARSE SOURCE` | `PARSE` knows only `PULL`, `ARG` and `VAR`, with `UPPER` in front if you like. It splits at blanks, and periods work. |
| `EXECIO`, `LINEIN`, `LINEOUT` | A program cannot read or write files. It can only give commands. |
| `INTERPRET`, `SIGNAL`, `DROP`, `NUMERIC`, `PUSH`, `QUEUE`, `ADDRESS` | Not there. REXX takes them for commands, and you get `PCR002E`. |
| `LEAVE i` and `ITERATE i` | The name is ignored, and there is no message. They always work on the innermost loop. |
| `TRACE R`, `TRACE I` and so on | Only `TRACE ON` and `TRACE OFF` |
| `&&` | Not there. Write `x \= y` for "one of the two, but not both". |
| `TRANSLATE` with tables, `STRIP` with options, `DATATYPE(x, 'W')`, `DATE('U')`, `TIME('S')` | Only the simplest form of each. `TRANSLATE(x)` is the same as `UPPER(x)`. |
| `DATE()` | Gives 2026-12-29, and not 29 Dec 2026 |
| `1E5`, `'C1'x` | Not there |
| Nine digits, or more with `NUMERIC DIGITS` | Always 15 digits, and 9 for the result of a division |
| `SAY` | Lines over 130 characters go on in the next line |
| `PRINT` | Our own: a line for the printer |

The first line need not be a comment with the word REXX in it, as it must on some systems. To take a program from here to a big mainframe, add that comment, replace `PRINT` and `UPPER(x)`, and look at `DATE()` and the commands in quotes. The rest should need little or no change.

## 14 Quick reference

### Instructions

| Instruction | What it does |
| --- | --- |
| `name = value` | Gives a variable a value |
| `SAY value` | Shows a line |
| `PRINT value` | Prints a line on the 1403 |
| `PULL a b` | Reads a line, in capitals |
| `ARG a b` | Takes the text that was typed after the program's name, in capitals |
| `PARSE PULL a b` | Reads a line as it is |
| `PARSE ARG a b` | Takes the text after the name as it is |
| `PARSE VAR x a b` | Takes the words of `x` apart |
| `IF ... THEN ...` | Does something if it is true |
| `ELSE ...` | Does something if it was not |
| `SELECT` `WHEN` `OTHERWISE` `END` | Does the first one that is true |
| `DO ... END` | Holds instructions together, or repeats them |
| `LEAVE` | Ends the loop |
| `ITERATE` | Begins the next round of the loop |
| `CALL part` | Does the part after the label `part:` |
| `RETURN` | Goes back to where the `CALL` was |
| `EXIT code` | Ends the program, with a return code |
| `NOP` | Does nothing. Handy after `THEN`. |
| `TRACE ON` `TRACE OFF` | Shows each line before it is done, or stops that |
| `'command'` | Gives PICO/OS a command. `RC` is its return code. |

### Operators

From what is done first to what is done last. Parentheses go before everything.

| Operator | What it does |
| --- | --- |
| `\x` `-x` `+x` | Not, minus, plus, in front of a value |
| `**` | Power |
| `*` `/` `%` `//` | Multiply, divide, divide without the rest, the rest |
| `+` `-` | Add, subtract |
| a blank, or `\|\|` | Join two texts, with a blank or without |
| `=` `\=` `<>` `>` `<` `>=` `<=` `==` `\==` | Compare |
| `&` | And |
| `\|` | Or |

If your keyboard has no `\`, use `^` for "not".

### Functions

| Function | What you get |
| --- | --- |
| `ABS(n)` | The number without its minus sign |
| `COPIES(text, n)` | The text, n times |
| `DATATYPE(x)` | `NUM` or `CHAR` |
| `DATE()` | Today, such as 2026-12-29 |
| `LEFT(text, n)` | The first n characters |
| `LENGTH(text)` | How many characters it has |
| `MAX(a, b)` `MIN(a, b)` | The largest, the smallest. Up to 20 numbers. |
| `POS(what, text)` | Where it is, or 0. A third value says where to begin looking. |
| `RANDOM(low, high)` | A number by chance. `RANDOM()` is from 0 to 999. |
| `REVERSE(text)` | The text backward |
| `RIGHT(text, n)` | The last n characters |
| `STRIP(text)` | The text without blanks at its ends |
| `SUBSTR(text, start, n)` | n characters from the middle. Without n, all the rest. |
| `TIME()` | The time, such as 21:15:00 |
| `TRUNC(n, digits)` | The number, cut off after so many digits. It does not round. |
| `UPPER(text)` `TRANSLATE(text)` | The text in capitals |
| `WORD(text, n)` | The nth word |
| `WORDS(text)` | How many words |

If a text is too short for `LEFT`, `RIGHT` or `SUBSTR`, blanks fill it up. One more value chooses another character: `RIGHT(7, 3, '0')` is `007`.

### Limits

| What | At most |
| --- | --- |
| A line of a program | 80 characters |
| A program | 16,384 characters, and about 640 instructions |
| A line that somebody types for `PULL` | 80 characters |
| A command | 80 characters |
| All variables together | About 11,000 characters |
| The name of a variable | 50 characters |
| A number | 15 digits |
| `DO`, `IF`, `SELECT` or `CALL` inside each other | About 20 |
