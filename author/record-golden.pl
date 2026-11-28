#!/usr/bin/env perl
# Records what Acme::PrettyCure 1.0.0 prints and returns, into t/data/golden.json, so that the rewrite
# on `feature 'class'` (#8) can be checked to behave the same (t/40_golden.t).
#
# It was run once, on the code of 1.0.0, before the rewrite:
#
#     perl -Ilib -Ilocal/lib/perl5 author/record-golden.pl > t/data/golden.json
#
# Do not run it again on the new code: the file is the record of the old behavior.
use strict;
use warnings;
use utf8;
use JSON::PP;
use Encode qw(decode_utf8);

use Acme::PrettyCure;

my @girls = qw(
    CureBlack CureWhite CureBlackMH CureWhiteMH ShinyLuminous
    CureBloom CureEgret CureBright CureWindy
    CureDream CureRouge CureLemonade CureMint CureAqua MilkyRose
    CurePeach CureBerry CurePine CurePassion
    CureBlossom CureMarine CureSunshine CureMoonlight CureFlower
    CureMelody CureRhythm CureBeat CureMuse
    CureHappy CureSunny CurePeace CureMarch CureBeauty CureEcho
    CureHeart CureDiamond CureRosetta CureSword CureAce
);

sub girl { my ($name) = @_; my ($g) = Acme::PrettyCure->_get($name); $g }

# What a piece of code prints, as characters, and how it ends (the message if it died).
sub run {
    my ($code) = @_;
    my $output = '';
    open my $out, '>', \$output or die $!;
    my $error;
    {
        local *STDOUT = $out;
        local $SIG{__WARN__} = sub { $error .= "warn: $_[0]" };
        eval { $code->(); 1 } or $error .= 'die: ' . ( $@ =~ s/ at \S+ line \d+\.?\n\z//r );
    }
    close $out;
    my %r = ( output => decode_utf8($output) );
    $r{error} = $error if defined $error;
    return \%r;
}

my %golden;

for my $name (@girls) {
    my $g = girl($name);
    my %d = ( class => ref $g );
    for my $m (qw(human_name precure_name name age blood_type color image_url fairy_name message)) {
        $d{$m} = $g->$m if $g->can($m);
    }
    $d{challenge} = [ $g->challenge ];
    $d{birthday}  = $g->birthday->ymd if $g->can('birthday');
    $d{is_precure} = $g->is_precure;
    $golden{girl}{$name} = \%d;

    # Alone. CureFlower depends on the day, so she is left out here.
    next if $name eq 'CureFlower';
    my $alone = girl($name);
    $golden{alone}{$name} = run( sub { $alone->transform } );
    $golden{alone}{$name}{name} = $alone->name;
}

# The teams, transformed by their first member with the others as buddies, and also by the first member
# with only the second one, and by the second member leading the first one.
for my $team (sort Acme::PrettyCure->all_series) {
    $golden{team}{$team} = [ map { ref } Acme::PrettyCure->girls($team) ];
}
for my $team (sort Acme::PrettyCure->tv_series) {
    my ( $leader, @buddies ) = Acme::PrettyCure->girls($team);
    $golden{transform}{$team}{all} = run( sub { $leader->transform(@buddies) } );
    $golden{transform}{$team}{all}{names} = [ map { $_->name } $leader, @buddies ];

    my ( $first, $second ) = Acme::PrettyCure->girls($team);
    $golden{transform}{$team}{pair} = run( sub { $first->transform($second) } );
    $golden{transform}{$team}{pair}{names} = [ map { $_->name } $first, $second ];

    ( $first, $second ) = Acme::PrettyCure->girls($team);
    $golden{transform}{$team}{reversed} = run( sub { $second->transform($first) } );
    $golden{transform}{$team}{reversed}{names} = [ map { $_->name } $first, $second ];
}

# The pairs of Splash Star in their other forms, and the MaxHeart pair.
for my $pair ( [qw(CureBright CureWindy)], [qw(CureWindy CureBright)], [qw(CureBloom CureWindy)],
    [qw(CureBlackMH CureWhiteMH)] )
{
    my ( $a, $b ) = map { girl($_) } @$pair;
    $golden{pair}{"@$pair"} = run( sub { $a->transform($b) } );
    $golden{pair}{"@$pair"}{names} = [ $a->name, $b->name ];
}

# Transforming twice.
{
    my $g = girl('CureHappy');
    $g->transform for 1 .. 0;
    run( sub { $g->transform } );
    $golden{twice} = run( sub { $g->transform } );
}

$golden{allstar} = run( sub { Acme::PrettyCure->allstar } );
$golden{now} = [ map { ref } Acme::PrettyCure->now ];
$golden{tv_series} = [ sort Acme::PrettyCure->tv_series ];
$golden{all_series} = [ sort Acme::PrettyCure->all_series ];
$golden{members} = [ map { ref } Acme::PrettyCure->members('Five') ];
$golden{girls_default} = [ map { ref } Acme::PrettyCure->girls ];
$golden{unknown_team} = run( sub { Acme::PrettyCure->girls('NoSuchTeam') } );

# powerup of Splash Star keeps whether she is transformed.
for my $name (qw(CureBloom CureEgret)) {
    for my $transformed ( 0, 1 ) {
        my $g = girl($name);
        $g->is_precure($transformed);
        my $p = $g->powerup;
        $golden{powerup}{$name}[$transformed] = { class => ref $p, is_precure => $p->is_precure, name => $p->name };
    }
}

# The janken of CurePeace for each episode.
{
    my $g = girl('CurePeace');
    $golden{janken}{$_} = $g->challenge_with_jankenpon($_) for 1 .. 49;
}

# MilkyRose turns back into a fairy.
{
    my $g = girl('MilkyRose');
    my @names = ( $g->name );
    run( sub { $g->transform } );
    push @names, $g->name;
    $g->powerdown;
    push @names, $g->name, $g->is_fairy, $g->is_precure;
    run( sub { $g->transform } );
    push @names, $g->name, $g->is_fairy;
    $golden{milkyrose} = \@names;
}

# is_precure only takes 0 and 1.
$golden{is_precure_invalid} = run( sub { girl('CureHappy')->is_precure(2) } );

print JSON::PP->new->utf8->canonical->pretty->encode( \%golden );
