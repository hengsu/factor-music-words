! Reharmonization demo: transformations on a skeleton,
! read back as roman labels, with the tritone cost.
USING: formatting io kernel music.notation.accompaniment
       music.notation.pitches
       music.notation.reharmonize music.notation.roman
       sequences ;
IN: reharmonize-demo

:: report ( name skeleton -- )
    name print
    skeleton c4 "major" skeleton>roman-labels " " join print ;

"I vi ii V" c4 "major" roman>skeleton "original" swap report
"I vi ii V" c4 "major" roman>skeleton
1 insert-secondary-dominant "secondary dominant of vi" swap report
"V I" c4 "major" roman>skeleton
1 ii-v-ize "ii-V before I" swap report
"V7 I" c4 "major" roman>skeleton
0 tritone-substitute "tritone substitute" swap report
"IV I" c4 "major" roman>skeleton
0 borrow-substitute "borrowed iv" swap report
c4 "dorian" 4 shuttle "dorian shuttle" swap report
c4 "mixolydian" 4 shuttle "mixolydian shuttle" swap report

g3 dominant7-chord substitution-cost
"tritone substitution cost (cents): %.1f\n" printf
