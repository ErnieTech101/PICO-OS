"""Turn an assembled program into a card deck for the LOAD command.

Usage: python mkprog.py hello.img hello.deck
"""
import sys

CARD = 80
MARK = "PROGRAM1".encode("cp037")
LARGEST = 32768

image = open(sys.argv[1], "rb").read()
length = int.from_bytes(image[8:12], "big")
start = int.from_bytes(image[12:16], "big")
if image[:8] != MARK:
    sys.exit("The program must begin with DC CL8'PROGRAM1'")
if not 16 < length <= LARGEST or length > len(image):
    sys.exit("The length in the second word of the header is wrong")
if not 16 <= start < length:
    sys.exit("The starting place in the header is wrong")

cards = (length + CARD - 1) // CARD
with open(sys.argv[2], "wb") as f:
    f.write(image[:length].ljust(cards * CARD, b"\x00"))
print("Wrote %d cards to %s" % (cards, sys.argv[2]))
