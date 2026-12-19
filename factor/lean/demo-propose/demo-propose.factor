! Factor Music Words -- factor.lean.demo-propose: regression
! fixture for propose-types on a vocabulary that calls an
! external word (music pitch, outside the file set) and has
! a word with no slots.  Single-vocabulary propose-types
! used to crash here: (inf-external) pushed its note onto
! the note string instead of the notes vector.
USING: music ;
IN: factor.lean.demo-propose

: ext-call ( note -- ratio ) pitch ;
: no-slots ( -- ) ;
