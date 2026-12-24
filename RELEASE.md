# リリース手順

リリースは tagpr で行う。手元で `minil release` は実行しない（版を上げてタグを打つのは tagpr の役目）。
仕組みの詳細と、落ちたときの扱いは `scripts/tagpr/README.md` の「The tagpr workflow」と
「The CPAN publish workflow」にある。

## 普段の流れ

1. 変更は PR で入れる。利用者に見える変更の PR は、`CHANGELOG.md` の `## [Unreleased]` の下に
   1 行を足す。その節がそのままリリースノートになる
2. `master` へマージされるたびに、`tagpr.yml` がリリース PR（ブランチ `tagpr-from-v<前の版>`）を
   作り直す。リリース PR は `lib/Acme/PrettyCure.pm` の `$VERSION` と `META.json` の版を上げ、
   `## [Unreleased]` をその版の節に変える
3. 出したくなったら、リリース PR の中身（版と CHANGELOG の節）を確かめてマージする
   - **tagpr の run が赤いリリース PR はマージしない**（落ちた run はリリース PR を draft にする）
   - リリース PR の CI（`ci.yml`、`Verify Lockfile`）は、run は作られるが実行の承認待ち
     （`action_required`）で止まる。tagpr が `GITHUB_TOKEN` で作る PR だから。そのままでは必須の
     チェックが揃わず、ruleset の「作成者に紐付かない変更には approve が要る」設定もあって、
     マージは BLOCKED になる。次の 2 つをしてから、CI が通るのを待ってマージする。管理者の
     bypass（`gh pr merge --admin`）は使わない
     - リリース PR を approve する（`gh pr review <番号> --approve`）
     - リリース PR の head の `action_required` の run を承認する。PR の Checks の「Approve and run」か、
       `gh api -X POST repos/{owner}/{repo}/actions/runs/<run ID>/approve` で行う
   - 版と CHANGELOG の検査は、tagpr の run の中の `release-prepare.mjs` が行う
   - 版の上がり方はラベルで決まる。`enhancement` の PR が入っていれば minor、それ以外は patch。
     変えたいときはリリース PR に `tagpr:minor` / `tagpr:major` を付ける。`tagpr-label.yml` が
     リリース PR を draft にして作り直し、ready に戻す。ready に戻るのを待ってからマージする
4. マージすると、tagpr がタグ（`vX.Y.Z`）を打ち、`publish.yml` が起動する。`publish.yml` は
   テストして tarball を作り、attestation を付けて PAUSE へアップロードしてから、tarball を添付した
   GitHub Release を作る。続けて、Docker の
   イメージ（`docker/Dockerfile`）を amd64 と arm64 のランナーでタグのソースからビルドし、
   `ghcr.io/kan/p5-acme-prettycure` へ `<版>` と `latest` で push する
   - イメージは `publish.yml` の `image` ジョブが `image.yml` を呼んで作る。イメージのジョブだけが
     落ちたときは、CPAN の版はもう出ているので、原因を直してから publish.yml の run の失敗した
     ジョブを再実行する。版は上げない。**publish.yml を新しく走らせ直さない**（PAUSE へもう一度
     アップロードしようとする）。イメージだけを作り直すときは `image.yml` を手で起動する
     （`gh workflow run image.yml -f tag=vX.Y.Z`。tag を省くといちばん新しいタグ）
   - `latest` は、push するときにいちばん新しいタグであるときだけ動く。古い版を作り直しても
     `latest` は戻らない
   - 公開したイメージは `image-scan.yml` が週 1 で Grype にかけ、見つかったものを Code scanning に
     出す。Alpine のパッケージに修正版のある脆弱性があれば、検査の前に `image.yml` が `latest` と
     同じ版のタグからイメージを作り直し、その数が減ったときだけ push する（`<版>` と `latest` の
     指すイメージは変わる）。減らないとき（修正がそのタグの Alpine の版にまだ無い）は push せずに
     run が赤くなるので、`docker/Dockerfile` の Alpine を上げたリリースを出して取り込む。Perl 本体と
     CPAN のモジュールの脆弱性は数えない。作り直しでは直らないので、Perl の版を上げるか、リリース
     を出して取り込む
5. PAUSE から届く索引のメールを確かめる

**PAUSE へのアップロードは取り消せない。** 同じファイル名は二度と受け付けられないので、壊れた版を
出したら版を上げて出し直す。

## 最初に一度だけ要る設定

- tagpr が数え始めるタグとして、`v0.1.3` を 0789dce（今の `0.1.3` のタグと同じコミット）に
  annotated で打って push する。`.tagpr` が `master` に入る前に済ませる。無いと tagpr は前の版を
  0.0.0 と見て、版のファイルを書き換えられない

  ```bash
  git tag -a -m "Release v0.1.3" v0.1.3 0789dce
  git push origin v0.1.3
  ```

- Settings → Actions → General の「Allow GitHub Actions to create and approve pull requests」を
  有効にする（無いと最初の tagpr の run が 403 で落ちる）
- Settings → Environments に `cpan` を作り、secret `PAUSE_TOKEN`（PAUSE の API token。今までの版は
  `MIKIHOSHI` で上げているので、その ID で作る）を置く。期限は最長 180 日。作り方と、期限が切れたときの
  直し方は `scripts/tagpr/README.md` の「The CPAN publish workflow」にある。`PAUSE_TOKEN` が無い間は、
  `PAUSE_USER` と `PAUSE_PASSWORD` で送られる。「Deployment branches and tags」で、タグ `v*` だけに絞る
- ブランチ保護を設定する（下の「ブランチ保護」）

## Coveralls

カバレッジは `ci.yml` の `coverage` ジョブが Coveralls に送る。このリポジトリは coveralls.io で有効に
してある（無効になると送るところで落ちる）。トークンは `GITHUB_TOKEN` を使うので、secret を置く必要はない。

## ブランチ保護

Settings → Rules → Rulesets で、`master`（Default branch）に次の ruleset を作る。

- Restrict deletions、Block force pushes
- Require a pull request before merging（`master` へ直接 push させない。tagpr はマージされた PR から
  リリース PR を組み立てるので、直接 push した変更はリリースの流れから漏れる）
  - Allowed merge methods に **Merge** を含める。`scripts/tagpr/` を `git subtree pull` で上げる PR は
    マージコミットでマージする（squash すると次の subtree pull が壊れる）
- Require status checks to pass: `test (perl 5.44)`、`author`、`dist`、`tagpr-subtree`、
  `perl-version-sync`、`docker`、`Verify actions.lock`
  - `test (perl devel)` は必須にしない（開発版の Perl で落ちてもよいジョブ）
  - `test (macos-latest)`、`test (windows-latest)`、`coverage` も必須にしない。actions-setup-perl の
    Perl のダウンロードや Coveralls の都合で落ちることがあるため。落ちていたら、原因を見て判断する
- Bypass list に Repository admin を「For pull requests only」で入れる。リリースでは使わない
  （リリース PR は approve と CI の承認で通常どおりマージできる。上の「普段の流れ」の 3）。
  CI の不調などで必須のチェックがどうしても揃わないときのための逃げ道

## 1.0.0 について

tagpr での最初のリリースは 1.0.0 にする（#5）。0.x の 3 つ組の版は、数値にすると小さくなり
（0.1.3 は 0.001003）、前に出した 0.1 や 0.08 より古い版として扱われる。最初のリリース PR に
`tagpr:major` を付ける。
