USING: accessors arrays assocs factor.journal.trace io
kernel math namespaces prettyprint sequences strings
tools.test words ;
IN: factor.journal.trace.tests

: demo-double ( x -- y ) dup + ;
: demo-boom ( x -- y ) 1 + "bang" throw ;
: count-down ( n -- )
    dup 0 > [ 1 - count-down ] [ drop ] if ;

: objects ( result -- objects )
    steps>> [ object>> ] map ;

: befores ( result -- stacks )
    steps>> [ before>> ] map ;

: afters ( result -- stacks )
    steps>> [ after>> ] map ;

! Stepping into the named vocabulary: the word body is
! traced word by word, with stack before/after per step.
{ { 3/2 demo-double dup + } }
[ { } [ 3/2 demo-double ]
  { "factor.journal.trace.tests" }
  trace-quotation/vocabs objects ] unit-test

{ { { } { 3/2 } { 3/2 } { 3/2 3/2 } } }
[ { } [ 3/2 demo-double ]
  { "factor.journal.trace.tests" }
  trace-quotation/vocabs befores ] unit-test

{ { { 3/2 } { 3/2 } { 3/2 3/2 } { 3 } } }
[ { } [ 3/2 demo-double ]
  { "factor.journal.trace.tests" }
  trace-quotation/vocabs afters ] unit-test

{ { 3 } f f }
[ { } [ 3/2 demo-double ]
  { "factor.journal.trace.tests" }
  trace-quotation/vocabs
  [ stack>> ] [ error>> ] [ truncated?>> ] tri ]
unit-test

! Default trace: words are atomic, only the quotation's
! own structure is stepped.
{ { 3/2 demo-double } }
[ { } [ 3/2 demo-double ] trace-quotation objects ]
unit-test

! Initial stack is honoured.
{ { 11 } }
[ { 10 } [ 1 + ] trace-quotation stack>> ] unit-test

! Empty quotation: no steps, stack unchanged.
{ { } { 1 } }
[ { 1 } [ ] trace-quotation
  [ steps>> ] [ stack>> ] bi ] unit-test

! Combinator bodies are traced: keep applies its
! quotation under the trace, and no frame-exhausted
! machinery stop (object f) is recorded.
{ t }
[ { } [ 5 [ dup * ] keep ] trace-quotation objects
  [ \ dup swap member? ] [ \ * swap member? ] bi and ]
unit-test

{ f }
[ { } [ 5 [ dup * ] keep ] trace-quotation objects
  f swap member? ] unit-test

{ { 25 5 } }
[ { } [ 5 [ dup * ] keep ] trace-quotation stack>> ]
unit-test

! A literal f is a real step.
{ { f t } }
[ { } [ f t ] trace-quotation objects ] unit-test

! if traces the taken branch only.
{ t f }
[ { } [ t [ 1 ] [ 2 ] if ] trace-quotation objects
  [ 1 swap member? ] [ 2 swap member? ] bi ] unit-test

! Error: steps up to the throw, error object recorded,
! final stack and last after are f.
{ "bang" f }
[ { } [ 5 demo-boom ]
  { "factor.journal.trace.tests" }
  trace-quotation/vocabs
  [ error>> ] [ stack>> ] bi ] unit-test

{ throw f }
[ { } [ 5 demo-boom ]
  { "factor.journal.trace.tests" }
  trace-quotation/vocabs steps>> last
  [ object>> ] [ after>> ] bi ] unit-test

! Step limit: recursion is abandoned at the limit and
! marked truncated, with no error reported.
{ t f 10 }
[ 10 set-trace-step-limit
  { 100 } [ count-down ]
  { "factor.journal.trace.tests" }
  trace-quotation/vocabs
  [ truncated?>> ] [ error>> ]
  [ steps>> length ] tri
  1000 set-trace-step-limit ] unit-test

! Printable lines: step lines then the outcome.
{ "1 1+1/2  { } -> { 1+1/2 }" "=> { 3 }" }
[ { } [ 3/2 demo-double ]
  { "factor.journal.trace.tests" }
  trace-quotation/vocabs trace>lines
  [ first ] [ last ] bi ] unit-test

! Case assoc tracing, as the gate uses it.
{ { 3 } }
[ H{ { "name" "demo-double-case" }
     { "factor" [ 3/2 demo-double ] } }
  { "factor.journal.trace.tests" }
  trace-case/vocabs stack>> ] unit-test

! trace. prints the same lines.
{ t }
[ { } [ 1 2 + ] trace-quotation trace. t ] unit-test
