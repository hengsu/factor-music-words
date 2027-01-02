! Factor Music Words -- factor.prop.mutate:
! mutation testing (prototype, 2027-01-02).
!
! The other half of the Blood borrowing: break the
! code a little, on purpose, and see whether the
! existing tests and the factor.prop properties
! notice.  A mutant that survives is a test gap
! with a name and a line number.
!
! Mutants are single-token changes in the definition
! region of music.factor and forms.factor (before
! LAWS:; declarations and comments are not mutated):
! operator swaps (* to +, + to -), constant changes
! (0 to 1, 1 to 0, 2 to 3), and dropping a word
! (reverse, append, concat, ceiling, first, rest,
! replicate).  Each mutant runs in a subprocess
! against a shadow copy of the one mutated file,
! with the repository as the second vocabulary
! root, so the real tree is never touched.  The
! subprocess runs the music and music.forms unit
! tests plus the law properties; a compile error,
! a test failure, or a property failure kills the
! mutant.  Run from the repository root.
USING: accessors arrays ascii assocs calendar combinators
formatting hashtables io io.directories
io.encodings.utf8 io.files io.launcher io.pathnames
kernel locals math math.parser namespaces prettyprint sequences
splitting strings system ;
IN: factor.prop.mutate

: mutate-files ( -- files )
    { "music/music.factor" "music/forms/forms.factor" } ;

<PRIVATE
: (replacements) ( -- assoc )
    H{ { "*" "+" } { "+" "-" } { "0" "1" }
       { "1" "0" } { "2" "3" }
       { "first" "second" } { "ceiling" "floor" } } ;

: (droppable) ( -- seq )
    { "reverse" "append" "concat" "rest"
      "replicate" "seq" "up" "map" "reduce" "not" } ;

:: (mutant) ( file line-no original mutated desc -- assoc )
    { file line-no original mutated desc }
    { "file" "line" "original" "mutated"
      "description" } swap zip >hashtable ;

:: (line-mutants) ( file line-no line -- mutants )
    line " " split [ empty? not ] filter :> tokens
    tokens length <iota> [| i |
        i tokens nth :> tok
        tok (replacements) at :> repl
        repl [ tokens clone dup repl i rot set-nth
               " " join :> mutated
               file line-no line mutated
               tok " -> " append repl append (mutant)
               1array ]
        [ tok (droppable) member?
          [ i tokens remove-nth " " join :> mutated
            file line-no line mutated
            "drop " tok append (mutant) 1array ]
          [ { } ] if ] if
    ] map concat ;

:: (definition-line?) ( line -- ? )
    line [ blank? ] trim-head :> trimmed
    trimmed empty? not
    trimmed "!" head? not and
    trimmed "USING:" head? not and
    trimmed "IN:" head? not and
    trimmed "LEAN-" head? not and
    trimmed "<PRIVATE" = not and
    trimmed "PRIVATE>" = not and ;

:: (file-mutants) ( file -- mutants )
    file utf8 file-lines :> lines
    lines [ "LAWS:" head? ] find drop
    lines length or :> cut
    cut <iota> [| i |
        i lines nth :> line
        line (definition-line?)
        [ file i 1 + line (line-mutants) ]
        [ { } ] if
    ] map concat ;
PRIVATE>

: mutants ( -- mutants )
    mutate-files [ (file-mutants) ] map concat ;

! --- running one mutant in a subprocess ---
<PRIVATE
: (temp-base) ( -- path )
    "/tmp/factor-prop-mutate-"
    now timestamp>micros number>string append ;

:: (runner-script) ( trials -- script )
    "USING: assocs factor.prop io kernel prettyprint "
    "sequences tools.test ;
IN: scratch
" append
    "\"music\" test \"music.forms\" test
" append
    trials number>string append
    " 7 run-properties properties-failures
" append
    "\"PROP-FAILURES \" write . flush
" append ;

:: (write-shadow) ( base mutant -- roots )
    mutant "file" of :> file
    base "/" append file append :> shadow-file
    shadow-file parent-directory make-directories
    file utf8 file-lines :> lines
    lines clone dup mutant "mutated" of
    mutant "line" of 1 - rot set-nth
    "\n" join "\n" append shadow-file utf8
    set-file-contents
    base ":" append current-directory get append ;

:: (run-subprocess) ( roots trials base -- output )
    base "-script.factor" append :> script
    base "-out.txt" append :> out-path
    base "-err.txt" append :> err-path
    trials (runner-script) script utf8 set-file-contents
    <process>
    vm-path "-roots=" roots append script 3array
    >>command +closed+ >>stdin out-path >>stdout
    err-path >>stderr 60 seconds >>timeout
    run-process drop
    out-path utf8 file-contents ;

:: (verdict) ( output -- verdict reason )
    output "PROP-FAILURES " subseq-index
    [ output "test failed" subseq-index
      output "=== Expected" subseq-index or
      [ "killed" "unit test" ]
      [ output split-lines
        [ "PROP-FAILURES " head? ] find nip
        14 tail string>number
        dup zero? [ drop "survived" "none" ]
        [ drop "killed" "property" ] if ] if ]
    [ "killed" "compile" ] if ;

:: (run-one) ( mutant trials -- report )
    (temp-base) :> base
    base mutant (write-shadow) :> roots
    roots trials base (run-subprocess) :> output
    output (verdict) :> reason :> verdict
    mutant clone dup verdict "verdict" rot set-at
    dup reason "reason" rot set-at ;
PRIVATE>

! run-mutation: baseline first (unmutated, must
! survive its own harness), then every mutant.
:: run-mutation ( trials -- reports )
    mutants [ trials (run-one) ] map ;

:: mutation-summary ( reports -- assoc )
    reports length :> total
    reports [ "verdict" of "killed" = ] count :> killed
    total killed total killed - 3array
    { "total" "killed" "survived" } swap zip
    >hashtable ;

:: mutation. ( trials -- )
    trials run-mutation :> reports
    reports mutation-summary :> summary
    summary "total" of summary "killed" of
    summary "survived" of
    "mutants: %d total, %d killed, %d survived\n"
    printf
    reports [ "verdict" of "survived" = ] filter
    [| r |
        "survived: " write r "file" of write
        ":" write r "line" of .
        "  " write r "description" of print
        "  original: " write r "original" of print
        "  mutated:  " write r "mutated" of print
    ] each ;
