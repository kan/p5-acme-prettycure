[![Actions Status](https://github.com/kan/p5-acme-prettycure/actions/workflows/ci.yml/badge.svg?branch=master)](https://github.com/kan/p5-acme-prettycure/actions?workflow=ci)
# NAME

Acme::PrettyCure - All about Japanese battle heroine "Pretty Cure"

# SYNOPSIS

```perl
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
```

# DESCRIPTION

"Acme::PrettyCure" is most famous Japanese battle heroine.

http://en.wikipedia.org/wiki/Pretty\_Cure

# REQUIREMENTS（動作環境）

**最新の安定版の Perl だけ** を対象にしています（今は Perl 5.44）。

このモジュールのコンセプトは「最新の Perl の機能を、無駄に惜しげもなく使う」ことです。`feature 'class'` やシグネチャなど、新しい Perl で入った機能や試験的な機能を、必要かどうかにかかわらず使っていきます。そのため、古い Perl で動くようにはしません。

- 新しい安定版の Perl が出たら（例年、夏ごろ）、それに合わせて対象を上げます。前の版の Perl で動き続けることは保証しません。
- CI では、最新の安定版に加えて、開発版（今は 5.45.x）でもテストしています。試験的な機能の仕様が変わるのを、早めに見つけるためです。
- Moo は使わず、Perl 本体の `feature 'class'` で書いています。キャラクターの情報は [Acme::PrettyCure::Data](https://metacpan.org/pod/Acme%3A%3APrettyCure%3A%3AData) にデータとして持っています。

# METHODS

## girls

```perl
my @precures = Acme::PrettyCure->girls('AllStar');
```

returns the girls of the team, as `Acme::PrettyCure::Girl` objects.

## members

```
alias of girls.
```

## tv\_series

```perl
my @tv_series_names = Acme::PrettyCure->tv_series;
```

## all\_series

tv series with all movies.

```perl
my @all_series_names = Acme::PrettyCure->all_series;
```

## now

```perl
my @girls = Acme::PrettyCure->now;
my @girls = Acme::PrettyCure->now(on => '2010-03-01');   # HeartCatch
```

returns the girls of the series on air today, or on the day of `on` (a `Time::Piece`, or
YYYY-MM-DD). Between two series, or after the last series in the data, the series aired last before
the day; before the first one, none.

## work

```perl
my $work = Acme::PrettyCure->work('HeartCatch');
say $work->title;               # ハートキャッチプリキュア!
say $work->first_aired->ymd;    # 2010-02-07
my @fairies = $work->fairies;   # シプレ, コフレ, ポプリ, コロン
```

returns the TV series, as an `Acme::PrettyCure::Work` object.

## works

```perl
my @works = Acme::PrettyCure->works;
```

returns all the TV series, in the order they were on air.

# AUTHOR

Kan Fushihara &lt;kan.fushihara at gmail.com>

Kazuhiro Osawa <ko@yappo.ne.jp>

Makamaka Hannyaharamitu &lt;makamaka\[at\]cpan.org>

# SEE ALSO

`Acme::MorningMusume`, `Acme::AKB48`

# LICENSE

This library is free software; you can redistribute it and/or modify
it under the same terms as Perl itself.
