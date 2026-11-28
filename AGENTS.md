# AGENTS.md

Acme::PrettyCure の開発の手引き。人にも、自動で PR を出すエージェント（Claude）にも向けて書いている。

## このモジュールについて

- コンセプトは「最新の Perl の機能を、無駄に惜しげもなく使う」。対応するのは**最新の安定版の Perl だけ**（今は 5.44）
- クラスは Perl 本体の `feature 'class'` で書く。Moo などのオブジェクト指向のモジュールは使わない
- キャラクターとシリーズの情報は `lib/Acme/PrettyCure/Data.pm` にデータとして持つ。キャラクターごとの
  クラス（`lib/Acme/PrettyCure/Girl/*.pm`）は、そのデータを読む 1 行のクラス

## テスト

手元の Perl が 5.44 でなければ、`docker-compose.yml` のコンテナで実行する。イメージは repo の
`Dockerfile`（公式の `perl:5.44` に cpm を足したもの）からビルドされる。

```sh
docker compose run --rm perl cpm install --with-test --with-configure --with-develop  # 依存を入れる（下のボリューム）
docker compose run --rm perl prove -lr t      # 全テスト
docker compose run --rm perl prove -l xt      # author tests（Perl::Critic）
docker compose run --rm perl minil build      # 生成物の作り直し（下の「生成物」）
```

- コンテナはホストのユーザー（既定は uid / gid 1000）で動くので、書き出したファイルは root の所有に
  ならない。ホストの uid / gid が 1000 でなければ、repo 直下の `.env`（`.gitignore` 済み。compose が
  自動で読む）に `HOST_UID=<uid>` と `HOST_GID=<gid>` を書き、`docker compose build` からやり直す。
  ボリュームの所有者は作ったときの uid のまま変わらないので、作った後なら `docker compose down -v` で
  消してから入れ直す
- 依存は名前付きボリューム `perl-local-5.44` に入る（repo の `local/` ではない）
- コンテナの `HOME` は同じボリュームの中の `/app/local/.home`。`cpm install` が失敗したら、
  `docker compose run --rm perl cat /app/local/.home/.perl-cpm/build.log` でログを読む
- CI（`.github/workflows/ci.yml`）の `docker` ジョブが、このコンテナでテストが通ることを確かめている

### Perl の版を上げる

新しい安定版の Perl が出たら（例年、夏）、次をすべて同じ PR で上げる。`scripts/check-perl-version.pl`
が、どれかが `Dockerfile` とずれていると落とす（CI の `perl-version-sync` ジョブ）。

- `Dockerfile` の `FROM perl:<版>`（Dependabot が PR を出すのはここだけ）
- `docker-compose.yml` のボリューム名 `perl-local-<版>`（別の版でビルドした XS モジュールは読み込めない）
- `.github/workflows/ci.yml` の `perl: '<版>'` と `image: perl:<版>`
- `.github/workflows/publish.yml` の `perl-version`
- `cpanfile` の `requires 'perl' => '5.0<版>'`
- `lib/Acme/PrettyCure.pm` の POD の REQUIREMENTS（「今は Perl <版>」）。`README.md` は `minil build` で作り直す

前のボリュームは `docker volume rm p5-acme-prettycure_perl-local-<前の版>` で消す。

## 生成物

- `README.md`、`META.json`、`Build.PL` は Minilla が作る。直接編集せず、元（POD、`cpanfile`、
  `minil.toml`）を直して `minil build` する
- `lib/Acme/PrettyCure/Girl/<name>.pm` は、`Data.pm` にキャラクターを足したあと
  `perl -Ilib author/generate-girls.pl` で作る。ファイルの無いキャラクターの分だけ作り、あるファイルは
  上書きしない。個別のネタがあるキャラクターは、自分のファイルにメソッドを書き足す。
  `t/50_data.t` が、データとファイルが合っているかを確かめる
- `t/data/golden.json` は 1.0.0 の振る舞いの記録（`author/record-golden.pl`）。作り直さない

## キャラクターの画像

- 画像は配布物に含めず、`image_url`（公式サイトのキャラクター紹介の画像）から実行時に取得し、
  `~/.cache/acme-prettycure/` に保存する
- 公式サイトは過去の作品の画像を移すことがある（スマイルとドキドキは `/tv/precure/` から
  `/tv/smile_precure/` と `/tv/dokidoki_precure/` へ移った）。**データを更新する PR では、
  `perl -Ilib author/check-image-urls.pl` で、すべての画像がまだあるかを確かめる**（ネットワークが要る）。
  消えていたら、公式サイトで新しい場所を探して直す
- テストはネットワークに出ない（HTTP はモック）

## 変更とリリース

- `master` へ直接 push しない。ブランチを切って PR で入れる
- 利用者に見える変更の PR は、`CHANGELOG.md` の `## [Unreleased]` の下に 1 行を足す
- リリースは tagpr で行う。手順は `RELEASE.md`
