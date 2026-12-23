! Single-step trace for a quotation, headless: the walker
! machinery (tools.walker / tools.continuations) driven
! synchronously through break-hook in this thread, with no
! UI and no walker thread.  Measured 2026-12-24: break
! captures the continuation, the hook records the object
! about to execute and the data stack, and returns the
! continuation stepped (continuation-step) or stepped into
! (continuation-step-into); after-break resumes it.  A
! sentinel word appended to the traced quotation ends the
! trace, so stepping never leaks into the caller.
!
! Stepping rule: step into words of the named vocabularies,
! into the walker's own step-into combinators (call, dip,
! if, execute, dispatch, ...), and into the small kernel
! combinators (keep, bi, when, ...) so quotation bodies are
! traced; step over everything else.  Stepping into
! everything is unusable, measured: a single + dives into
! generic dispatch internals.  Sequence combinators (each,
! map, ...) are atomic unless their vocabulary is named,
! and naming it floods the trace with loop internals.
! Locals words (::) show their load-locals/get-local
! machinery.  The step limit bounds recorded steps, not
! execution time: an atomic nonterminating word still
! hangs, so gate traces rely on the gate subprocess
! timeout.  A break in traced code becomes a step point.
USING: accessors arrays assocs combinators continuations io
kernel kernel.private locals math math.order math.parser
namespaces prettyprint quotations sequences strings
tools.continuations tools.walker vectors words ;
IN: factor.journal.trace

SYMBOL: trace-step-limit

TUPLE: trace-step n depth object before after ;
TUPLE: trace-result steps stack error truncated? ;

<PRIVATE

CONSTANT: default-step-limit 1000

! Kernel/combinators combinators stepped into by default,
! so the quotations they apply are traced.  Their own
! internal stops (over, [ call ], dip, ...) appear at a
! deeper depth; that is the honest Nest view.
CONSTANT: combinator-names
{ "keep" "2keep" "3keep" "bi" "tri" "bi@" "tri@"
  "bi*" "tri*" "cleave" "spread" "when" "unless" }

: (trace-end) ( -- ) ;

TUPLE: trace-state stops truncated? ;

:: (step-into?) ( object vocabs -- ? )
    object word? [
        object "step-into" word-prop >boolean
        object vocabulary>> vocabs member? or
        object name>> combinator-names member?
        object vocabulary>> { "kernel" "combinators" }
            member? and or
    ] [ f ] if ;

! A break inserted at the end of an exhausted inner frame
! fires in the caller with no current object; that stop is
! machinery, not a step.  A literal f still has a frame
! position and is recorded.
: (frame-exhausted?) ( continuation -- ? )
    call>> [ innermost-frame-scan 1 + ]
    [ innermost-frame-executing ] bi
    dup quotation? [ length >= ] [ 2drop f ] if ;

:: (record-stop) ( continuation state -- )
    continuation continuation-current
    continuation data>>
    continuation call>> callstack>array length
    3array state stops>> push ;

:: (trace-hook) ( continuation state vocabs limit
                  -- continuation' )
    continuation continuation-current :> object
    object \ (trace-end) eq? [ continuation ] [
        continuation (frame-exhausted?) [
            continuation continuation-step
        ] [
            state stops>> length limit >= [
                t state truncated?<< f
            ] [
                continuation state (record-stop)
                object vocabs (step-into?)
                [ continuation continuation-step-into ]
                [ continuation continuation-step ] if
            ] if
        ] if
    ] if ;

: (run-traced) ( stack quot -- final )
    add-breakpoint \ (trace-end) suffix with-datastack ;

:: (build-steps) ( stops final -- steps )
    stops empty? [ { } ] [
        stops first third :> base
        stops [| stop index |
            index 1 +
            stop third base - 3 /i 0 max
            stop first stop second
            index 1 + stops ?nth
            [ second ] [ final ] if*
            trace-step boa
        ] map-index
    ] if ;

: (short) ( object -- string )
    unparse dup length 80 >
    [ 80 head "..." append ] when ;

:: (step-line) ( step -- line )
    step n>> number>string " " append
    step depth>> 2 * 20 min CHAR: space <string> append
    step object>> (short) append "  " append
    step before>> (short) append " -> " append
    step after>> dup [ (short) ] [ drop "?" ] if append ;

: (outcome-line) ( result -- line )
    dup truncated?>> [
        steps>> length "truncated after " swap
        number>string append " steps" append
    ] [
        dup error>> [
            error>> "error: " swap (short) append
        ] [
            stack>> "=> " swap (short) append
        ] if
    ] if ;

PRIVATE>

! Bound recorded steps (default 1000).  Reaching the limit
! abandons the traced execution and marks the result
! truncated; it does not bound time inside atomic words.
: set-trace-step-limit ( n -- )
    trace-step-limit set-global ;

! Trace quot on the given initial stack, stepping into
! words of vocabs (a sequence of vocabulary name strings)
! plus the default combinators.  The result carries the
! steps (object, stack before/after, depth), the final
! stack (f on error or truncation), the error object (f
! when the quotation completed) and the truncated flag.
! The last step's after is f when execution did not
! complete normally.
:: trace-quotation/vocabs ( stack quot vocabs -- result )
    V{ } clone f trace-state boa :> state
    trace-step-limit get default-step-limit or :> limit
    f :> final!
    f :> error!
    [ state vocabs limit (trace-hook) ]
    break-hook
    [ [ stack quot (run-traced) f ]
      [ f swap ] recover ]
    with-variable
    error! final!
    state truncated?>> [ f final! f error! ] when
    state stops>> >array final (build-steps)
    final error state truncated?>>
    trace-result boa ;

! Trace quot with every word atomic except the default
! combinators: the quotation's own structure only.
: trace-quotation ( stack quot -- result )
    { } trace-quotation/vocabs ;

! Trace a declaration case assoc (its "factor" quotation
! on an empty stack, as diff testing runs it), stepping
! into words of vocabs.
:: trace-case/vocabs ( case vocabs -- result )
    { } case "factor" of vocabs trace-quotation/vocabs ;

: trace-case ( case -- result )
    { } trace-case/vocabs ;

! Printable lines: one per step, then the outcome.
: trace>lines ( result -- lines )
    [ steps>> [ (step-line) ] map ]
    [ (outcome-line) ] bi suffix ;

: trace. ( result -- )
    trace>lines [ print ] each ;
