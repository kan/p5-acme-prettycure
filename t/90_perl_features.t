use v5.44;
use utf8;
use Test2::V0;
use lib 't/lib';
use Test::PrettyCure;

# The features of Perl this module wanted and could not use yet, because they do not work as documented
# in the Perl of now. Each is a TODO: when a Perl fixes it, this says "TODO passed" (the job of the
# development Perl in ci.yml is the first to see it), and the feature can then be used in lib/.

# 5.44: foreach with several variables and aliased references (perldelta, "Multi-variable foreach can
# now use aliased references"). In 5.44.0, the second time the same loop runs it dies with "Assigned
# value is not a SCALAR reference". It was to be used in Acme::PrettyCure::Data->series_names.
{
    use experimental qw(refaliasing declared_refs);
    my %series = (First => { number => 1 }, MaxHeart => { number => 2 });
    my sub numbers () {
        my @n;
        foreach my ($name, \%data) (%series) {
            push @n, "$name=$data{number}";
        }
        return join ' ', sort @n;
    }
    is(numbers(), 'First=1 MaxHeart=2', 'foreach my ($k, \%v): the first time');
    my $todo = todo 'Perl 5.44.0: the second time the loop runs, it dies';
    is(eval { numbers() } // $@, 'First=1 MaxHeart=2', 'foreach my ($k, \%v): the second time');
}

done_testing;
