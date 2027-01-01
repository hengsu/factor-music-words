! Factor Music Words -- factor.caps.leaves:
! needs/fails annotations for standard-library
! leaf words (2027-01-02).
!
! The caps checker is only as honest as its leaf
! annotations: an unannotated leaf contributes
! nothing, so a caller can under-declare through
! it.  This vocabulary annotates the effectful
! leaves this project actually calls, plus the
! neighbouring leaves of the same families
! (randomness, environment) so new code using
! them is caught too.  No project word currently
! calls a network or FFI leaf (checked 2027-01-02:
! FUNCTION:/LIBRARY: occur only as strings in the
! journal FFI inventory), so none is annotated;
! add leaves here when that changes.
!
! Mutation leaves are the common in-place words.
! Slot setters (>>slot) and tuple construction are
! generated per tuple and cannot be listed here;
! a word mutating through a setter alone still
! looks pure to the checker.  That limit is
! stated in the manual.
USING: assocs calendar environment factor.caps io
io.directories io.files io.launcher kernel math namespaces
random sequences sets system threads ;
IN: factor.caps.leaves

! Console / stream io.
CAPS: io:print needs io fails io-error ;
CAPS: io:write needs io fails io-error ;
CAPS: io:nl needs io fails io-error ;
CAPS: io:bl needs io fails io-error ;
CAPS: io:flush needs io fails io-error ;
CAPS: io:readln needs io fails io-error ;

! Files.
CAPS: io.files:file-contents
    needs file io fails not-found io-error ;
CAPS: io.files:set-file-contents
    needs file io fails io-error ;
CAPS: io.files:file-exists?
    needs file fails io-error ;
CAPS: io.directories:delete-file
    needs file fails not-found io-error ;
CAPS: io.directories:make-directories
    needs file fails io-error ;
CAPS: io.directories:directory-files
    needs file fails not-found io-error ;

! Randomness (no current project caller).
CAPS: random:random needs randomness fails ;
CAPS: random:random-bits
    needs randomness fails invalid-argument ;
CAPS: random:randoms needs randomness fails ;

! Clock and threads.
CAPS: calendar:now needs clock fails ;
CAPS: threads:sleep needs clock fails ;
CAPS: threads:spawn needs process fails ;

! Processes and environment.
CAPS: io.launcher:run-process
    needs process file fails not-found io-error ;
CAPS: system:exit needs process fails ;
CAPS: environment:os-env needs environment fails ;
CAPS: environment:os-envs needs environment fails ;

! In-place mutation of collections and globals.
CAPS: sequences:push needs mutation fails ;
CAPS: sequences:pop needs mutation fails index-error ;
CAPS: sequences:set-nth
    needs mutation fails index-error ;
CAPS: assocs:set-at needs mutation fails ;
CAPS: assocs:delete-at needs mutation fails ;
CAPS: assocs:change-at needs mutation fails ;
CAPS: sets:adjoin needs mutation fails ;
CAPS: namespaces:set-global needs mutation fails ;
CAPS: namespaces:change-global needs mutation fails ;

! Failure-only leaves: partial operations whose
! failure propagates to every caller.
CAPS: math:/ fails division-by-zero ;
CAPS: math:/i fails division-by-zero ;
CAPS: math:mod fails division-by-zero ;
CAPS: sequences:nth fails index-error ;
CAPS: sequences:first fails index-error ;
CAPS: sequences:second fails index-error ;
CAPS: sequences:rest fails index-error ;
