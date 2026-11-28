use v5.44;
use utf8;
use experimental qw(class);

# A TV series of Pretty Cure: its title, when it was on air, its girls and its fairies. The data is
# `%SERIES` of Acme::PrettyCure::Data.
class Acme::PrettyCure::Work;

use Time::Piece ();
use Acme::PrettyCure::Data;
use Acme::PrettyCure::Fairy;

# The name of the series in Acme::PrettyCure::Data (First, Smile, ...).
field $name :param :reader;
field $data = Acme::PrettyCure::Data->series($name) // die "can't find $name at pretty cure\n";

method title    { $data->{title} }
method number   { $data->{number} }
method episodes { $data->{episodes} }

# A day of YYYY-MM-DD, as Time::Piece. Lexical: only the methods here call it, with ->&.
my method day ($ymd) { Time::Piece->strptime($ymd, '%Y-%m-%d') }

# The days of the first and the last episodes, as Time::Piece.
method first_aired { $self->&day($data->{on_air}[0]) }
method last_aired  { $self->&day($data->{on_air}[1]) }

# Whether it was on air on the day (a Time::Piece, or YYYY-MM-DD), from the first to the last episode.
method is_on_air ($day) {
    my $ymd = ref $day ? $day->ymd : $day;
    return $data->{on_air}[0] le $ymd && $ymd le $data->{on_air}[1];
}

# The names of its girls (Acme::PrettyCure::Girl::<name>).
method member_names { $data->{members}->@* }

# Its girls, as new objects.
method girls {
    require Acme::PrettyCure;
    return Acme::PrettyCure->_get($self->member_names);
}

# Its fairies: the partners of the girls, in the order of the girls, then the fairies of the team.
method fairies {
    my (@fairies, %seen);
    for my $girl ($self->member_names) {
        my $fairy = Acme::PrettyCure::Data->girl($girl)->{fairy} // next;
        push @fairies, Acme::PrettyCure::Fairy->new(name => $fairy, partner => $girl)
            unless $seen{$fairy}++;
    }
    push @fairies, map { Acme::PrettyCure::Fairy->new(name => $_) }
        grep { !$seen{$_}++ } ($data->{fairies} // [])->@*;
    return @fairies;
}

# All the series, in the order they were on air.
sub all ($class) {
    map { $class->new(name => $_) } Acme::PrettyCure::Data->series_names;
}

# The series on air on the day (today by default). Between two series, or after the last one in the
# data, the one aired last before the day. Before the first one, none.
sub on ($class, $day = undef) {
    my $ymd = !defined $day ? Time::Piece::localtime()->ymd : ref $day ? $day->ymd : $day;
    my ($work) = grep { $_->first_aired->ymd le $ymd } reverse $class->all;
    return $work;
}

1;
