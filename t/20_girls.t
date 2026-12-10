use v5.44;
use utf8;
use Test2::V0;
use lib 't/lib';
use Test::PrettyCure;

# `girls` with a team that does not exist dies with the name of that team. The message used to be
# in single quotes, so it said "$team" itself (#7).

use Acme::PrettyCure;

like(
    dies { Acme::PrettyCure->girls('NoSuchTeam') },
    qr/\Acan't find NoSuchTeam at pretty cure\n\z/,
    'the message names the team, without the place in the code',
);

is(Acme::PrettyCure->girl('CureBlack')->name, '美墨なぎさ', 'a girl by the name of her class');
like(
    dies { Acme::PrettyCure->girl('NoSuchGirl') },
    qr/\Acan't find NoSuchGirl at pretty cure\n\z/,
    'a girl who is not there'
);

ok(lives { Acme::PrettyCure->girls }, 'no team is First');

done_testing;
