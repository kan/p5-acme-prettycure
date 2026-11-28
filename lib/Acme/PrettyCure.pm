package Acme::PrettyCure;
use v5.44;
use utf8;
use experimental qw(builtin signature_named_parameters);
our $VERSION = '1.0.0';

use Acme::PrettyCure::Data;
use Acme::PrettyCure::Work;

# The girls of a team: a series (First, Smile, ...) or a team of the movies (AllStar, ...).
sub girls ($class, $team = undef) {
    $team ||= 'First';
    my @names = Acme::PrettyCure::Data->members($team) or die "can't find $team at pretty cure";
    return $class->_get(@names);
}

sub members ($class, @args) { $class->girls(@args) }

# The series and the teams of the movies.
sub all_series ($class) { Acme::PrettyCure::Data->series_names, Acme::PrettyCure::Data->team_names }

# The TV series.
sub tv_series ($class) { Acme::PrettyCure::Data->series_names }

# The girls of the series on air on a day: today, or `on => $day` (a Time::Piece, or YYYY-MM-DD).
# Between two series, or after the last one in the data, the one aired last before the day.
sub now ($class, :$on = undef) {
    my $work = Acme::PrettyCure::Work->on($on) or return;
    return $work->girls;
}

# A TV series (Acme::PrettyCure::Work) by its name, and all of them in the order they were on air.
sub work  ($class, $name) { Acme::PrettyCure::Work->new(name => $name) }
sub works ($class)        { Acme::PrettyCure::Work->all }

# Every girl of AllStar transforms, team by team.
sub allstar ($class) {
    for my $group (Acme::PrettyCure::Data->team('AllStar')->{allstar}->@*) {
        my @names = ref $group ? @$group : Acme::PrettyCure::Data->members($group);
        my ($leader, @buddies) = $class->_get(@names);
        $leader->transform(@buddies);
    }
}

# A new girl of each name (Acme::PrettyCure::Girl::<name>).
sub _get ($class, @names) {
    return map {
        my $module = "Acme::PrettyCure::Girl::$_";
        builtin::load_module($module);
        $module->new;
    } @names;
}

__END__

=encoding utf8

=head1 NAME

Acme::PrettyCure - All about Japanese battle heroine "Pretty Cure"

=head1 SYNOPSIS

  use Acme::PrettyCure;

  # retrieve member on their teams
  my @allstar =  Acme::PrettyCure->girls('AllStar');    # retrieve all
  my @allstar1 = Acme::PrettyCure->girls('AllStarDX1'); # retrieve first .. fresh
  my @allstar2 = Acme::PrettyCure->girls('AllStarDX2'); # retrieve first .. heart_catch
  my @first    = Acme::PrettyCure->girls;
  my @mh       = Acme::PrettyCure->girls('MaxHeart');
  my @ss       = Acme::PrettyCure->girls('SplashStar');
  my @five     = Acme::PrettyCure->girls('Five');

  my $hc = Acme::PrettyCure->now; # retrieve active team members

=head1 DESCRIPTION

"Acme::PrettyCure" is most famous Japanese battle heroine.

http://en.wikipedia.org/wiki/Pretty_Cure

=head1 REQUIREMENTS（動作環境）

B<最新の安定版の Perl だけ> を対象にしています（今は Perl 5.44）。

このモジュールのコンセプトは「最新の Perl の機能を、無駄に惜しげもなく使う」ことです。C<feature 'class'> やシグネチャなど、新しい Perl で入った機能や試験的な機能を、必要かどうかにかかわらず使っていきます。そのため、古い Perl で動くようにはしません。

=over 4

=item *

新しい安定版の Perl が出たら（例年、夏ごろ）、それに合わせて対象を上げます。前の版の Perl で動き続けることは保証しません。

=item *

CI では、最新の安定版に加えて、開発版（今は 5.45.x）でもテストしています。試験的な機能の仕様が変わるのを、早めに見つけるためです。

=item *

Moo は使わず、Perl 本体の C<feature 'class'> で書いています。キャラクターの情報は L<Acme::PrettyCure::Data> にデータとして持っています。

=back

=head1 METHODS

=head2 girls

  my @precures = Acme::PrettyCure->girls('AllStar');

returns the girls of the team, as C<Acme::PrettyCure::Girl> objects.

=head2 members

  alias of girls.

=head2 tv_series

  my @tv_series_names = Acme::PrettyCure->tv_series;

=head2 all_series

tv series with all movies.

  my @all_series_names = Acme::PrettyCure->all_series;

=head2 now

  my @girls = Acme::PrettyCure->now;
  my @girls = Acme::PrettyCure->now(on => '2010-03-01');   # HeartCatch

returns the girls of the series on air today, or on the day of C<on> (a C<Time::Piece>, or
YYYY-MM-DD). Between two series, or after the last series in the data, the series aired last before
the day; before the first one, none.

=head2 work

  my $work = Acme::PrettyCure->work('HeartCatch');
  say $work->title;               # ハートキャッチプリキュア!
  say $work->first_aired->ymd;    # 2010-02-07
  my @fairies = $work->fairies;   # シプレ, コフレ, ポプリ, コロン

returns the TV series, as an C<Acme::PrettyCure::Work> object.

=head2 works

  my @works = Acme::PrettyCure->works;

returns all the TV series, in the order they were on air.

=head1 AUTHOR

Kan Fushihara E<lt>kan.fushihara at gmail.comE<gt>

Kazuhiro Osawa E<lt>ko@yappo.ne.jpE<gt>

Makamaka Hannyaharamitu E<lt>makamaka[at]cpan.orgE<gt>

=head1 SEE ALSO

C<Acme::MorningMusume>, C<Acme::AKB48>

=head1 LICENSE

This library is free software; you can redistribute it and/or modify
it under the same terms as Perl itself.

=cut
