A job is a list of steps that PICO/OS does one after the other. You write the list once, and from then on one command does all of it. The big mainframes work through thousands of jobs every night. On IBM systems, the steps are written in JCL, Job Control Language, which has a reputation for being hard. PICO/OS has a small job language of its own, PJL, the PICO Job Language. It has only three statements, and this guide teaches all of it.

Every job in this guide was run on PICO/OS 1.0, and the screens show what it answered. Type the jobs in as you read, in the order of the guide, because later jobs use files that earlier ones have made. If you already know JCL, begin with section 12, which lists the differences.

You need a 3270 terminal, and you must be logged on. The screens here come from the user GUEST. Your own file names begin with your own user name.

## 1 Your first job

1. Type `edit hello.job` and press Enter. The `.job` at the end matters: it tells PICO/OS that the file is a job.
2. Type these lines, with Enter after each one:

```job hello
//HELLO    JOB
//STEP1    EXEC PGM=COPY
//SYSIN    DD   *
Good evening, operator.
/*
//SYSOUT   DD   SYSOUT=*
```

3. Press Enter once more on the empty line, and then F3 to save.
4. Type `submit hello` and press Enter.

[[run|submit hello||Your first job. One line of it is the greeting, and the rest is PICO/OS telling you how the job went.]]

To submit a job means to hand it in, as people once handed a deck of cards to the operator.

Every job is built in the same way: the job holds steps, and a step holds its files.

[[DRAWING]]

The three words in the middle are the whole language:

| Statement | What it says |
| --- | --- |
| `JOB` | Here begins a job, and this is its name |
| `EXEC` | Here is a step: run this program. EXEC is short for execute. |
| `DD` | Here is a file, a printer or a screen for that step. DD is short for data definition. |

The program COPY does one simple thing: it reads lines from a place called SYSIN and writes them to a place called SYSOUT. It does not know what these places are. The DD statements decide that, and section 4 shows why this is so useful.

### What the answer means

| Line | What it tells you |
| --- | --- |
| `PJL001I` JOB HELLO STARTED | The whole job was checked, and it is correct |
| `PJL003I` STEP STEP1 RUNS COPY | A step begins. After this line comes what the step shows. |
| `PTL001I` COPY: LINES COPIED | A message from the program COPY |
| `PJL002I` JOB HELLO ENDED | The job is over. Below it is one line for each step. |
| `PJL010I` STEP1 COPY RETURN CODE 0 | How the step went. 0 means that all went well. |

**Note:** Three jobs come with PICO/OS: `submit demo`, `submit diary` and `submit paper`. To read one, type `show pico1.demo.job`. SUBMIT looks for a job of your own first, and then for one of the system.

## 2 How to write a statement

A statement has up to four parts, with at least one blank between them:

| Part | Example | What it is |
| --- | --- | --- |
| Slashes | `//` | They say: this line is a statement, and not data. The name follows without a blank. |
| Name | `STEP1` | A name that you choose, with at most 8 characters |
| Operation | `EXEC` | One of the three words: JOB, EXEC or DD |
| Details | `PGM=COPY` | What the operation needs to know |

These rules will save you trouble:

- **No blanks inside the details.** Put commas between them, and nothing else: `PGM=HELLO,PARM=Anna`. The first blank ends the details, and anything after it is a remark that PICO/OS skips.
- **One statement goes on one line**, with at most 80 characters.
- **Capitals make no difference.** Only the text between quotes and the data stay as you typed them.
- **A line that begins with `//*` is a remark** for people. Use remarks to say what the job is for. A year from now, you will be glad of them.
- **JOB and DD need a name.** A step can do without one. PICO/OS then calls it STEP01, STEP02 and so on.

It is a custom to line the words up in columns, as this guide does. PICO/OS does not mind if you don't.

Even the slashes are optional. This is the same job in its shortest form:

```job short
short job
step1 exec pgm=copy
sysin dd *
Good evening, operator.
/*
sysout dd sysout=*
```

[[run|submit short||The same job without slashes, columns and capitals]]

The guide keeps the slashes, because they make it easy to see what is a statement and what is data. It is also what you will see on a big mainframe.

