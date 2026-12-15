# About

個人的な設定ファイルです

# 環境構築

各設定ファイルへシンボリックリンクを貼ります

```
ln -s ./Documents/dev/dotfile/gem/.gemrc .gemrc
ln -s ./Documents/dev/dotfile/git/.gitconfig .gitconfig
ln -s ./Documents/dev/dotfile/git/.gitignore .gitignore
ln -s ./Documents/dev/dotfile/screen/.screenrc .screenrc
ln -s ./Documents/dev/dotfile/vim/.vimrc .vimrc
ln -s ./Documents/dev/dotfile/zsh/.zshrc .zshrc
```

## Claude Code

`claude/user-CLAUDE.md` がローカルとクラウドセッションで共通の指示です。

- ローカル: `~/.claude/CLAUDE.md` の先頭に次の 1 行を書いて読み込みます。ローカルだけの指示はその下に書きます
  ```
  @~/Documents/dev/dotfile/claude/user-CLAUDE.md
  ```
  - `~/Documents/dev/dotfile` の作業ツリーをそのまま読むので、このチェックアウトは master のまま `git pull` で更新し、編集は worktree で行います (ブランチを切り替えたり未 commit の編集をしたりすると、ローカルの全セッションの指示が変わります)
  - 書き換えた後は、新しいセッションで指示が効いていることを確認します (CLI なら `/memory` で読み込まれたファイルを確認できます)
- クラウドセッション: 起動時に `claude/setup.sh` が master の `claude/user-CLAUDE.md` を取得して `~/.claude/CLAUDE.md` に追記します (`setup.sh` はローカルでは実行しません)

## Codex Cloud

環境の **Install script** に次を追加し、公開または再公開します。

```bash
(
  set -e
  dotfile_setup_dir="$(mktemp -d)"
  trap 'rm -rf -- "$dotfile_setup_dir"' EXIT
  git clone --quiet --depth 1 --branch master https://github.com/abeyuya/dotfile.git "$dotfile_setup_dir/dotfile"
  bash "$dotfile_setup_dir/dotfile/codex/setup.sh"
)
```

セットアップには Bash、Git、Python 3 と `github.com` へのアクセスが必要です。
[共通ルール](codex/AGENTS.md) はクラウド環境の Codex ホームに追記します。
再実行時は管理対象のブロックだけを更新します。既存の `AGENTS.override.md` が空でなければそちらに追加します。
PR スキルは [abeyuya/skills](https://github.com/abeyuya/skills) の固定コミットから、テンプレートや補助ファイルごとクラウド環境の `~/.agents/skills/` に登録します。
PR の作成・監視・レビュー委譲で使う GitHub アクセスやツールは、タスクの環境設定に従います。

環境を再公開した後、新規タスクで「読み込んだ共通ルールを要約して、`pr-template` と `run-local-review` のスキルの場所を教えて」と確認できます。
