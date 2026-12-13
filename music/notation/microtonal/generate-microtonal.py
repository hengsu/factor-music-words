#!/usr/bin/env python3
"""Generate microtonal.factor: 252 quarter-tone pitch words.

Octaves 0-8, seven letters, alter -3/2, -1/2, +1/2, +3/2.
Names are LilyPond Dutch quarter-tone spelling plus scientific
octave number (cih4 = C half-sharp 4, ceh4 = C half-flat 4,
cisih4 = C three-quarter-sharp 4, ceseh4 = C three-quarter-flat
4; eeh4/aeh4 and eeseh4/aeseh4 follow the same suffix rule).
Each word carries constant step and half-integer semi and calls
spelled, so the ratio resolves in the current tonic/tuning
context as the spelled natural times quarter-tone-factor
(35/34, 50.184 cents) to the power 2*alter. See
music.notation.tuning.

Regenerate with: python3 generate-microtonal.py > microtonal.factor
The checked-in microtonal.factor must match this output exactly.
"""

from fractions import Fraction

LETTERS = "cdefgab"
NATURAL = [0, 2, 4, 5, 7, 9, 11]
# Dutch quarter-tone suffixes by alter; the letter is simply
# prefixed, so e + eh = eeh and a + eseh = aeseh.
SUFFIX = {
    Fraction(-3, 2): "eseh",
    Fraction(-1, 2): "eh",
    Fraction(1, 2): "ih",
    Fraction(3, 2): "isih",
}
ALTERS = [Fraction(-3, 2), Fraction(-1, 2),
          Fraction(1, 2), Fraction(3, 2)]


def name(letter, alter, octave):
    return f"{letter}{SUFFIX[alter]}{octave}"


def semi_literal(semi):
    if semi.denominator == 1:
        return str(semi.numerator)
    return f"{semi.numerator}/{semi.denominator}"


def main():
    print("! GENERATED FILE -- do not edit.")
    print("! Regenerate with: python3 generate-microtonal.py"
          " > microtonal.factor")
    print("!")
    print("! 252 quarter-tone pitch words: octaves 0-8, alter")
    print("! -3/2, -1/2, +1/2, +3/2, LilyPond Dutch spelling plus")
    print("! scientific octave number (cih4, ceh4, cisih4, ceseh4).")
    print("! Each word carries constant step and half-integer semi;")
    print("! spelled resolves the ratio in the current tonic/tuning")
    print("! context as the spelled natural times")
    print("! quarter-tone-factor^(2*alter) (music.notation.tuning).")
    print("USING: music.notation.model music.notation.tuning ;")
    print("IN: music.notation.microtonal")
    print()
    for octave in range(9):
        for index, letter in enumerate(LETTERS):
            for alter in ALTERS:
                step = octave * 7 + index
                semi = (octave - 4) * 12 + NATURAL[index] + alter
                print(f": {name(letter, alter, octave)} ( -- pitch )"
                      f" {step} {semi_literal(semi)} spelled ;")
        print()


if __name__ == "__main__":
    main()
