! Ceiling breach demo: this vocabulary allows itself
! only mutation, but fetch needs file and io.
USING: factor.caps factor.caps.demo io kernel ;
IN: factor.caps.demo.ceiling

VOCAB-CAPS: needs mutation ;

: fetch ( path -- ) load-score print ;
CAPS: fetch needs file io fails not-found io-error ;
