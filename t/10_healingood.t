use v5.44;
use utf8;
use Test2::V0;
use lib 't/lib';
use Test::PrettyCure;

use Acme::PrettyCure;

my ($nodoka, $chiyu, $hinata, $asumi) = Acme::PrettyCure->girls('Healingood');

isa_ok $nodoka, 'Acme::PrettyCure::Girl::CureGrace';
isa_ok $chiyu,  'Acme::PrettyCure::Girl::CureFontaine';
isa_ok $hinata, 'Acme::PrettyCure::Girl::CureSparkle';
isa_ok $asumi,  'Acme::PrettyCure::Girl::CureEarth';

# The partner says スタート! and エレメントレベル上昇, and they say キュアタッチ! together (#48).
is_output sub { $nodoka->transform($chiyu, $hinata, $asumi); }, <<EOS, '変身時の台詞';
ラビリン「スタート!」
プリキュア・オペレーション!
ラビリン「エレメントレベル上昇ラビ!」
キュアタッチ!
重なる二つの花! キュアグレース! ラビ!
ペギタン「スタート!」
プリキュア・オペレーション!
ペギタン「エレメントレベル上昇ペエ!」
キュアタッチ!
交わる二つの流れ! キュアフォンテーヌ! ペエ!
ニャトラン「スタート!」
プリキュア・オペレーション!
ニャトラン「エレメントレベル上昇ニャ!」
キュアタッチ!
溶け合う二つの光! キュアスパークル! ニャ!
プリキュア・オペレーション!
時を経て繋がる二つの風! キュアアース! ワン!
地球をお手当て! ヒーリングっど♥プリキュア!
EOS

is [ map { $_->fairy->name } $nodoka, $chiyu, $hinata, $asumi ], [qw(ラビリン ペギタン ニャトラン ラテ)],
    'each has her partner';

# challenge is what she says, with what she says together with her partner, but not her partner's.
is [ $nodoka->challenge ], [ 'プリキュア・オペレーション!', 'キュアタッチ!', '重なる二つの花! キュアグレース! ラビ!' ],
    'challenge without the lines of her partner';
is scalar $nodoka->challenge, '重なる二つの花! キュアグレース! ラビ!', 'the last line in scalar context';

done_testing;