## 3 Let the job explain itself

### EXPLAIN tells you what happens

Put the word `explain` after the name of a job, and it runs as usual, but tells you at every step what it is doing:

[[run|submit hello explain||The lines that begin with two dashes are the explanations]]

Do this whenever you are not sure what a job does, also with the jobs in this guide.

### CHECK looks for mistakes

PICO/OS reads the whole job before it runs the first step. If one statement is wrong, nothing runs at all. This job has a mistake in its last line:

```job wrong
//WRONG    JOB
//STEP1    EXEC PGM=COPY
//SYSIN    DD   *
Good evening, operator.
/*
//SYSOUT   DD   SYSOTU=*
```

[[run|submit wrong||The message has the number of the line. All lines count, also the data.]]

`PJL031E` is the number of the message. For more about it, type `explain` and the number. You can leave out the last letter:

[[run|explain pjl031||EXPLAIN tells more about a message]]

The last word should have been `SYSOUT=*`. PICO/OS stops at the first mistake, so after you correct it, there may be another one below.

If you only want to know whether a job is correct, put `check` after its name. It looks at the statements and makes sure that the programs exist, but runs nothing:

[[run|submit hello check||Nothing was run]]

CHECK cannot know whether the files will be there when the job needs them.

## 4 DD: where it comes from, where it goes

A program in a job does not know the names of your files. It asks for "my input", which it calls SYSIN, and "my output", SYSOUT. The DD statements connect these two names to something real:

| You write | It stands for |
| --- | --- |
| `DD *` | The lines that follow in the job, up to `/*` |
| `DD DSN=MEMBERS` | Your file MEMBERS. DSN is short for data set name, and data set is the mainframe word for a file. |
| `DD DSN=MEMBERS,APPEND` | The same file, but new lines go to its end |
| `DD SYSOUT=*` | Your screen |
| `DD SYSOUT=A` | The printer |

So the same program can do quite different things. Here COPY makes a file. Let us say that you look after the members of a computer club:

```job members
//MEMBERS  JOB
//*  Make the list of members
//STEP1    EXEC PGM=COPY
//SYSIN    DD   *
Grace Hopper
Ada Lovelace
Fred Brooks
/*
//SYSOUT   DD   DSN=MEMBERS
```

[[run|submit members||The output went to a file, so it is not on the screen]]

[[run|show members||The new file]]

If there is a file of that name already, its old text goes away, and the new one takes its place. There is no warning.

### Add to a file

With `,APPEND` after the name, the old text stays, and the new lines go below it:

```job more
//MORE     JOB
//STEP1    EXEC PGM=COPY
//SYSIN    DD   *
Gene Amdahl
/*
//SYSOUT   DD   DSN=MEMBERS,APPEND
```

[[run|submit more||This job adds one line]]

[[run|show members||The file has grown. If you submit the job again, Gene Amdahl is in it twice.]]

### Print it

`SYSOUT=A` sends the output to the 1403 printer. The A is a class: big mainframes use such letters to sort their output into piles.

```job paper1
//PAPER1   JOB
//STEP1    EXEC PGM=COPY
//SYSIN    DD   DSN=MEMBERS
//SYSOUT   DD   SYSOUT=A
```

[[run|submit paper1||COPY says how many lines there were. The lines themselves are on the paper.]]

You find the paper in the file `printer.txt`, in the folder `printer` on your PC. The first page has the name of the job and its owner in large letters, so that you can find it in the pile. The list is on the next page:

[[paper||The second page. PICO/OS adds the heading.]]

Look at what happened in this section. COPY made a file, added to it and printed it, and it was the same program every time. **To change where something goes, change the DD statement and not the program.** That is the big idea behind job control.

**Note:** The names are those of files that you may use: your own, those of the system, such as `DSN=PICO1.DEMO.JOB`, and those of others who gave you a permit. For a file of somebody else, write the full name, such as `DSN=ANNA.NOTES.TEXT`. You can write only to your own files.

## 5 Programs for your steps

`PGM=` names the program. These come with PICO/OS:

