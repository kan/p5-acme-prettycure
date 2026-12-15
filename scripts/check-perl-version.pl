#!/usr/bin/env perl
# Checks that the Perl of the development container (the FROM line of Dockerfile) is the version named
# everywhere else that has to move with it (AGENTS.md, "テスト"). Only the latest stable Perl is
# supported, so all of them move together when a new one is out. Dependabot updates only the FROM line
# of the Dockerfile, which names the full version (5.44.0), so that it does for a maintenance release
# too; without this check, its pull request would pass CI on the old version. The Perl docker/Dockerfile
# builds from its source (ARG PERL_VERSION) is checked against the full version: its SHA-256
# (ARG PERL_SHA256) is checked by the build.
#
# Usage: perl scripts/check-perl-version.pl
#
# It runs on any Perl 5 (the CI job runs it on the runner's), so it uses none of the newer features.
use strict;
use warnings;
use utf8;
binmode STDOUT, ":encoding(UTF-8)";
binmode STDERR, ":encoding(UTF-8)";
use FindBin;

# A version such as 5.44.
my $V = qr/5\.[0-9]+/;

chdir "$FindBin::Bin/.." or die "cannot chdir to the repository root: $!\n";

sub slurp {
    my ($path) = @_;
    open my $fh, '<:encoding(UTF-8)', $path or die "cannot open $path: $!\n";
    local $/;
    return scalar <$fh>;
}

my ( $want, $point ) = slurp('Dockerfile') =~ /^FROM\s+perl:($V)\.([0-9]+)\s*$/m
    or die "Dockerfile: no FROM perl:<version>.<n> line\n";
my $full = "$want.$point";

my $ci      = slurp('.github/workflows/ci.yml');
my $publish = slurp('.github/workflows/publish.yml');

# Each entry: where it is, and the versions found there. An empty list is an error too, so that a
# rewritten file does not pass by no longer matching.
my @found = (
    [ 'docker-compose.yml: the volume name (perl-local-<version>)',
        [ slurp('docker-compose.yml') =~ /perl-local-($V)/g ] ],
    [ "ci.yml: the stable Perl of the test matrix (perl: '<version>')",
        [ $ci =~ /^\s*-\s*perl:\s*["']?($V)["']?\s*$/mg ] ],
    [ 'ci.yml: the container images perl:<version> (author, dist, coverage)',
        [ $ci =~ /^\s*image:\s*perl:($V)\s*$/mg ] ],
    [ 'ci.yml: perl-version of actions-setup-perl (os)',
        [ $ci =~ /^\s*perl-version:\s*["']?($V)["']?\s*$/mg ] ],
    [ 'publish.yml: perl-version passed to publish-cpan.yml',
        [ $publish =~ /^\s*perl-version:\s*["']?($V)["']?\s*$/mg ] ],
    [ "cpanfile: requires 'perl' (5.0XX)",
        [ map { s/\A5\.0*/5./r } slurp('cpanfile') =~ /^requires\s+'perl'\s*=>\s*'(5\.[0-9]+)'/mg ] ],
    [ 'lib/Acme/PrettyCure.pm: REQUIREMENTS of the POD (今は Perl <version>)',
        [ slurp('lib/Acme/PrettyCure.pm') =~ /今は Perl ($V)/g ] ],

    # Of the full version: the image builds that Perl from its source.
    [ 'docker/Dockerfile: the Perl built (ARG PERL_VERSION=<version>.<n>)',
        [ slurp('docker/Dockerfile') =~ /^ARG\s+PERL_VERSION=($V\.[0-9]+)\s*$/mg ], $full ],
);

my @errors;
for my $entry (@found) {
    my ( $where, $versions, $expected ) = @$entry;
    $expected //= $want;
    if ( !@$versions ) {
        push @errors, "$where: not found";
        next;
    }
    for my $got (@$versions) {
        push @errors, "$where: $got" if $got ne $expected;
    }
}

if (@errors) {
    print STDERR "The Perl of Dockerfile is $full, but:\n";
    print STDERR "  $_\n" for @errors;
    print STDERR "Update them in the same pull request (AGENTS.md, \"テスト\").\n";
    exit 1;
}
print "Perl $full everywhere\n";
