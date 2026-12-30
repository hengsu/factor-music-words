! Claude Debussy, "Clair de Lune" from Suite bergamasque
! (L75), the complete piece: a performance trial importing
! a public-domain edition through music.midi and
! music.notation.from-events, rendered in equal temperament
! and in a just-intonation reinterpretation.
!
! Source and license: Mutopia Project edition
! Mutopia-2010/12/21-1778, typeset by Keith OHara from
! E. Fromont (1905), license "Public Domain" in the file
! header (Debussy died in 1918; the composition is public
! domain). The LilyPond source is kept beside this file as
! debussy-clair-de-lune-source.ly, byte-identical to the
! MutopiaProject repository file at commit
! 2144afd6f52d56c5b6995b8b589ef1268b3139f0 (ftp/DebussyC/
! L75/debussy_Ste_Bergamesq_Clair/), sha256
! c78762a27972f0643a34b994bffa1d058b1bb51e3947c0b50029aa
! 75359e2a49. Its only include is LilyPond's own
! english.ly; the Scheme forms are layout settings.
!
! Why the MIDI beside this file is regenerated, not the
! Mutopia download: the downloadable .mid was rendered by
! LilyPond 2.12.3 in 2010 and its bar 22 bass is A flat
! (MIDI 32 and 44 at the bar onset). The current .ly reads
! C there (<c, c,> in the lowest voice), following the
! Fromont original, in the ascending bass line A flat,
! A natural, B flat, C, D flat across bars 19-23.
! debussy-clair-de-lune-source.mid is therefore rendered
! from the kept .ly with LilyPond 2.26.0 (sha256
! 0c240faa311a7b71d78ff2bea426067101feaaa5cf4157c55e6b72
! 1ccadf1891). Against the 2010 download the only pitch
! difference is that bar-22 pair (A flat to C); the other
! differences are 24 tied notes the newer LilyPond splits
! at the tie, 1,494 notes against 1,468. The self-checks
! below pin the bar-22 reading.
!
! Import: 9/8, D flat major, 72 bars, two MIDI tracks
! (upper 758 notes, lower 736). The bar grid is uniform:
! pickup-ticks equals bar-ticks (1,728 at 384 per quarter)
! so bar 0 is a full bar. One acciaccatura (bar 18, a
! 64-tick E flat before the D flat chord) is shorter than
! a 16th; normalize-event rewrites such grace realizations
! as a 32-tick grace ending on the next 32nd grid point,
! which from-events attaches to the following onset and
! excludes from sounding. The two chord notes it steals
! time from (223 ticks) snap their ends up to the grid.
! Everything else lands on the 32nd grid exactly, tuplets
! included: the exported MIDI was checked note for note
! against the source (pitch, onset, duration) and matches
! exactly after those two normalizations, 1,493 sounding
! notes. Validation is clean (0 errors, 0 warnings).
!
! Spelling: flat spellings under a D flat tonic (D flat,
! E flat, F, G flat, A flat, B flat, C), because the
! default sharp spelling would misname the key. Three
! exceptions, each checked against the .ly: pitch class 9
! is B double flat in bar 2 (<gf bff>) and in bars 37-42,
! where the source respells the music as C sharp minor;
! here those bars keep the enharmonic D flat minor
! spelling (C sharp = D flat, E = F flat, B = C flat,
! E sharp = F) so the just ratios stay anchored in D flat
! instead of taking the comma-shifted ratios literal
! C sharp spellings resolve to under a D flat tonic.
! Pitch class 4 is E natural in bar 34 (the c,, e af
! arpeggio) and F flat everywhere else. Equal temperament
! is indifferent to all of this; the printed score beside
! this file (the Mutopia PDF) keeps the source spelling.
!
! Tuning: equal table for the performance as written, and
! septimal for the just reinterpretation. Under the
! D flat anchor the septimal table differs from triadic
! on exactly three pitch classes present here: F flat
! 7/6 (45 notes, the D flat minor third as a septimal
! subminor third, 1 : 7/6 : 3/2) against triadic 6/5,
! C flat 7/4 (33 notes) against 9/5, which closes the
! D flat dominant-seventh chords of bars 27-28 and 35-36
! as 4:5:6:7, and G natural 7/5 (5 notes, bar 30)
! against 25/18. Triadic would keep the E flat-G third
! of bar 30 pure (5/4) where septimal gives 63/50, about
! the equal-tempered third; septimal is chosen for the
! dominant-seventh and subminor colour, which is the
! audible point of the comparison. The anchor follows the
! system convention A4 = 440, and A natural resolves to
! 8/5 above D flat, so the septimal D flat sounds about
! 14 cents below its equal-tempered pitch.
!
! What the import drops, counted in the .ly: the source
! itself has no pedal marks (the pedal voice is empty and
! the sustain definitions are never used), so no pedal is
! lost or invented; the render is unpedalled. Dynamics
! (pp, ppp, p, f, four hairpin starts, dim.) are removed
! from the source MIDI by the edition's own \midi block
! and the velocity is a uniform 90 there, 80 in our
! export. The six tempo words (Andante tres expressif,
! Tempo rubato, Un poco mosso, En animant, Calmato,
! a Tempo 1) carry no metronome mark; the source MIDI
! runs at quarter = 60 and this trial exports at
! quarter = 65, a 4:59 performance, as a plain choice.
! Also dropped: 12 arpeggio marks (the chords sound
! together, as in the source MIDI), slurs and phrasing
! slurs, 96 tenuto marks, ottava brackets (pitch is
! already sounding pitch), stem and clef directions, and
! cross-staff voice leading (notes stay on the staff of
! their MIDI track; lanes within a staff are inferred).
! Tuplet groupings survive only as exact durations.
!
! Run from the repo root:
!   factor -roots=$PWD examples/debussy-clair-de-lune.factor
! Prints the self-checks and counts, and writes
! debussy-clair-de-lune-equal.mid,
! debussy-clair-de-lune-septimal.mid and
! debussy-clair-de-lune-imported.ly (the imported model
! engraved back to LilyPond, D flat spelling throughout)
! to the current directory.
USING: accessors arrays generalizations io
       io.encodings.utf8 io.files kernel locals math
       math.parser music.midi music.notation
       music.notation.from-events music.notation.lilypond
       music.notation.midi music.notation.model
       music.notation.pitches music.notation.tuning
       prettyprint sequences ;
