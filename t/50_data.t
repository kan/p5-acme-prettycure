use v5.44;
use utf8;
use Test2::V0;
use lib 't/lib';
use Test::PrettyCure;

# The data of Acme::PrettyCure::Data holds together, and each girl has her class file
# (author/generate-girls.pl makes the missing ones). A pull request that adds a series is checked here.

use Acme::PrettyCure::Data;

my $data = 'Acme::PrettyCure::Data';
my %girl = map { $_ => 1 } $data->girl_names;

# The girl at the root of `isa`: the one a form is of.
sub root ($name) {
    while (my $isa = $data->girl($name)->{isa}) { $name = $isa }
    return $name;
}

subtest 'girls' => sub {
    for my $name (sort keys %girl) {
        my $g = $data->girl($name);
        ok(length $g->{$_}, "$name has $_") for qw(human_name precure_name);
        ok(ref $g->{challenge} eq 'ARRAY' && $g->{challenge}->@*, "$name has a challenge");
        if (my $isa = $g->{isa}) {
            ok($girl{$isa}, "$name is another form of $isa, who is a girl");
        }
        if (defined $g->{series}) {
            ok($data->series($g->{series}), "$name: her series $g->{series} is a series");
        }
        if (my $needs = $g->{needs}) {
            ok($girl{ $needs->{buddy} }, "$name needs $needs->{buddy}, who is a girl");
            ok(length $needs->{message}, "$name says something without her buddy");
        }
        like($g->{birthday}, qr/\A\d{4}-\d\d-\d\d\z/, "$name: birthday is YYYY-MM-DD")
            if defined $g->{birthday};
        like($g->{color}, qr/\A\d+\z/, "$name: color is one of the 256 colors")
            if defined $g->{color};
        ok(!defined $g->{transform} || $g->{transform} eq 'alone',
            "$name: transform is 'alone' or none");

        # Her forms are girls who are other forms of the girl she is from (`isa`, to its root).
        for my $form (($g->{forms} // [])->@*) {
            ok(
                $girl{$form} && root($form) eq root($name) && $form ne root($name),
                "$name: her form $form is another form of " . root($name)
            );
        }
        ok(length $g->{fairy}, "$name: her fairy has a name") if exists $g->{fairy};

        # The images are on the official site, over HTTPS. Whether they are still there is checked
        # by hand in the pull requests that update the data (AGENTS.md).
        like(
            $g->{image_url},
            qr{\Ahttps://www\.toei-anim\.co\.jp/\S+\.(?:jpe?g|gif|png)\z},
            "$name: image_url is an image of the official site"
        ) if length $g->{image_url};
    }
};

subtest 'series' => sub {
    my %number;
    for my $name ($data->series_names) {
        my $s = $data->series($name);
        ok(length $s->{title},         "$name has a title");
        ok(!$number{ $s->{number} }++, "$name: number $s->{number} is its own");
        ok($girl{$_},                  "$name: $_ is a girl") for $s->{members}->@*;
        like($s->{transform}{style}, qr/\A(?:futari|each|chain)\z/, "$name: transform style");
        like($s->{on_air}[$_], qr/\A\d{4}-\d\d-\d\d\z/, "$name: on_air is YYYY-MM-DD") for 0, 1;
        ok($s->{on_air}[0] lt $s->{on_air}[1], "$name: on air from the first day to the last");
        ok($s->{episodes} > 0,                 "$name has episodes");
    }
    my @on_air = map { $data->series($_)->{on_air} } $data->series_names;
    for my $i (1 .. $#on_air) {
        ok($on_air[ $i - 1 ][1] lt $on_air[$i][0],
            "the series $i starts after the series before it ended");
    }
    my @names = $data->series_names;
    is(
        [ map { $data->series($_)->{number} } @names ],
        [ 1 .. @names ],
        'the series are numbered from 1, in order'
    );
};

subtest 'teams of the movies' => sub {
    for my $name ($data->team_names) {
        ok(!$data->series($name), "$name is not also a series");
        for my $member ($data->team($name)->{members}->@*) {
            ok($girl{$member} || $data->series($member), "$name: $member is a girl or a series");
        }
    }
};

subtest 'class files' => sub {
    my @files =
        map { s{\Alib/Acme/PrettyCure/Girl/(\w+)\.pm\z}{$1}r } glob 'lib/Acme/PrettyCure/Girl/*.pm';
    is(
        [ sort @files ],
        [ sort keys %girl ],
        'a file for each girl, and a girl for each file (perl -Ilib author/generate-girls.pl)'
    );
    for my $name (sort keys %girl) {
        my $file = "lib/Acme/PrettyCure/Girl/$name.pm";
        next unless -e $file;
        open my $fh, '<:encoding(UTF-8)', $file or die "$file: $!";
        my ($class) = grep { /^class / } <$fh>;
        my $isa     = $data->girl($name)->{isa};
        my $parent  = $isa ? "Acme::PrettyCure::Girl::$isa" : 'Acme::PrettyCure::Girl';
        like(
            $class,
            qr/\Aclass Acme::PrettyCure::Girl::$name :isa\(\Q$parent\E\)/,
            "$file is her class"
        );
    }
};

done_testing;
