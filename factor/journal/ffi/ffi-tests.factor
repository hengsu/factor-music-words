USING: accessors arrays assocs combinators
factor.journal.ffi
io.directories io.encodings.utf8 io.files kernel locals
sequences tools.test ;
IN: factor.journal.ffi.tests

:: 5array ( a b c d e -- array ) { a b c d e } ;

: entries-of ( text -- entries )
    f "test.factor" ffi-scan-text "entries" of ;

: libraries-of ( text -- libraries )
    f "test.factor" ffi-scan-text "libraries" of ;

: names-of ( text -- names )
    entries-of [ "name" of ] map ;

! FUNCTION: and FUNCTION-ALIAS:, with library, signature,
! vocab and boundary status recorded per entry.
{ { "abs" "c-strlen" } }
[ "IN: demo\nLIBRARY: libc\nFUNCTION: int abs ( int n )\nFUNCTION-ALIAS: c-strlen\n    size_t strlen ( c-string s )\n"
    names-of ] unit-test
{ { "libc" "int abs ( int n )" "demo" 3
    "unverified" } }
[ "IN: demo\nLIBRARY: libc\nFUNCTION: int abs ( int n )"
  entries-of first
  { [ "library" of ] [ "signature" of ]
    [ "vocab" of ] [ "line" of ]
    [ "lean-boundary" of ] } cleave 5array ] unit-test
{ { "strlen" "size_t" "c-string s" } }
[ "LIBRARY: libc\nFUNCTION-ALIAS: c-strlen\n    size_t strlen ( c-string s )"
  entries-of first
  { [ "c-name" of ] [ "return-type" of ]
    [ "parameters" of ] } cleave 3array ] unit-test

! No IN: the caller's vocab stands; no LIBRARY: yet, the
! library is f, not a guess.
{ { "given" f } }
[ "FUNCTION: int abs ( int n )" "given" "p.factor"
  ffi-scan-text "entries" of first
  [ "vocab" of ] [ "library" of ] bi 2array ] unit-test

! Declaration-shaped text in a comment, a string or after
! POSTPONE:/CHAR: is not a declaration.
{ { "real" } }
[ "! FUNCTION: int fake1 ( )\n: x ( -- s ) \"FUNCTION: int fake2 ( )\" ;\nPOSTPONE: FUNCTION: int fake3 ( )\n: y ( -- c ) CHAR: ; ;\nLIBRARY: libc\nFUNCTION: int real ( )\n"
       names-of ]
unit-test

! LIBRARY: switches the current library; C-LIBRARY:
! registers a mapping without switching it.
{ { f "foo" } }
[ "C-LIBRARY: foo { { unix \"libfoo.so\" } }\nFUNCTION: void a ( )\nLIBRARY: foo\nFUNCTION: void b ( )\n"
     entries-of
  [ "library" of ] map ] unit-test
{ { { "C-LIBRARY:" "foo" "{ { unix \"libfoo.so\" } }" }
    { "LIBRARY:" "foo" f } } }
[ "C-LIBRARY: foo { { unix \"libfoo.so\" } }\nLIBRARY: foo\n"  libraries-of
  [ { [ "kind" of ] [ "name" of ]
      [ "mapping" of ] } cleave 3array ] map ] unit-test

! The other boundary forms, in source order.
{ { { "CALLBACK:" "on-event" }
    { "C-GLOBAL:" "the-global" }
    { "&:" "some-symbol" }
    { "DLL\"" "libbar.so" }
    { "INITIALIZE-ALIEN:" "setup-ffi" } } }
[ "LIBRARY: foo\nCALLBACK: void on-event ( void* ctx, int code )\nC-GLOBAL: void* the-global\n&: some-symbol\nDLL\" libbar.so\"\nINITIALIZE-ALIEN: setup-ffi\n"
       entries-of
  [ [ "kind" of ] [ "name" of ] bi 2array ] map ]
unit-test

! Pointer stars on the C name belong to the return type;
! varargs and empty parameter lists survive verbatim.
{ { "char* strdup ( c-string s, ... )"
    "void noop ( )" } }
[ "LIBRARY: libc\nFUNCTION: char *strdup ( c-string s, ... )\nFUNCTION: void noop ( )\n"
  entries-of [ "signature" of ] map ] unit-test

! A declaration inside << >> is a parse-time definition
! in Factor, and is inventoried as one.
{ { "inner" } }
[ "<< LIBRARY: libc FUNCTION: int inner ( ) >>"
  names-of ] unit-test

! Malformed declarations throw, never half-record.
[ "LIBRARY: libc\nFUNCTION: int broken"
  entries-of ] must-fail
[ "FUNCTION: int broken ( int n"
  entries-of ] must-fail
[ "LIBRARY:" entries-of ] must-fail

! Whole-tree inventory over a fixture root: counts by
! library and kind, a malformed file reported under
! errors while the good file still counts, and the
! path-derived vocab when the file has no IN:.
[ ] [
    "/tmp/factor-ffi-test/demo" make-directories
    "LIBRARY: libc\nFUNCTION: int abs ( int n )\nFUNCTION: void noop ( )\n"
    "/tmp/factor-ffi-test/demo/demo.factor"
    utf8 set-file-contents
    "FUNCTION: int broken"
    "/tmp/factor-ffi-test/bad.factor"
    utf8 set-file-contents
] unit-test
{ 2 } [ "/tmp/factor-ffi-test" ffi-inventory
        "files-scanned" of ] unit-test
{ 2 } [ "/tmp/factor-ffi-test" ffi-inventory
        "count" of ] unit-test
{ 2 } [ "/tmp/factor-ffi-test" ffi-inventory
        "count-by-library" of "libc" of ] unit-test
{ 2 } [ "/tmp/factor-ffi-test" ffi-inventory
        "count-by-kind" of "FUNCTION:" of ] unit-test
{ 1 } [ "/tmp/factor-ffi-test" ffi-inventory
        "errors" of length ] unit-test
{ "demo" } [ "/tmp/factor-ffi-test" ffi-inventory
             "entries" of first "vocab" of ] unit-test
{ t } [ "/tmp/factor-ffi-test" ffi-inventory
        "entries" of
        [ "lean-boundary" of "unverified" = ] all? ]
unit-test