| Program | What it does in a job |
| --- | --- |
| `COPY` | Copies the lines of SYSIN to SYSOUT |
| `SORT` | Puts the lines of SYSIN in order, and writes them to SYSOUT |
| `REXX` | Runs a REXX program. Section 8 is about this. |
| `HELLO` | Says hello, and shows the text you give it. It needs no DD statement. |

A program of your own works, too. PICO/OS looks for yours first, and then for one of the system.

### SORT

```job sortit
//SORTIT   JOB
//STEP1    EXEC PGM=SORT
//SYSIN    DD   DSN=MEMBERS
//SYSOUT   DD   SYSOUT=*
```

[[run|submit sortit||In order, on the screen. The file MEMBERS itself has not changed.]]

SORT compares the lines from the left, character by character. That has two surprises:

- All small letters come before all capitals, and the digits come last. That is the order of the characters inside an IBM mainframe.
- Numbers are only characters here, so 10 comes before 9. Write 09 if you want it first.

It can sort up to 400 lines.

### PARM gives the program a text

Some programs want to know a little more. `PARM=` hands them a text. SORT knows one: `DOWN` sorts from last to first.

```job downit
//DOWNIT   JOB
//STEP1    EXEC PGM=SORT,PARM=DOWN
//SYSIN    DD   DSN=MEMBERS
//SYSOUT   DD   SYSOUT=*
```

[[run|submit downit||The same list, from the end to the beginning]]

If the text has blanks or commas in it, put it between single quotes: `PARM='Good day, Anna'`. There cannot be an apostrophe inside.

## 6 More than one step

So far, each job had one step, and a command could have done the same. Jobs become useful when one step hands its result to the next. This one sorts the members into a new file, and then prints that file:

```job two
//TWO      JOB
//*
//*  Step 1 puts the members in order
//*
//SORTIT   EXEC PGM=SORT
//SYSIN    DD   DSN=MEMBERS
//SYSOUT   DD   DSN=SORTED
//*
//*  Step 2 shows the result
//*
//SHOWIT   EXEC PGM=COPY
//SYSIN    DD   DSN=SORTED
//SYSOUT   DD   SYSOUT=*
```

[[run|submit two||Two steps, and a line for each at the end]]

The file SORTED is the bridge between the two steps. The first one writes it, and the second one reads it. PICO/OS saves the file when a step has ended, so the next step finds it on the disk.

Each step has its own DD statements. That is why SYSIN can be there twice, with a different file each time.

**Note:** A step can read a file and write to the same one. `SYSIN DD DSN=MEMBERS` and `SYSOUT DD DSN=MEMBERS` with SORT put the file itself in order.

### Commands as steps

A step can also be a PICO/OS command, just as you would type it. Write `CMD=` in place of `PGM=`, and put the command between single quotes. Here, the last step clears up:

```job clean
//CLEAN    JOB
//SORTIT   EXEC PGM=SORT
//SYSIN    DD   DSN=MEMBERS
//SYSOUT   DD   DSN=SORTED
//SHOWIT   EXEC CMD='SHOW SORTED'
//REMOVE   EXEC CMD='DELETE SORTED'
```

[[run|submit clean||The file SORTED is only there while the job needs it]]

A command needs no DD statements. Nearly all commands work. The exceptions are `SUBMIT`, `EDIT`, `LOGOFF`, `PASSWORD` and `HALT`, which are for people.

## 7 When a step fails

### The return code

Every step ends with a number, its return code:

| Code | What it means | What the job does |
| --- | --- | --- |
| 0 | All went well | Goes on |
| 4 | A warning, such as "nothing to copy" | Goes on |
| 8 | It did not work | Skips the steps that follow |
| 12 or more | It is serious | Skips the steps that follow |

A program chooses its own code. For a command, the last message decides: it gives 4 if the number of the message ends in W, and 8 if it ends in E.

This job reads a file that does not exist:

```job lost
//LOST     JOB
//SORTIT   EXEC PGM=SORT
//SYSIN    DD   DSN=NOWHERE
//SYSOUT   DD   DSN=SORTED
//SHOWIT   EXEC CMD='SHOW SORTED'
```

[[run|submit lost||Step 2 was skipped. Without step 1, it has nothing to show.]]