IN: debussy-clair-de-lune

CONSTANT: source-midi "examples/debussy-clair-de-lune-source.mid"
CONSTANT: bar-ticks 1728
CONSTANT: performance-bpm 65

! Flat spellings by pitch class: C, Db, D, Eb, Fb, F, Gb,
! G, Ab, A, Bb, Cb. Exceptions in clair-spelling below.
CONSTANT: flat-spellings
    { { 0 0 } { 1 -1 } { 1 0 } { 2 -1 } { 3 -1 } { 3 0 }
      { 4 -1 } { 4 0 } { 5 -1 } { 5 0 } { 6 -1 } { 0 -1 } }

! Spelling quotation for from-events: ( midi bar -- letter
! alter ), bar 0-based. B double flat is letter 6, alter
! -2; E natural is letter 2, alter 0.
:: clair-spelling ( midi bar -- letter alter )
    midi 12 mod :> pc
    pc 9 = bar 1 = bar 37 >= bar 42 < and or and [ 6 -2 ]
    [ pc 4 = bar 33 = and [ 2 0 ]
      [ pc flat-spellings nth first2 ] if ] if ;

! A grace realization (shorter than a 16th, 96 ticks)
! becomes a 32-tick grace ending on the next 32nd grid
! point (48 ticks); main events pass through unchanged.
:: normalize-event ( event -- event' )
    event first3 :> dur :> midi :> start
    dur 96 < [
        start dur + 47 + 48 /i 48 * 32 - midi 32 3array
    ] [ event ] if ;

: normalize-bars ( bars -- bars' )
    [ [ normalize-event ] map ] map ;

:: clair-config ( -- config )
    [ clair-spelling ] f <event-config>
    bar-ticks >>bar-ticks bar-ticks >>pickup-ticks ;

: staff-voices ( bars -- voices )
    normalize-bars clair-config event-bars>voices ;

! The two sounding tracks as bars of events; the empty
! control track is dropped.
: source-tracks ( -- tracks )
    source-midi bar-ticks bar-ticks file>score
    [ empty? not ] filter ;

:: piece ( tuning tuning-name -- score )
    tuning [
        des4 [
            source-tracks :> tracks
            tracks first staff-voices treble-staff
            tracks second staff-voices bass-staff
            2array piano-staff 1array <score>
            des4 >>tonic "major" >>mode
            tuning-name >>tuning-name { 9 8 } >>time
            "Clair de Lune" score-title
            "Claude Debussy" score-composer
        ] with-tonic
    ] with-tuning ;

! --- self-checks ---

:: check ( ? label -- )
    label write ": " write
    ? [ "ok" print ] [ "MISMATCH" print label throw ] if ;

:: spelling-is ( midi bar letter alter -- ? )
    midi bar clair-spelling alter = swap letter = and ;

: check-spellings ( -- )
    61 0 1 -1 spelling-is "Db spelling" check
    69 1 6 -2 spelling-is "bar 2 B double flat" check
    69 19 5 0 spelling-is "bar 20 A natural" check
    69 40 6 -2 spelling-is "bar 41 B double flat" check
    64 33 2 0 spelling-is "bar 34 E natural" check
    64 26 3 -1 spelling-is "bar 27 F flat" check
    71 0 0 -1 spelling-is "C flat spelling" check ;

: check-grace ( -- )
    { 799 87 64 } normalize-event { 832 87 32 } =
    "grace normalization" check
    { 0 61 192 } normalize-event { 0 61 192 } =
    "main event unchanged" check ;

! Bar 22 (index 21) bass: C2 and C3 at the onset, and no
! A flat there, pinning the current-source reading.
:: check-bar-22 ( -- )
    source-tracks second 21 swap nth
    [ first zero? ] filter [ second ] map :> onset
    36 onset member? 48 onset member? and
    32 onset member? not and
    "bar 22 bass is C, not A flat" check ;

! --- report ---

:: count-severity ( issues severity -- n )
    issues [ severity>> severity = ] count ;

:: report ( score label -- )
    label print
    score validate-score :> issues
    "  validate errors: " write
    issues "error" count-severity number>string write
    ", warnings: " write
    issues "warning" count-severity number>string print
    "  sounding notes: " write
    score score>performance-events length number>string print
    "  voices per staff: " write
    score staves>> first staves>> [ voices>> length ]
    map [ number>string write " " write ] each nl
    "  bars per voice: " write
    score staves>> first staves>> first voices>> first
    bars>> length number>string print ;

:: main ( -- )
    check-spellings check-grace check-bar-22
    "source notes per track: " write
    source-midi file>voices [ length number>string
    write " " write ] each nl
    equal-tuning "equal" piece :> equal
    equal "equal" report
    equal performance-bpm "debussy-clair-de-lune-equal.mid"
    write-midi-file-with
    equal >lilypond
    "debussy-clair-de-lune-imported.ly" utf8 set-file-contents
    septimal-tuning "septimal" piece :> septimal
    septimal "septimal" report
    septimal performance-bpm
    "debussy-clair-de-lune-septimal.mid" write-midi-file-with
    "wrote debussy-clair-de-lune-equal.mid, " write
    "debussy-clair-de-lune-septimal.mid, " write
    "debussy-clair-de-lune-imported.ly" print ;
MAIN: main
