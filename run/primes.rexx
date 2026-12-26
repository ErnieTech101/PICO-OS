/* PRIMES: show the first few prime numbers                    */
/* Try:  rexx primes      or, for the first 25:  rexx primes 25 */

ARG many
IF many = '' THEN many = 10

SAY 'The first' many 'prime numbers:'
found = 0
number = 2

DO WHILE found < many
   prime = 1                          /* It is, until we know better */
   DO divisor = 2 WHILE divisor * divisor <= number
      IF number // divisor = 0 THEN DO     /* Nothing is left over?  */
         prime = 0                         /* Then it is not a prime */
         LEAVE
      END
   END
   IF prime THEN DO
      found = found + 1
      SAY RIGHT(found, 4) RIGHT(number, 8)
   END
   number = number + 1
END