That is a good thing. Imagine a job that copies a file and then deletes the old one. If the copy fails, you want the old one to stay.

### WHEN decides which steps run

Sometimes a step should run just because something went wrong. Put `WHEN=` on its EXEC statement:

| You write | The step runs |
| --- | --- |
| `WHEN=OK` | Only if all went well so far. This is the same as no WHEN at all. |
| `WHEN=FAILED` | Only if a step before it has failed |
| `WHEN=ALWAYS` | In any case |

```job safe
//SAFE     JOB
//SORTIT   EXEC PGM=SORT
//SYSIN    DD   DSN=MEMBERS
//SYSOUT   DD   DSN=SORTED
//GOOD     EXEC CMD='ECHO The list is ready.'
//BAD      EXEC CMD='ECHO There is no list. Look above.',WHEN=FAILED
//CLOCK    EXEC CMD='TIME',WHEN=ALWAYS
```

[[run|submit safe||All went well, so the step BAD was skipped]]

To see the other side, take the file away for a moment. Type `rename members hidden`, and submit the job again:

[[do|rename members hidden]]

[[run|submit safe||The same job, but now GOOD was skipped, and BAD ran]]

[[do|rename hidden members]]

Type `rename hidden members` to get your list back.

Once a step has failed, the job stays "failed" to its end, even if a later step goes well. A step with `WHEN=FAILED` can tell you about the trouble, but it does not make the steps after it run again.

## 8 A REXX program in a job

A job can go through a list, but it cannot calculate, repeat or ask. REXX can. `PGM=REXX` runs a REXX program, and `PARM` holds the program's name and the text for it.

This little program asks a question. It answers the job with a return code: 0 for yes, and 8 for no.

```rexx askme
/* ASKME: ask a question. 0 means yes, 8 means no */
PARSE ARG question
SAY question
PULL answer
IF LEFT(answer, 1) = 'Y' THEN EXIT 0
EXIT 8
```

Write it with `edit askme.rexx`. Then write the job:

```job maybe
//MAYBE    JOB
//ASK      EXEC PGM=REXX,PARM='ASKME Shall I print the list?'
//PRINTIT  EXEC CMD='PRINT MEMBERS'
//NO       EXEC CMD='ECHO Nothing was printed.',WHEN=FAILED
```

[[run|submit maybe|yes|The answer is yes, so the list goes to the printer]]

[[run|submit maybe|no|The answer is no. The code 8 is no accident here: it is how ASKME says no.]]

A program that ends with `EXIT`, and nothing after it, gives the code 0.

When is it better to write a job, and when a REXX program?

| You want to | Write |
| --- | --- |
| Run programs such as SORT, which work with SYSIN and SYSOUT | A job |
| Send the result to a file today, and to the printer tomorrow | A job |
| Have a list at the end that shows how each step went | A job |
| Calculate, repeat something or work with words | A REXX program |
| Do both | A job with a REXX program in one of its steps |

To learn the language, read the [PICO/OS REXX Guide](rexx.html).

## 9 All together: new members

This job uses nearly everything in this guide. It adds two new members to the list, puts the list in order and prints it. At the end, it tells you how that went.

```job joinup
//JOINUP   JOB
//*
//*  Put the new members between the DD * and the /*
//*
//ADD      EXEC PGM=COPY
//SYSIN    DD   *
Margaret Hamilton
Betty Holberton
/*
//SYSOUT   DD   DSN=MEMBERS,APPEND
//*
//*  Put the whole list in order. It is read first, and then replaced.
//*
//SORTIT   EXEC PGM=SORT
//SYSIN    DD   DSN=MEMBERS
//SYSOUT   DD   DSN=MEMBERS
//*
//*  Print it
//*
//PAPER    EXEC PGM=COPY
//SYSIN    DD   DSN=MEMBERS
//SYSOUT   DD   SYSOUT=A
//*
//DONE     EXEC CMD='ECHO The new list is in the printer.'
//SORRY    EXEC CMD='ECHO Something went wrong. Look above.',WHEN=FAILED
```

[[run|submit joinup||Five steps, with one command]]

[[paper||The new list]]

Ideas for making it your own:

