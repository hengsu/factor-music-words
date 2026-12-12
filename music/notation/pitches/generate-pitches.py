#!/usr/bin/env python3
"""Generate pitches.factor: 315 pitch words for music.notation.

Octaves 0-8, seven letters, alter -2..+2. Names are LilyPond
Dutch spelling plus scientific octave number (fis4, ees4, bes3,
cisis4, geses4). Each word carries constant step/semi and calls
spelled, so the ratio resolves in the current tuning context.

Regenerate with: python3 generate-pitches.py > pitches.factor
The checked-in pitches.factor must match this output exactly.
"""

LETTERS = "cdefgab"
NATURAL = [0, 2, 4, 5, 7, 9, 11]
# Dutch suffixes by alter; e and a take ees/aes, and the double
# flats eses/aeses (not eseses/aeseses).
SUFFIX = {
    -2: {"e": "ses", "a": "seses"},
    -1: {"e": "es", "a": "es"},
    0: {},
    1: {},
    2: {},
}
DEFAULT_SUFFIX = {-2: "eses", -1: "es", 0: "", 1: "is", 2: "isis"}


def name(letter, alter, octave):
    suffix = SUFFIX[alter].get(letter, DEFAULT_SUFFIX[alter])
    return f"{letter}{suffix}{octave}"


def main():
    print("! GENERATED FILE -- do not edit.")
    print("! Regenerate with: python3 generate-pitches.py > pitches.factor")
    print("!")
    print("! 315 pitch words: octaves 0-8, alter -2..+2, LilyPond Dutch")
    print("! spelling plus scientific octave number. Each word carries")
    print("! constant step/semi; spelled resolves the ratio in the")
    print("! current tonic/tuning context (music.notation.tuning).")
    print("USING: music.notation.model music.notation.tuning ;")
    print("IN: music.notation.pitches")
    print()
    for octave in range(9):
        for index, letter in enumerate(LETTERS):
            for alter in range(-2, 3):
                step = octave * 7 + index
                semi = (octave - 4) * 12 + NATURAL[index] + alter
                print(f": {name(letter, alter, octave)} ( -- pitch )"
                      f" {step} {semi} spelled ;")
        print()


if __name__ == "__main__":
    main()
