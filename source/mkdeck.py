"""Turn an assembled memory image into an IPL card deck.

Usage: python mkdeck.py syscore.img syscore.deck

Card 1      the 24 IPL bytes from address 0
Cards 2-3   the loader, from address 200 (hex)
Cards 4-n   the nucleus, from address 1000 (hex) to the end of the image
"""
import sys

CARD = 80
IPL_BYTES = 24
LOADER_START = 0x200
LOADER_CARDS = 2        # must match the number of read CCWs in the IPL record
WORK_AREA = 0x300
NUCLEUS_START = 0x1000

image = open(sys.argv[1], "rb").read()
loader_end = LOADER_START + LOADER_CARDS * CARD
nucleus = image[NUCLEUS_START:]
if not nucleus:
    sys.exit("The image has no nucleus at address 1000")
if any(image[loader_end:WORK_AREA]):
    sys.exit("The loader does not fit on %d cards" % LOADER_CARDS)

deck = image[:IPL_BYTES].ljust(CARD, b"\x00")
deck += image[LOADER_START:loader_end]
nucleus_cards = (len(nucleus) + CARD - 1) // CARD
deck += nucleus.ljust(nucleus_cards * CARD, b"\x00")
with open(sys.argv[2], "wb") as f:
    f.write(deck)
print("Wrote %d cards to %s" % (len(deck) // CARD, sys.argv[2]))