- Before the first step, copy MEMBERS to another file, so that you can go back.
- Ask with ASKME before the list is printed.
- Add a line with the news of the week to a file DIARY, with `,APPEND`.

## 10 When something goes wrong

### Mistakes that everybody makes

These messages come before the job starts. Nothing was run, so just correct the line and submit the job again.

| The message says | Look for |
| --- | --- |
| `PJL021E` THIS IS NOT A JOB, EXEC OR DD STATEMENT | A blank after the slashes, a misspelled word, or data that is not between `DD *` and `/*` |
| `PJL025E` A JOB MUST BEGIN WITH A JOB STATEMENT | The first line should look like `//MYJOB JOB` |
| `PJL026E` A DD STATEMENT MUST COME AFTER AN EXEC | A DD above its step. It belongs below. |
| `PJL030E` THIS STEP ALREADY HAS A DD OF THAT NAME | A second SYSIN, often because the EXEC statement between two steps is missing |
| `PJL031E` WHAT COMES AFTER EXEC OR DD IS NOT VALID | A misspelled word such as `SYSOTU=`, a blank after a comma, or an apostrophe inside quotes |
| `PJL032E` EXEC NEEDS PGM= OR CMD=, AND A NAME | A step without a program. A program is only one word, without periods. |
| `PJL033E` THE QUOTE AFTER PARM= OR CMD= HAS NO PARTNER | A quote missing at the end |

These come while the job runs, or in the list at the end:

| The message says | Look for |
| --- | --- |
| `PDS010E` THERE IS NO FILE | A misspelled name after `DSN=`, or a file that an earlier step should have made |
| `PJL005E` THERE IS NO DD STATEMENT CALLED SYSIN | A step without its input |
| `PJL006E` THE PROGRAM CANNOT USE THIS DD THAT WAY | Input and output mixed up, such as `SYSIN DD SYSOUT=*` |
| `PJL011W` SKIPPED | A step before it that failed. If the step has `WHEN=FAILED`, a skip is good news. |
| `PJL014E` COULD NOT START | A misspelled program. CHECK would have found it. |
| `PJL015E` ITS OUTPUT WAS NOT SAVED | The message just above it, which says why |

Type `explain` and the number, such as `explain pjl031`, to read more about any message.

### Surprises

- **The command does only half of what you typed.** Without quotes, a command ends at the first blank. `CMD=SHOW MEMBERS` runs only SHOW. Write `CMD='SHOW MEMBERS'`. Only single quotes work.
- **The output is on the screen, although nobody asked for that.** A step without a SYSOUT statement writes to the screen, and so does `SYSOUT=` with any letter other than A.
- **The file still has its old text.** If a program writes nothing, or is stopped, the file stays as it was.
- **The rest of the job never ran.** A line with only `//` ends the job. PICO/OS does not even look at what comes after it.

### Stop a job

| The job is | Do this |
| --- | --- |
| Running, and does not end | Wait a second, and press F3. No other step runs, not even one with `WHEN=ALWAYS`. |
| Showing `MORE...` at the bottom | Press Enter to go on |
| Waiting for an answer | It is a program that asks, so type the answer |
| Out of control, whatever you press | Type `ext` in the Hercules window, without a slash |

## 11 Cards, for the real feeling

Jobs were once decks of punched cards. The operator put them in the reader, one job after the other. You can still do that in the Hercules window, which is the console of the machine:

1. Write a job on your PC, and save it as `my.job` in the folder `system`.
2. Type `devinit 000c my.job ascii`. That puts the cards in the reader. There is no slash, because it is a Hercules command.
3. Type `/submit`, without a name. PICO/OS reads the job from the cards and runs it.

To keep the job on the disk, type `/load guest.my.job` in step 3 instead, with your own user name in place of `guest`. Then you can submit it at your terminal, as often as you like.

To run a job of the disk in that window, type `/submit diary`.

## 12 If you already know JCL

PJL looks like JCL on purpose, so that what you learn in one helps you in the other. This job in JCL makes a file of members, like the one in section 4. It is written for z/OS, and does not run on PICO/OS:

