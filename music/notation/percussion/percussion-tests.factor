USING: kernel music.notation music.notation.model
       music.notation.percussion sequences tools.test ;
IN: music.notation.percussion.tests

{ t } [ kick percussion-head? ] unit-test
{ "kick" } [ bd instrument>> ] unit-test
{ "snare" } [ sd instrument>> ] unit-test
{ t } [ [ kick q , snare e , ] cmn first chord-event? ]
    unit-test
{ 1/8 } [ [ kick q , snare e , ] cmn second duration>> ]
    unit-test
{ 1/4 } [ [ kick , snare , ] cmn second duration>> ]
    unit-test
{ 2 } [ [ [ kick , crash , ] cmn-raw chord q , ] cmn
        first heads>> length ] unit-test
{ 33 } [ snare 33 staff-position position>> ] unit-test
{ 35 } [ snare percussion-head-position ] unit-test
{ t } [ [ kick q , ] cmn first event-percussion? ]
    unit-test
