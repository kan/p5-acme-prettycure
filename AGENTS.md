# AGENTS.md

Acme::PrettyCure の開発の手引き。人にも、自動で PR を出すエージェント（Claude）にも向けて書いている。
メンテナがリリースで行う操作の手順は `RELEASE.md`。

## このモジュールについて

- コンセプトは「最新の Perl の機能を、無駄に惜しげもなく使う」。対応するのは**最新の安定版の Perl だけ**（今は 5.44）。
  OS は限らない（Linux、macOS、Windows で CI を回す）
- クラスは Perl 本体の `feature 'class'` で書く。Moo などのオブジェクト指向のモジュールは使わない
- キャラクターとシリーズの情報は `lib/Acme/PrettyCure/Data.pm` にデータとして持つ。キャラクターごとの
  クラス（`lib/Acme/PrettyCure/Girl/*.pm`）は、そのデータを読む 1 行のクラス
- 年 4 回（各月の 20 日）、Claude の cloud の定期実行がデータを更新する PR を出し、作者がレビューして
  マージする。手順は `author/periodic-update.md`
  - 1 月：新作の追加
  - 2 月：前作の確定の補正
  - 8 月：年の途中で出た追加戦士・フォーム、と Perl の版の更新
  - 10 月：秋に公開された作品の映画の追加（`%MOVIES`。ゲストのプリキュアと、映画だけのプリキュアも）

## ファイル構成

| パス | 中身 |
|---|---|
| `lib/Acme/PrettyCure.pm` | 入口（`girls`、`now`、`work` など）と、日本語の POD（README の元） |
| `lib/Acme/PrettyCure/Data.pm` | 作品、チーム、映画、キャラクターのデータ。新しい作品と映画はここに足す |
| `lib/Acme/PrettyCure/Girl.pm` | キャラクターの基底クラス |
| `lib/Acme/PrettyCure/Girl/*.pm` | キャラクターごとの 1 行のクラス（`author/generate-girls.pl` が作る）。個別のネタはここに書き足す |
| `lib/Acme/PrettyCure/Team.pm` | 変身の流れ（futari / each / chain） |
| `lib/Acme/PrettyCure/Work.pm`、`Movie.pm`、`Fairy.pm` | 作品、映画、妖精 |
| `script/precure`、`lib/Acme/PrettyCure/CLI.pm` | `precure` コマンド。`script/precure` は `CLI` を呼ぶだけで、サブコマンドは `CLI` のメソッド。`t/80_cli.t` が `CLI->run` を呼んで確かめる |
| `docker/Dockerfile` | `precure` を試すための配布用のイメージ（`ghcr.io/kan/p5-acme-prettycure`）。開発用のルートの `Dockerfile` とは別。Alpine の上で Perl をソースからビルドし、実行用のイメージは scratch に、Perl と XS モジュールがリンクしている Alpine のパッケージだけを `apk add --root` で入れる（apk の記録も入るので、Grype が検査できる）。シェルは無い。入れるパッケージは、ビルドしたものがリンクしているライブラリを `scanelf` が集めて決める（手で持つ一覧は、証明書と tzdata のようにリンクされないものだけ）。`image.yml` がタグのソースからビルドして push する（`publish.yml` がリリースのたびに呼ぶ）。`ci.yml` の `docker-image` ジョブが PR ごとにビルドを確かめる。どちらも `scripts/check-docker-image.sh` で動作を確かめる。脆弱性は Grype が見る（`ci.yml` の `docker-image` は修正版のある high 以上で落ち、`image-scan.yml` は ghcr.io の `latest` を週 1 で検査する。結果はどちらも Code scanning）。`image-scan.yml` は、Alpine のパッケージに修正版のある脆弱性があれば `image.yml` で `latest` と同じ版のタグから作り直し、その数が減ったときだけ push する。**イメージだけを作り直すときに `publish.yml` を走らせない**（PAUSE へもう一度アップロードしようとする） |
| `lib/Acme/PrettyCure/I18N.pm`、`I18N/*.pm` | 誰も得をしない I18N（Locale::Maketext）。`I18N/en.pm` が英語の Lexicon（データの日本語 → 公式の英語の名前と題名）。新しい作品を足すときは、公式の英語の表記があれば足す。訳の無い言葉はローマ字になるので、推測で訳を足さない。`t/70_i18n.t` が、データに無い言葉が残っていないかを確かめる |
| `lib/Acme/PrettyCure/Image.pm`、`Image/*.pm` | 画像の取得とキャッシュ、端末への出力（Kitty / iTerm2 / Sixel / 半ブロック） |
| `t/` | テスト（Test2::V0）。`t/lib/Test/PrettyCure.pm` が共通部分、`t/50_data.t` がデータの整合性、`t/90_perl_features.t` が使えていない Perl の機能の TODO |
| `xt/` | author tests（Perl::Critic、POD、META.json） |
| `author/` | 開発用のスクリプト（キャラクターのファイルの生成、画像の URL の確認、1.0.0 の記録）と、データの定期更新の手順（`periodic-update.md`。配布物には入れない） |
| `cpanfile.snapshot`、`cpanfile.snapshot.sha256`、`caravan.toml` | 開発に使う依存の版とチェックサムの固定と、Caravan の設定（下の「テスト」）。配布物には入れない |
| `scripts/tagpr/` | kan/tagpr-scripts の subtree。手で編集しない |
| `scripts/check-perl-version.pl` | Perl と Caravan の版が揃っているかの確認 |
| `scripts/check-docker-image.sh`、`scripts/count-fixable.sh` | 配布用のイメージの動作の確認と、Grype の結果から修正版のある Alpine のパッケージの脆弱性を数えるもの（`image.yml`、`image-scan.yml`、`ci.yml` が使う） |