```
//MEMBERS  JOB  (ACCT),'ANNA',CLASS=A,MSGCLASS=X
//STEP1    EXEC PGM=IEBGENER
//SYSPRINT DD   SYSOUT=*
//SYSIN    DD   DUMMY
//SYSUT1   DD   *
Grace Hopper
Ada Lovelace
Fred Brooks
/*
//SYSUT2   DD   DSN=ANNA.MEMBERS.TEXT,DISP=(NEW,CATLG,DELETE),
//             UNIT=SYSDA,SPACE=(TRK,(1,1)),
//             DCB=(RECFM=FB,LRECL=80)
```

You can recognize the bones: a job, a step, an input and an output. The rest tells the system things that PICO/OS works out for itself.

| In JCL | In PICO/OS 1.0 |
| --- | --- |
| `JOB` with an account, `CLASS`, `MSGCLASS`, `NOTIFY` | Only the name counts. You can write the rest, but PICO/OS skips it. |
| JES reads the job, and it waits in a queue for an initiator | There is no queue. The job runs at once, at your terminal, and you wait for it. |
| `DISP=(NEW,CATLG,DELETE)`, `SPACE`, `UNIT`, `DCB` | Not there. Writing makes the file, or replaces it. |
| `DISP=MOD` | `APPEND` |
| `DISP=(OLD,DELETE)` and temporary files such as `&&TEMP` | Not there. Use a normal file, and `CMD='DELETE TEMP'` in a last step. |
| After a high return code, the next steps still run, unless `COND` or `IF` says otherwise | The other way round: after an 8 or more, the next steps are skipped, unless `WHEN` says otherwise |
| `COND=(8,LE)`, `COND=ONLY`, `COND=EVEN`, `IF`, `THEN`, `ELSE` | `WHEN=OK`, `WHEN=FAILED`, `WHEN=ALWAYS` |
| `IKJEFT01` or `IRXJCL`, to run commands or REXX | `CMD='...'` and `PGM=REXX` |
| `PROC`, `SET`, `INCLUDE`, `JCLLIB`, symbols such as `&NAME` | Not there |
| `STEPLIB`, `JOBLIB` | Not there. Your programs come first, and then those of PICO1. |
| Several files after one DD name | Not there. Copy one after the other, with `APPEND`. |
| `DD DUMMY` | Not there |
| A comma at the end, and the statement goes on in the next line | Not there. A statement is one line of at most 80 characters. |
| `PARM='It''s'` | Not there. The text cannot have an apostrophe. |
| Capitals are required | Small letters work, and so do statements without `//` |
| `TYPRUN=SCAN` | `SUBMIT name CHECK` |
| Nothing like it | `SUBMIT name EXPLAIN` |

## 13 Quick reference

### Statements

| Statement | What it does |
| --- | --- |
| `//name JOB` | Begins a job. There is one in each file. |
| `//name EXEC PGM=program` | A step that runs a program |
| `//name EXEC PGM=program,PARM='text'` | The same, with a text for the program |
| `//name EXEC CMD='command'` | A step that does a PICO/OS command |
| `//name DD *` | The lines that follow are the data |
| `//name DD DSN=file` | A file, to read or to write |
| `//name DD DSN=file,APPEND` | Adds to the end of a file |
| `//name DD SYSOUT=*` | The screen |
| `//name DD SYSOUT=A` | The printer |
| `/*` | The end of the data. The next line with `//` ends them, too. |
| `//*` | A remark |
| `//` | The end of the job. You can leave it out. |

`WHEN=OK`, `WHEN=FAILED` or `WHEN=ALWAYS` can follow on any EXEC statement, after a comma.

### Commands

| Command | What it does |
| --- | --- |
| `submit name` | Runs the job |
| `submit name explain` | Runs it, and explains each step |
| `submit name check` | Looks for mistakes, but runs nothing |
| `edit name.job` | Writes or changes a job |
| `show name.job` | Shows it |
| `list *.job` | Lists all jobs that you can use |

### Limits

| What | At most |
| --- | --- |
| Steps in a job | 50 |
| DD statements in a step | 8 |
| A statement | 80 characters |
| The name of a job, a step, a DD or a program | 8 characters |
| What a step writes to one file | 32,768 characters |
| Lines for SORT | 400 |
