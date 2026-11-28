use v5.44;
use utf8;
use Test2::V0;
use JSON::PP;

# The rewrite on `feature 'class'` (#8) prints and returns what 1.0.0 did: t/data/golden.json is the
# record of 1.0.0 (author/record-golden.pl).

use lib 't/lib';
use Test::PrettyCure::Golden qw(collect);

my $golden = do {
    open my $fh, '<:raw', 't/data/golden.json' or die $!;
    local $/;
    JSON::PP->new->utf8->decode(<$fh>);
};
my $now = collect();

# 1.0.0 checked is_precure with Moo, whose message was its own. Only that it dies is the same.
like(
    delete $now->{is_precure_invalid}{error},
    qr/\Adie: 2 is not a boolean/,
    'is_precure only takes a boolean'
);
delete $golden->{is_precure_invalid}{error};

for my $key (sort keys %$golden) {
    is($now->{$key}, $golden->{$key}, $key);
}
is([ sort keys %$now ], [ sort keys %$golden ], 'nothing more is collected');

done_testing;
