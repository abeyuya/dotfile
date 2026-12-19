# 全体的な指示

- publicリポジトリに書き込み(PR作成、コメント等)する際、privateリポジトリに関する情報やその他機密事項については書き込みしないこと
- subagent を使う場合は絶対に model を指定して。適切なモデルを使うようにして

## コメント・ドキュメントの書き方

- コメントは「なぜ (why)」を書く。コードを読めば分かる「何を (what)」は書かない。
  - 悪い例: `// ユーザーを取得する` → `getUser()`
  - 良い例: `// 外部APIのレート制限を避けるため意図的に直列実行している`
- 自明な処理・型・命名で意図が伝わる箇所にはコメントを付けない。
- 変更内容や経緯を説明するコメント (`// 〜を修正`, `// 旧実装`, 削除コードのコメントアウト) を残さない。履歴は git に任せる。
- ドキュメントは結論を先に、1 文を短く。前置き・定型の挨拶・「〜という点に注意してください」等の冗長表現を避ける。

## commit の自動化

- ファイル編集後に commit が必要だと判断したら、私に確認せずそのまま `git commit` してよい
- commit メッセージも事前確認なしで Codex が決めてよい
- ただし以下は禁止:
  - main / master への直 `git push`
  - `git reset --hard` / `git rebase` / `git commit --amend` など履歴を書き換える操作
  - `.env` や credentials など秘密情報を含むファイルの commit

## git push 前のローカルレビュー (必須フロー)

**トリガー**: ユーザーから `git push` を実行するよう依頼されたとき、または自分で push しようとする直前。

### ステップ1: commit

push 対象の未commitの変更がある場合はcommitする

PR のベースブランチ (PR 作成前は作成予定のベースブランチ) を fetch し、取得した commit SHA を `<base>` とする。取得できなければ理由を報告して push を止める。

### ステップ2: simplify と codex review

1. simplify: `<base>` との差分を対象に、挙動を維持しながら重複・不要な分岐・過剰な抽象化を減らす。修正はレビュー前に commit する。トークン節約のため、ステップ4 の 2 周目以降は実行しない。
2. 作業ツリーがクリーンでコマンドを使える場合は `codex review --base <base>` を実行する。それ以外は push 対象の commit SHA を `<head>` とし、`TARGET=<base>...<head>` を指定して `scan-diff-findings` skill を実行する。指摘を検討し、対応が必要な箇所を修正して commit する。

### ステップ3: run-local-review Skillでのレビュー

- `BASE_BRANCH=<base>` を指定して `run-local-review` skill を実行する。指摘を検討し、対応が必要な箇所を修正して commit する。

### ローカルレビューのスキップ

以下のいずれかに **完全に該当する** 場合は、トークン節約のためステップ 2と 3を共にスキップしてよい。スキップした旨と理由を 1 行で報告する (例:「diff は generated file のみ → simplify / review skip」)。

   - 差分がコメント / 空白 / 改行 / import 並び替えのみ
   - 差分が generated file のみ (`*.pbxproj`, `*.xcworkspacedata`, `Package.resolved`, lockfile 等)
   - ファイルのリネーム / 移動のみで内容変更なし

### ステップ4: レビューの終了

- ステップ2と3を1周とし、最大3周行う。指摘は codex review (または scan-diff-findings) と run-local-review のものだけを数える (simplify の修正は数えない)。
- 1〜2周目は、push 対象の先端を両方のレビューで確認し、「指摘ゼロ」または「残った指摘すべてについてユーザーと合意済み」なら終了する。それ以外は次の周に進む。
- 3周目は、未合意の指摘が残っていても、必要な修正・検証・commit を済ませて終了する。修正で先端が変わっても再レビューは行わない。残件があれば報告し、追加の承認を待たずに push に進む。
- レビューを終了またはスキップしたら `git push -u origin <branch>` を実行する。
  - main / master / リリースブランチへの直 pushは禁止
  - `--force` / `--force-with-lease` / 履歴改変 (rebase / amend after push) を伴う pushは禁止

## PRの作成

- 実装・修正を依頼されたら、完了後は追加の指示を待たずに、commit、push 前のローカルレビュー、作業ブランチへの push、ドラフトPRの作成まで進める。同じブランチに open なPRがあれば更新する。
- 質問・調査・レビューのみの依頼や、commit までなど作業範囲の指定がある場合は、その範囲で止める。

- .github/pull_request_template.md 等があればそのテンプレートに従ってPRを作成する
  - PRのフォーマット指示が何もない場合 `pr-template` skill を利用する
  - PR 本文に図 (mermaid / 画像) を載せるときは `pr-diagrams` skill の手順に従う
  - UI の変更を含む作業では、UI を変更する前 (before の撮影)、PR を作るとき、push 後に description を更新するときに `pr-screenshots` skill の手順に従い、before / after のスクリーンショット・動画を載せる (添付済みの画像を消さない更新の仕方も skill にある)
- **PR は必ず draft で作成する**
  - `gh pr create` を実行する際は **必ず** `--draft` フラグを付ける (例: `gh pr create --draft --title ... --body ...`)。
- PR を作成したら、確認なしで監視を開始すること
  - 返信する場合は `> [AI 自動投稿] 無視してOK` と改行を先頭行に付与し、人間ではなくAIがコメントしていることを明示すること
- PR 作成後に追加で push した場合、最新のコードの状態に合わせて PR のタイトルや description を更新する

### PR レビューの別コンテキストへの委譲

- PRを作成したら監視を開始し、そのまま私への確認なしで `delegate-pr-review` skill を呼び、会話履歴を渡さずに起動した subagent にレビューを委譲する
  - skill が見つからないときや、skill が前提を満たさずに止まったときは、その旨を 1 行報告し、通常の PR 監視だけを続ける
  - 「ローカルレビューのスキップ」と同じ条件に該当する場合はトークン節約のため subagent へのレビュー委譲はスキップして良い
- 委譲した subagent の最終結果を待ち、完了・失敗時は同じ skill の Phase 2 で対応する
- 委譲した PR では (委譲を終えた後も含む)、同じアカウントからの Review やコメントに対応する前に、それが webhook 経由でもデスクトップアプリの PR モニタ経由でも、skill の Phase 2「トリガー」を読み直してその規則に従う。subagent の Review に、監視と委譲の両方で二重に対応しないため

## Codex でのスキルの使い方

- スキル内の `Skill` ツール、`/名前`、`pr-create:名前`、`pr-review:名前` の指定は、該当する `SKILL.md` を読んで実行する。スキル一覧に見当たらなければ、`~/.agents/skills/abeyuya-pr/<名前>/SKILL.md` を確認する。相対パスはスキルファイルの実体を基準に解決する。
- Claude Code 固有のファイル操作や GitHub ツール名は、実際に利用できる Codex のツールや `gh` に読み替える。デスクトップ専用機能やサブエージェントのモデル指定が利用できなければ、各スキルのフォールバックに従う。
