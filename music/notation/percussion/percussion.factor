! Factor Music Words -- percussion authoring words.
!
! One word per instrument in the model's
! percussion-instruments table, full name and
! LilyPond-style short name alike:
!
!     [ kick q , snare e , hihat-closed e , bd e , sd q , ] cmn
!
! A word returns a percussion-head; duration and
! expression modifiers promote it to a one-head
! chord-event exactly as a pitch word promotes to a
! note, and simultaneous hits collect with chord:
! [ kick , crash , ] cmn-raw chord q . Emit writes
! the full name. staff-position overrides the printed
! staff step (C4 = 28): snare 33 staff-position q .
! Pitched percussion is a pitch word plus timpani
! (music.notation). This file's word list is generated
! from the instrument table; keep them in step.
USING: accessors kernel music.notation.model sequences ;
IN: music.notation.percussion

:: percussion ( name -- head )
    name percussion-instrument?
    [ "unknown percussion instrument: " name append throw ]
    unless
    name f { } percussion-head boa ;

:: staff-position ( head step -- head' )
    head clone step >>position ;

: kick ( -- head ) "kick" percussion ;
: bd ( -- head ) "kick" percussion ;
: snare ( -- head ) "snare" percussion ;
: sd ( -- head ) "snare" percussion ;
: side-stick ( -- head ) "side-stick" percussion ;
: ss ( -- head ) "side-stick" percussion ;
: clap ( -- head ) "clap" percussion ;
: cp ( -- head ) "clap" percussion ;
: hihat-closed ( -- head ) "hihat-closed" percussion ;
: hh ( -- head ) "hihat-closed" percussion ;
: hihat-pedal ( -- head ) "hihat-pedal" percussion ;
: hhp ( -- head ) "hihat-pedal" percussion ;
: hihat-open ( -- head ) "hihat-open" percussion ;
: hho ( -- head ) "hihat-open" percussion ;
: tom-floor-low ( -- head ) "tom-floor-low" percussion ;
: tomfl ( -- head ) "tom-floor-low" percussion ;
: tom-floor-high ( -- head ) "tom-floor-high" percussion ;
: tomfh ( -- head ) "tom-floor-high" percussion ;
: tom-low ( -- head ) "tom-low" percussion ;
: toml ( -- head ) "tom-low" percussion ;
: tom-mid-low ( -- head ) "tom-mid-low" percussion ;
: tomml ( -- head ) "tom-mid-low" percussion ;
: tom-mid-high ( -- head ) "tom-mid-high" percussion ;
: tommh ( -- head ) "tom-mid-high" percussion ;
: tom-high ( -- head ) "tom-high" percussion ;
: tomh ( -- head ) "tom-high" percussion ;
: crash ( -- head ) "crash" percussion ;
: cymc ( -- head ) "crash" percussion ;
: ride ( -- head ) "ride" percussion ;
: cymr ( -- head ) "ride" percussion ;
: china ( -- head ) "china" percussion ;
: cymch ( -- head ) "china" percussion ;
: ride-bell ( -- head ) "ride-bell" percussion ;
: rb ( -- head ) "ride-bell" percussion ;
: tambourine ( -- head ) "tambourine" percussion ;
: tamb ( -- head ) "tambourine" percussion ;
: splash ( -- head ) "splash" percussion ;
: cyms ( -- head ) "splash" percussion ;
: cowbell ( -- head ) "cowbell" percussion ;
: cb ( -- head ) "cowbell" percussion ;
: crash-2 ( -- head ) "crash-2" percussion ;
: cymc2 ( -- head ) "crash-2" percussion ;
: vibraslap ( -- head ) "vibraslap" percussion ;
: vibs ( -- head ) "vibraslap" percussion ;
: ride-2 ( -- head ) "ride-2" percussion ;
: cymr2 ( -- head ) "ride-2" percussion ;
: bongo-high ( -- head ) "bongo-high" percussion ;
: boh ( -- head ) "bongo-high" percussion ;
: bongo-low ( -- head ) "bongo-low" percussion ;
: bol ( -- head ) "bongo-low" percussion ;
: conga-mute ( -- head ) "conga-mute" percussion ;
: cgm ( -- head ) "conga-mute" percussion ;
: conga-open ( -- head ) "conga-open" percussion ;
: cgo ( -- head ) "conga-open" percussion ;
: conga-low ( -- head ) "conga-low" percussion ;
: cgl ( -- head ) "conga-low" percussion ;
: timbale-high ( -- head ) "timbale-high" percussion ;
: tih ( -- head ) "timbale-high" percussion ;
: timbale-low ( -- head ) "timbale-low" percussion ;
: til ( -- head ) "timbale-low" percussion ;
: agogo-high ( -- head ) "agogo-high" percussion ;
: agh ( -- head ) "agogo-high" percussion ;
: agogo-low ( -- head ) "agogo-low" percussion ;
: agl ( -- head ) "agogo-low" percussion ;
: cabasa ( -- head ) "cabasa" percussion ;
: cab ( -- head ) "cabasa" percussion ;
: maracas ( -- head ) "maracas" percussion ;
: mar ( -- head ) "maracas" percussion ;
: whistle-short ( -- head ) "whistle-short" percussion ;
: whs ( -- head ) "whistle-short" percussion ;
: whistle-long ( -- head ) "whistle-long" percussion ;
: whl ( -- head ) "whistle-long" percussion ;
: guiro-short ( -- head ) "guiro-short" percussion ;
: guis ( -- head ) "guiro-short" percussion ;
: guiro-long ( -- head ) "guiro-long" percussion ;
: guil ( -- head ) "guiro-long" percussion ;
: claves ( -- head ) "claves" percussion ;
: cl ( -- head ) "claves" percussion ;
: woodblock-high ( -- head ) "woodblock-high" percussion ;
: wbh ( -- head ) "woodblock-high" percussion ;
: woodblock-low ( -- head ) "woodblock-low" percussion ;
: wbl ( -- head ) "woodblock-low" percussion ;
: cuica-mute ( -- head ) "cuica-mute" percussion ;
: cuim ( -- head ) "cuica-mute" percussion ;
: cuica-open ( -- head ) "cuica-open" percussion ;
: cuio ( -- head ) "cuica-open" percussion ;
: triangle ( -- head ) "triangle" percussion ;
: tri ( -- head ) "triangle" percussion ;
: triangle-open ( -- head ) "triangle-open" percussion ;
: trio ( -- head ) "triangle-open" percussion ;
: bass-drum ( -- head ) "bass-drum" percussion ;
: bassdrum ( -- head ) "bass-drum" percussion ;
: snare-drum ( -- head ) "snare-drum" percussion ;
: snaredrum ( -- head ) "snare-drum" percussion ;
: cymbal ( -- head ) "cymbal" percussion ;
: cym ( -- head ) "cymbal" percussion ;
: suspended-cymbal ( -- head ) "suspended-cymbal" percussion ;
: suscym ( -- head ) "suspended-cymbal" percussion ;
: tamtam ( -- head ) "tamtam" percussion ;
: tt ( -- head ) "tamtam" percussion ;
: gong ( -- head ) "gong" percussion ;
: temple-block ( -- head ) "temple-block" percussion ;
: tblk ( -- head ) "temple-block" percussion ;
: castanets ( -- head ) "castanets" percussion ;
: cast ( -- head ) "castanets" percussion ;
: whip ( -- head ) "whip" percussion ;
: anvil ( -- head ) "anvil" percussion ;
: brake-drum ( -- head ) "brake-drum" percussion ;
: brake ( -- head ) "brake-drum" percussion ;
