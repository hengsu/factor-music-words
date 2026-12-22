USING: accessors arrays combinators factor.journal.slice
kernel
sequences
tools.test ;
IN: factor.journal.slice.tests

: names-of ( text -- names )
    scan-source-definitions [ name>> ] map ;

: texts-of ( text -- texts )
    scan-source-definitions [ text>> ] map ;

! Several definitions on one line slice apart.
{ { "a" "b" } }
[ ": a ( -- x ) 1 ; : b ( -- y ) 2 ;" names-of ] unit-test
{ { ": a ( -- x ) 1 ;" ": b ( -- y ) 2 ;" } }
[ ": a ( -- x ) 1 ; : b ( -- y ) 2 ;" texts-of ] unit-test

! A semicolon inside a string, a quotation's string, a
! CHAR: literal or a comment does not end a definition.
{ { ": a ( -- s ) \"; not the end ;\" ;" } }
[ ": a ( -- s ) \"; not the end ;\" ;" texts-of ] unit-test
{ { ": a ( -- s ) [ \";\" ] call ;" } }
[ ": a ( -- s ) [ \";\" ] call ;" texts-of ] unit-test
{ { ": a ( -- c ) CHAR: ; ;" } }
[ ": a ( -- c ) CHAR: ; ;" texts-of ] unit-test
{ { ": a ( -- x ) 1 ! ; still comment\n;" } }
[ ": a ( -- x ) 1 ! ; still comment\n;" texts-of ]
unit-test

! Comments between definitions belong to neither slice,
! and a fake definition inside a comment is not one.
{ { "a" "b" } }
[ ": a ( -- x ) 1 ;\n! : fake ( -- x ) 9 ;\n: b ( -- y ) 2 ;"
  names-of ] unit-test
{ { ": b ( -- y ) 2 ;" } }
[ "! leading comment ;\n: b ( -- y ) 2 ;" texts-of ]
unit-test

! Multi-line definitions keep their interior verbatim,
! including a multi-line string containing a semicolon.
{ { ": a ( -- s )\n    \"one ;\ntwo\" ;" } }
[ ": a ( -- s )\n    \"one ;\ntwo\" ;" texts-of ] unit-test

! The other defining forms, each ending its own way:
! MACRO:/SYNTAX:/TUPLE:/M: at ";", GENERIC: at the effect's
! closing parenthesis (it has no ";"), CONSTANT: after its
! object, SYMBOL: after its name.
{ { "m" "s" "t" "g" "g" "c" "y" } }
[ "MACRO: m ( x -- y ) dup ;\nSYNTAX: s 1 suffix! ;\nTUPLE: t { slot integer } ;\nGENERIC: g ( x -- y )\nM: integer g 1 + ;\nCONSTANT: c \";\"\nSYMBOL: y"
  names-of ] unit-test
{ { "GENERIC: g ( x -- y )" } }
[ "GENERIC: g ( x -- y )\nM: integer g 1 + ;"
  scan-source-definitions first text>> 1array ] unit-test
{ { "CONSTANT: c { 1 \";\" }" } }
[ "CONSTANT: c { 1 \";\" }\n: a ( -- x ) 1 ;"
  scan-source-definitions first text>> 1array ] unit-test
{ { "a" "b" } }
[ "SYMBOLS: a b ;" names-of ] unit-test

! A definition inside a quotation is a parse-time
! definition in Factor, and slices as one.
{ { "outer" "inner" } }
[ ": outer ( -- x ) [ : inner ( -- y ) 1 ; ] call ;"
  names-of ] unit-test

! Positions: 1-based lines, 0-based columns, end exclusive.
{ { 2 4 2 20 } }
[ "! c\n    : a ( -- x ) 1 ;"
  scan-source-definitions first
  { [ start-line>> ] [ start-column>> ]
    [ end-line>> ] [ end-column>> ] } cleave 4array ]
unit-test

! Lookup by name and starting line, as the journal does
! with a where location; same-line redefinition resolves
! to the last.
{ ": b ( -- y ) 2 ;" }
[ ": a ( -- x ) 1 ; : b ( -- y ) 2 ;" "b" 1
  source-definition-at? text>> ] unit-test
{ ": a ( -- x ) 2 ;" }
[ ": a ( -- x ) 1 ; : a ( -- x ) 2 ;" "a" 1
  source-definition-at? text>> ] unit-test
{ f }
[ ": a ( -- x ) 1 ;" "a" 2 source-definition-at? ]
unit-test

! Scan failure is f, never a wrong slice: unterminated
! definition, unterminated string, raw-text forms.
{ f } [ ": a ( -- x ) 1" scan-source-definitions? ]
unit-test
{ f } [ ": a ( -- s ) \"open ;" scan-source-definitions? ]
unit-test
{ f }
[ "STRING: a\nhello ;\n;" scan-source-definitions? ]
unit-test
{ f } [ ": a ( -- x ) 1" "a" 1 source-definition-at? ]
unit-test

! Names by kind, for the gate's proposal scan.
{ { "a" "m" } }
[ ": a ( -- x ) 1 ; MACRO: m ( x -- y ) dup ; TUPLE: t ;"
  { ":" "::" "V:" "V::" "MACRO:" "SYNTAX:" }
  source-definition-names? ] unit-test
{ f }
[ "STRING: a\nx\n;" { ":" } source-definition-names? ]
unit-test

! Removal for the gate's shadow file: one of several
! definitions on a line, a semicolon-in-string body, and
! comments preserved around the cut.
{ " : b ( -- y ) 2 ;" }
[ ": a ( -- x ) 1 ; : b ( -- y ) 2 ;" { "a" } { ":" }
  remove-source-definitions? ] unit-test
{ "! keep ; me\n\n: b ( -- y ) 2 ;" }
[ "! keep ; me\n: a ( -- s ) \";\" ;\n: b ( -- y ) 2 ;"
  { "a" } { ":" } remove-source-definitions? ] unit-test
{ ": a ( -- x ) 1 ;" }
[ ": a ( -- x ) 1 ;" { "missing" } { ":" }
  remove-source-definitions? ] unit-test
{ f }
[ "STRING: a\nx\n;" { "a" } { ":" }
  remove-source-definitions? ] unit-test
