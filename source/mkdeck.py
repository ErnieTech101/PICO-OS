"""Turn an assembled memory image into an IPL card deck.

Usage: python mkdeck.py ipl1.img ipl1.deck

Card 1 holds the 24 IPL bytes from address 0. The remaining cards hold the
program from address 200 (hex) upward, 80 bytes to a card.
"""
import sys

CARD = 80
IPL_BYTES = 24
PROGRAM_START = 0x200
PROGRAM_CARDS = 2       # must match the number of read CCWs in the IPL record

image = open(sys.argv[1], "rb").read()
program = image[PROGRAM_START:]
if not program:
    sys.exit("The image has no program at address 200")
if len(program) > PROGRAM_CARDS * CARD:
    sys.exit("The program does not fit on %d cards" % PROGRAM_CARDS)

deck = image[:IPL_BYTES].ljust(CARD, b"\x00")
deck += program.ljust(PROGRAM_CARDS * CARD, b"\x00")
with open(sys.argv[2], "wb") as f:
    f.write(deck)
print("Wrote %d cards to %s" % (len(deck) // CARD, sys.argv[2]))