## 書き方の制約

- **各ファイルの先頭は `use v5.44;`**（strict、warnings、say、シグネチャ、`module_true`）。試験的な機能は
  `use experimental qw(...)` で警告を止めて使う。新しい Perl の機能は、使えるところでは使う（コンセプト）
- クラスは `class` / `field` / `method`。サブルーチンにはシグネチャを付ける
- **シグネチャを持つ `method` の本体を空にしない**（`{ return }` と書く）。Perl 5.44.0 の B::Deparse が死に、
  Devel::Cover がそのファイルのカバレッジを失う（`t/90_perl_features.t`）
- 依存はコアのモジュールか、`cpanfile` に書いたものだけ。増やすときは `cpanfile` に足す
- **公開している振る舞いを変えない。** 台詞の出力、メソッドの戻り値、`die` するかどうかは、利用者のコードや
  テスト（`t/40_golden.t` は 1.0.0 との比較）が頼っている。変えるときは `CHANGELOG.md` に書く
- 整形は `.perltidyrc` の perltidy。Perl::Critic は `xt/perlcriticrc`（`class` の構文を読めない PPI に合わせて、
  いくつかのポリシーを外している）
- テストはネットワークに出ない（HTTP はモック）。Windows でも動くように、パスは `File::Spec` で作り、
  `getpwuid` のような Unix だけの関数は `eval` で包む

## テスト

