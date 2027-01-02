! Demo for factor.caps: real music words annotated,
! one deliberate under-declaration, and (in the
! ceiling sub-vocabulary) one ceiling breach.
USING: factor.caps io io.encodings.utf8 io.files kernel math
math.parser music random sequences ;
IN: factor.caps.demo

! Real words from music, annotated from outside:
! transpose-note is pure; freq-of returns f on a
! rest (since 2027-01-02) and can still type-error
! on a malformed note; freqs inherits that.
CAPS: music:transpose-note needs fails ;
CAPS: music:freq-of needs fails type-error ;
CAPS: music:freqs needs fails type-error ;
CAPS: music:up needs fails ;

: load-score ( path -- text ) utf8 file-contents ;
CAPS: load-score needs file fails not-found io-error ;

: parse-tempo ( text -- n ) string>number ;
CAPS: parse-tempo needs fails parse-error ;

: shuffled ( seq -- seq' ) dup clone randomize ;
CAPS: shuffled needs randomness mutation fails ;

:: bump! ( seq -- ) seq first 1 + 0 seq set-nth ;
CAPS: bump! needs mutation fails index-error ;

! Deliberate violation: render declares only io,
! but load-score needs file and can fail.
: render ( path -- ) load-score print ;
CAPS: render needs io fails ;

! Correctly declared composite.
: render-checked ( path -- )
    load-score parse-tempo drop print ;
CAPS: render-checked needs file io
    fails not-found io-error parse-error ;

VOCAB-CAPS: needs file io mutation randomness ;
