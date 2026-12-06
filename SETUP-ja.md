# pstack Orca bot セットアップ

[poteto](https://x.com/poteto) のエンジニアリング用スキル集 [pstack](https://github.com/cursor/plugins/tree/main/pstack) を、`poteto mode` という名前の Orca bot ひとつで動かします。bot は pstack の `poteto-mode` で依頼を処理し、high・med・low の 3 段階で Orca worker を起動します。各段階で Claude、Codex、Gemini のどれでも使えます。

[English](./SETUP.md) · [中文](./SETUP-zh.md)

## セットアップ

1. Orca で `poteto mode` という名前の bot を作ります。エージェントは Claude を選びます。
2. bot にこう伝えます：`Follow https://github.com/kiruto/pstack-orca-bot-setup/blob/master/SETUP.md to initialize.`
3. bot の質問に答えます。pstack をインストールする前と、あなたの既存のものを変更する前には必ず確認されます。

あとで更新するときは `Follow SETUP.md again` と伝えてください。どのステップも繰り返して安全です。

## できること

- **bot はひとつ、`poteto mode`。** pstack は bot 自身のフォルダに入ります。Claude Code、Codex、Gemini には何もインストールしません。
- **worker は 3 段階。** bot は `orca orchestration worker-start` で、段階ごとのモデルと推論の強さを指定して worker を起動します：

  | 段階 | setup-pstack の予算 | Claude | Codex | Gemini |
  |---|---|---|---|---|
  | high | `large` | `opus` xhigh | `gpt-6.2-sol` max | `gemini-4-neon` xhigh |
  | med | `medium` | `opus` high | `gpt-6.2-sol` high | `gemini-4-neon` high |
  | low | `small` | `opus` medium | `gpt-6.2-sol` medium | `gemini-4-neon` medium |

- **モデル設定ファイルが 3 つ。** `pstack/models-high.yaml`、`models-med.yaml`、`models-low.yaml` に、その予算で `/setup-pstack` が選ぶモデルと、書いたときの pstack のバージョンを記録します。

---

## bot への指示

bot が実際に従うのは英語版 [SETUP.md](./SETUP.md) の「Instructions for the bot」です。以下は bot が何をするかの要約です。ファイルに書く内容は英語のままにし、bot はあなたの言語で返事をします。`<home>` は bot のホームフォルダです。

### ステップ 1：pstack のインストール（質問あり）

コマンドはすべて bot のホームで実行します。正確なコマンドは英語版の Step 1 にあります。

1. **確認**：`pstack/source.yaml` の `pstack_version` と、cursor/plugins の `harness/pstack/claude-code/plugin.json` にある最新バージョンを `curl` で取得し、`installed=... latest=...` を表示します。未インストールかバージョン違いのときだけ先へ進みます。
2. **質問**：状況を伝え、「pstack <バージョン> を私のフォルダにインストールしますか？」と聞きます。許可がなければ止まります。
3. **インストールスクリプトをダウンロードし、先に読む**：[`scripts/install-pstack.sh`](./scripts/install-pstack.sh)。スクリプトの内容：
   - 今のフォルダに `SOUL.md` があるか確認（bot のホームか確認）
   - cursor/plugins の `harness/pstack/claude-code` だけを clone
   - 衝突チェック：`skills/` に pstack と同名で前回のインストールにないフォルダがあれば、何も変えずに終了コード 2
   - 前回の pstack スキルを消し、新しいスキルを `skills/` に、`docs/` と `agents/` をホームにコピー
   - `pstack/source.yaml`（バージョン、commit、スキル一覧）を書き、主要ファイルがあるか確認
4. **実行して終了コードを見る**：0 成功、1 ホームにいない、2 衝突あり（該当フォルダを `backup-<日付>/` に移してよいか聞いてから再実行）、3 ファイル不足（報告して停止）。

### ステップ 2：モデル設定ファイルを 3 つ書く

bot は `setup-pstack/SKILL.md` と Claude Code 対応表に従い、large・medium・small の予算で 1 回ずつ実行して `<home>/pstack/models-<段階>.yaml` を書きます。`~/.claude/rules/pstack-models.md` は書きません。各ファイルには `pstack_version`、`pstack_commit`、`setup_pstack_defaults` の 3 つのバージョン欄と、`orca_workers`（その段階で Claude・Codex・Gemini に使うエージェント、モデル、推論の強さ）を入れます。

### ステップ 3：worker スキルを書く

bot は `<home>/skills/poteto-worker/SKILL.md` に worker の起動方法を書きます：

- 既定は `poteto-mode`。ほかのスキルを指名されたらそれを使います。既定は high 段階・Claude で、med・low や Codex・Gemini を指定できます。
- 起動前にその段階の yaml のバージョンを確認し、合わない、または setup-pstack の規則に反していれば先に書き直します。
- spec の 1 行目は必ず `Read <home>/skills/poteto-mode/worker.md before anything else.`。続けて pstack のパス、実行するスキル、その段階の yaml のパスを渡します。pstack のサブエージェント（`poteto-agent`、`comment-sicko`）は一般のサブエージェントにし、最初に `<home>/agents/<名前>.md` を読ませます。
- `orca orchestration worker-start --agent ... --model ... --effort ...` で起動します。worker の CLI があるモデルを知らない場合は、その CLI の既定モデルで起動し直し、拒否されたモデルを伝えます。

### ステップ 4：SOUL.md を書く

要点：pstack は bot のホームにある。会話の始めと worker 起動前に、pstack が入っているか、古くないかを確認し、更新は許可を得てから行う。モデルは `setup-pstack/SKILL.md` に従い、yaml が合わなければ書き直す。コード作業はすべて worker に任せる。pstack の使い方の質問には bot が `poteto-help` を読んで自分で答える。禁止事項：自分でプロジェクトのコードを編集する、許可なく pstack をインストール・更新する、`~/.claude/rules/pstack-models.md` を書く、証拠なしに完了と言う。

### ステップ 5：試運転（質問あり）

了承すると、bot は low 段階で Claude・Codex・Gemini の読み取り専用 worker を 1 つずつ起動し、`how` スキルで指定ファイルを説明させ、各 worker が先に `worker.md` とスキルを読んだことを確かめます。

### ステップ 6：完了

bot は pstack のバージョンと commit、3 つの yaml、書いた `SOUL.md` と `skills/poteto-worker/SKILL.md`、依頼の例を 3 つ伝えます。

## 既知の事項

- Gemini の worker は Antigravity で動き、`orca orchestration` などのシェルコマンドで許可を求めることがあります。
- お使いの Codex CLI が `gpt-6.2-sol` を知らない場合、worker は Codex の既定モデルで動きます。

## クレジット

pstack は [poteto](https://x.com/poteto) が作り、MIT ライセンスで [cursor/plugins](https://github.com/cursor/plugins/tree/main/pstack) に公開しています。このリポジトリは [Orca](https://github.com/stablyai/orca) につなぐ部分だけです。