手元の Perl が 5.44 でなければ、`docker-compose.yml` のコンテナで実行する。イメージは repo の
`Dockerfile`（公式の `perl:5.44.0` に [Caravan](https://caravan.cpanmin.us/) を足したもの）からビルドされる。

```sh
docker compose run --rm perl caravan install --frozen           # 依存を入れる（下のボリューム）
docker compose run --rm perl caravan exec -- prove -lr t        # 全テスト
docker compose run --rm perl caravan exec -- prove -l xt        # author tests（Perl::Critic、POD、META.json）
docker compose run --rm perl caravan exec -- minil build        # 生成物の作り直し（下の「生成物」）
```

- コンテナはホストのユーザー（既定は uid / gid 1000）で動くので、書き出したファイルは root の所有に
  ならない。ホストの uid / gid が 1000 でなければ、repo 直下の `.env`（`.gitignore` 済み。compose が
  自動で読む）に `HOST_UID=<uid>` と `HOST_GID=<gid>` を書き、`docker compose build` からやり直す。
  ボリュームの所有者は作ったときの uid のまま変わらないので、作った後なら `docker compose down -v` で
  消してから入れ直す
- 依存は、コンテナの `HOME`（`/home/dev`、名前付きボリューム `home`）の `~/.caravan` に入る（repo の
  `local/` ではない）。コンテナの中では、依存を使うコマンド（`prove`、`minil`、`perl`）に `caravan exec --` を
  付ける。付けないと依存が見つからない
- **依存の版は `cpanfile.snapshot`、アーカイブの SHA-256 は `cpanfile.snapshot.sha256` で固定している。**
  どちらも Caravan が書くので、手で編集しない。`cpanfile` を変えたら `--frozen` を付けずに
  `caravan install` を実行し、2 つとも同じ PR でコミットする。依存を新しい版に上げるのは `caravan update`
  （Dependabot は上げない）。公開から 3 日たっていない版は選ばれない（`caravan.toml` の `cooldown`）
- 脆弱性の修正版は 3 日待たずに上げる（`caravan update --cooldown-exempt <モジュール> <モジュール>`）
- **macOS でだけ要るモジュール（`Mozilla::CA` など）は、Linux の `caravan install` では `cpanfile.snapshot` に
  入らない。** 入っていたものも、それを要るモジュールを Linux で新しい版に上げると消える。足りないと `test (macos-latest)` が落ち、足す差分が
  「Show the modules cpanfile.snapshot lacks for macOS」のステップのログに出る。その差分を `git apply` で
  取り込んでコミットする
- `caravan install` が入れるのは runtime、test、develop の `requires` だけ。`configure` は入らないので、
  `minil` に要る `Module::Build::Tiny` は `develop` にも書いてある。`recommends` も入らないが、JPEG と GIF の
  画像は、Imager がビルドのときに libjpeg と giflib のヘッダー（イメージに入っている）を見つけて読めるようにする
- `caravan install` が失敗したら、エラーに出るログのファイルを
  `docker compose run --rm perl cat <ログのパス>` で読む
- Caravan の版は `Dockerfile` の `ARG CARAVAN_VERSION` と、アーキテクチャごとの `ARG CARAVAN_SHA256_*`
  （リリースの `SHA256SUMS` の値）、`ci.yml` の `CARAVAN_VERSION` と `CARAVAN_SHA256_*` で固定している。
  Dependabot は上げないので、すべて同じ PR で手で上げる（`Dockerfile` と `ci.yml` がずれていると
  `perl-version-sync` が落ちる）
- カバレッジは、コンテナの中（`docker compose run --rm perl bash`）で次を実行する
  （`--with` は `cpanfile` に無いモジュールをその実行にだけ足す）

  ```sh
  HARNESS_PERL_SWITCHES=-MDevel::Cover=+ignore,^t/ caravan run --with Devel::Cover prove -lr t
  caravan run --with Devel::Cover cover
  ```

### Perl の版を上げる

新しい安定版の Perl が出たら（例年、夏）、次をすべて同じ PR で上げる。`scripts/check-perl-version.pl`
が、どれかが `Dockerfile` とずれていると落とす（CI の `perl-version-sync` ジョブ）。

- `Dockerfile` の `FROM perl:<版>.<番号>`（3 つ組。この一覧で Dependabot が上げるのはここだけ）
- `docker/Dockerfile` の `ARG PERL_VERSION`（`FROM` と同じ 3 つ組）と `ARG PERL_SHA256`（Perl をソースから
  ビルドする）。チェックサムは https://www.cpan.org/src/5.0/ の `perl-<版>.<番号>.tar.gz.sha256.txt`
- `.github/workflows/ci.yml` の `perl: '<版>'`、`image: perl:<版>`、`perl-version: '<版>'`（macOS / Windows）
- `.github/workflows/publish.yml` の `perl-version`
- `cpanfile` の `requires 'perl' => '5.0<版>'`。変えたら `caravan install` で `cpanfile.snapshot` も更新する
- `lib/Acme/PrettyCure.pm` の POD の REQUIREMENTS（「今は Perl <版>」）。`README.md` は `minil build` で作り直す

あわせて、`t/90_perl_features.t` の TODO が新しい Perl で通る（直った）ようになっていれば、TODO を外して
その機能を `lib/` で使い始める。POD の「使いたかったが、まだ使えていないもの」からも外す。

同じ版の保守リリース（5.44.1 など）が出たときは、Dependabot が `Dockerfile` の `FROM perl:<版>.<番号>` を
上げる PR を出す。その PR で、`docker/Dockerfile` の `ARG PERL_VERSION` と `ARG PERL_SHA256` を手で上げる
（上げるまで `perl-version-sync` が落ちる）。ほかの場所は `<版>`（5.44）だけを書いているので変えない。

ボリュームは Perl の版を変えてもそのまま使える（Caravan がビルドを Perl の版ごとに分けて置く）。

## 生成物

- `README.md`、`META.json`、`Build.PL` は Minilla が作る。直接編集せず、元（POD、`cpanfile`、
  `minil.toml`）を直して `minil build` し、同じ PR でコミットする。リリースの workflow は作り直さず、
  コミットされたものをそのまま配布する。作り直し忘れは `ci.yml` の `dist` ジョブが落とす
  （`META.json` の `x_contributors` は比べない）
- `lib/Acme/PrettyCure/Girl/<name>.pm` は、`Data.pm` にキャラクターを足したあと
  `perl -Ilib author/generate-girls.pl` で作る。ファイルの無いキャラクターの分だけ作り、あるファイルは
  上書きしない。個別のネタがあるキャラクターは、自分のファイルにメソッドを書き足す。
  `t/50_data.t` が、データとファイルが合っているかを確かめる
- `t/data/golden.json` は 1.0.0 の振る舞いの記録（`author/record-golden.pl`）。作り直さない

## キャラクターの画像

- 画像は配布物に含めず、`image_url`（公式サイトのキャラクター紹介の画像）から実行時に取得し、
  `~/.cache/acme-prettycure/` に保存する
- 公式サイトは東映アニメーション（`www.toei-anim.co.jp`）か朝日放送テレビ（`www.asahi.co.jp`）。
  東映を優先し、東映に無い（見つからない）ときは朝日放送の画像を使う。`t/50_data.t` がほかのサイトを落とす
- 公式サイトは過去の作品の画像を移すことがある（スマイルとドキドキは `/tv/precure/` から
  `/tv/smile_precure/` と `/tv/dokidoki_precure/` へ移った）。**データを更新する PR では、
  `perl -Ilib author/check-image-urls.pl` で、すべての画像がまだあるかを確かめる**（ネットワークが要る）。
  消えていたら、公式サイトで新しい場所を探して直す

## CI（GitHub Actions）

`.github/workflows/ci.yml` が、`master` への push と PR で走る。作業ブランチを push しただけでは走らない。

| ジョブ | すること | 必須 |
|---|---|---|
| `test (perl 5.44)` | 最新の安定版の Perl（`perl:5.44` のコンテナ）で `t/` | ○ |
| `test (perl devel)` | 開発版の Perl（`perl:devel`）で `t/`。落ちてもよい。`t/90_perl_features.t` の「TODO passed」に気を付ける | |
| `test (macos-latest)` / `test (windows-latest)` | actions-setup-perl の 5.44 で `t/`。Windows では、Caravan が無いので cpanm で最新の依存を入れ、`ACME_PRETTYCURE_SKIP_IMAGER=1` で `t/61_image_terminal.t` を飛ばす（ランナーの gcc は UCRT で、msvcrt の Perl と合わず、ビルドした Imager が読み込みで落ちる） | |
| `author` | `xt/`（Perl::Critic、POD、META.json） | ○ |
| `dist` | `minil dist` の tarball に開発用のファイルが入っていないか、`minil build` の生成物が古くないか、CPAN と同じ形でテストが通るか、PAUSE で MIKIHOSHI が各パッケージを索引できるか | ○ |
| `coverage` | Devel::Cover で測って Coveralls に送る | |
| `perl-version-sync` | Perl と Caravan の版が揃っているか | ○ |
| `docker` | 開発用のコンテナでテストが通るか | ○ |
| `docker-image` | 配布用のイメージ（`docker/Dockerfile`）が amd64 でビルドでき、`scripts/check-docker-image.sh` が通るか。Grype が検査し、修正版のある high 以上の脆弱性で落ちる。結果は Code scanning に送る | |
| `tagpr-subtree` | `scripts/tagpr/` が呼んでいる tagpr-scripts と一致するか | ○ |

`verify-lockfile.yml` の `Verify actions.lock` も必須。必須のチェックはブランチ保護（`RELEASE.md`）で設定する。
ジョブを足したり名前を変えたりしたら、ブランチ保護と、この表と、`RELEASE.md` を合わせて直す。

`test`（Windows を除く）、`author`、`coverage`、`docker` は、`cpanfile.snapshot` の版の依存を Caravan で入れる。
`test (windows-latest)` と `dist` は、cpanm で最新の版を入れる。依存の新しい版で動かなくなったことは、
この 2 つで見つかる。

## バージョンとリリース

リリースは tagpr で行う。メンテナの手順と、最初に一度だけ要った設定は `RELEASE.md`。

- **版を手で変えない。** 版は `lib/Acme/PrettyCure.pm` の `our $VERSION` と `META.json` にあり、
  どちらもリリース PR で tagpr が上げる（`.tagpr` の `versionFile`）。`minil release` は使わない
- **版は 3 つ組（`1.0.1`、`2.0.0`）にする。** 0.x の 3 つ組は数値にすると前の版より小さくなり、索引されない（#5）
- **利用者に見える変更の PR は、`CHANGELOG.md` の `## [Unreleased]` の下に 1 行を足す。** その節がそのまま
  リリースノートになる。互換性の無い変更は `**Breaking:**` で始める。外部の貢献者の変更には
  `(thanks <名前>)` を付ける。リンクは行の中に書く。見出しや末尾のリンクの形は
  `scripts/tagpr/README.md` の「What the CHANGELOG has to look like」
- 版の上がり方はラベルで決まる。`enhancement` の PR が入っていれば minor、それ以外は patch。
  互換性の無い変更を出すときは、リリース PR に `tagpr:major` を付ける
- **PAUSE へのアップロードは取り消せない。** PAUSE ID は `MIKIHOSHI`。認証情報は GitHub の `cpan` environment
  の secret にある。`.pause` があってもコミットしない（`.gitignore` 済み）
- **`scripts/tagpr/` を手で編集しない。** 変えるときは kan/tagpr-scripts を直し、
  `git subtree pull -S --prefix=scripts/tagpr https://github.com/kan/tagpr-scripts.git main --squash` で
  取り込む。同じ PR で `tagpr.yml`、`tagpr-label.yml`、`publish.yml` の `uses: kan/tagpr-scripts/...@<SHA>` を
  上げる。**この PR はマージコミットでマージする**（squash すると次の subtree pull が壊れる）

## 運用

- **`master` へ直接 push しない。** ブランチを切って PR で入れる。tagpr はマージされた PR から
  リリース PR を組み立てるため、直接 push した変更はリリースの流れから漏れる
- tagpr のリリース PR の CI は、実行の承認待ち（`action_required`）で止まる（`GITHUB_TOKEN` で作られた PR のため）。
  リリース PR を approve し、head の `action_required` の run を承認して、CI が通ってからマージする。
  **管理者の bypass（`gh pr merge --admin`）は使わない。** 手順は `RELEASE.md`「普段の流れ」の 3。
  リリース PR の版と CHANGELOG は、tagpr の run の中の `release-prepare.mjs` が確かめる
- **tagpr の run が赤いリリース PR はマージしない**
- コミットメッセージと PR、issue は日本語で書く（コードのコメントは英語）
- 脆弱性の報告は `SECURITY.md`
