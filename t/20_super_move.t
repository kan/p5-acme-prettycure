use v5.44;
use utf8;
use Test2::V0;
use lib 't/lib';
use Test::PrettyCure;
use experimental qw(class);

# The finishing moves (Acme::PrettyCure::SuperMove) (#52).

use Acme::PrettyCure;
use Acme::PrettyCure::SuperMove;

# Runs the code without what it prints, and returns what it returns.
sub quietly :prototype(&) ($code) {
    open my $out, '>', \my $output or die $!;
    local *STDOUT = $out;
    return $code->();
}

my $move = Acme::PrettyCure::SuperMove->new(name => 'MarbleScrew');
isa_ok($move, ['Acme::PrettyCure::SuperMove'], 'new');
is($move->title,            'プリキュア・マーブル・スクリュー',        'title');
is($move->series_name,      'First',                   'series_name');
is($move->method_name,      'marble_screw',            'method_name');
is([ $move->member_names ], [qw(CureBlack CureWhite)], 'member_names');
ok($move->is_combined, 'a move of two');
is(
    [ $move->lines ],
    [
        { by => 'CureBlack', words => 'ブラックサンダー!' },
        { by => 'CureWhite', words => 'ホワイトサンダー!' },
        { by => 'CureWhite', words => 'プリキュアの美しき魂が!' },
        { by => 'CureBlack', words => '邪悪な心を打ち砕く!' },
    ],
    'lines: who says what'
);
is([ $move->words ], [qw(ブラックサンダー! ホワイトサンダー! プリキュアの美しき魂が! 邪悪な心を打ち砕く!)], 'words');
like(
    dies { Acme::PrettyCure::SuperMove->new(name => 'NoSuchMove') },
    qr/\Acan't find NoSuchMove at pretty cure/,
    'unknown move'
);
is(
    [ map { $_->name } Acme::PrettyCure::SuperMove->all ],
    [qw(MarbleScrew RainbowStorm)],
    'all, in order'
);

my ($nagisa, $honoka) = Acme::PrettyCure->girls('First');
is([ map { $_->name } $nagisa->super_moves ], [qw(MarbleScrew RainbowStorm)], 'her moves');
is([ map { $_->name } $honoka->super_moves ], [qw(MarbleScrew RainbowStorm)], 'and her buddy\'s');
ok($move->is_member($nagisa), 'she does it');

like(dies { $nagisa->marble_screw($honoka) }, qr/\A美墨なぎさ is not transformed/, 'not transformed');
quietly { $nagisa->transform($honoka) };
like(dies { $nagisa->marble_screw }, qr/\Aプリキュア・マーブル・スクリュー needs CureWhite/, 'without her buddy');

my $words = "ブラックサンダー!\nホワイトサンダー!\nプリキュアの美しき魂が!\n邪悪な心を打ち砕く!\n";
is_output sub { $nagisa->marble_screw($honoka) }, $words, 'marble_screw';
is_output sub { $honoka->marble_screw($nagisa) }, $words, 'whoever leads, each says her lines';
is_output sub { $nagisa->super_move($honoka) },   $words, 'super_move: her first move';
is_output sub { $nagisa->rainbow_storm($honoka) },
    "希望の力よ! 光の意志よ!\n未来へ向かって、突き進め!\n", 'rainbow_storm';
is_output sub { $move->fire($nagisa, $honoka) }, $words, 'fire';
is(quietly { $nagisa->marble_screw($honoka) }, exact_ref($nagisa), 'returns the leader');

# Another form of her, and a class of a user's own, do her moves.
my ($nagisa_mh, $honoka_mh) = Acme::PrettyCure->girls('MaxHeart');
ok($move->is_member($nagisa_mh), 'CureBlackMH is CureBlack');

class My::Nagisa :isa(Acme::PrettyCure::Girl::CureBlack) { }
ok($move->is_member(My::Nagisa->new), 'a class of a user\'s own is her');

# A girl who does not do it, or has no move.
my ($nozomi) = Acme::PrettyCure->girls('Five');
like(dies { $nozomi->marble_screw }, qr/\A夢原のぞみ does not do プリキュア・マーブル・スクリュー/, 'not her move');
like(
    dies { $move->fire($nozomi, $nagisa, $honoka) },
    qr/\A夢原のぞみ does not do プリキュア・マーブル・スクリュー/,
    'fire: the leader must be one of them, even with them as her buddies'
);
is([ $nozomi->super_moves ], [], 'no moves in the data yet');
like(dies { $nozomi->super_move }, qr/\A夢原のぞみ has no finishing move/, 'no super_move');

done_testing;
