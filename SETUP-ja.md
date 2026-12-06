# pstack Orca bot セットアップ

[poteto](https://x.com/poteto) のエンジニアリング用スキル集 [pstack](https://github.com/cursor/plugins/tree/main/pstack) を、`poteto mode` という名前の Orca bot ひとつで動かします。bot は pstack の `poteto-mode` で依頼を処理し、high・med・low の 3 段階で Orca worker を起動します。各段階で Claude、Codex、Gemini のどれでも使えます。

[English](./SETUP.md) · [中文](./SETUP-zh.md)

## セットアップ

1. Orca で `poteto mode` という名前の bot を作ります。エージェントは Claude を選びます。
2. bot にこう伝えます：`Follow https://github.com/kiruto/pstack-orca-bot-setup/blob/master/SETUP.md to initialize.`
3. bot の質問に答えます。pstack をインストールする前と、あなたの既存のものを変更する前には必ず確認されます。

セッションごとに最初に `/poteto-mode` を実行してください。実行するまで bot はすべての指示を断ります。

あとで pstack を更新するときは、bot に更新を頼んでください。bot は自分のフォルダにある更新用ファイルに従います。

## できること

- **bot はひとつ、`poteto mode`。** pstack は bot 自身のフォルダに入ります。Claude Code、Codex、Gemini には何もインストールしません。
- **worker は 3 段階。** セットアップ中に bot が low・med・high の各段階をどう設定するか聞きます。選択肢 1 は pstack の `setup-pstack` がその段階に出す既定、2 と 3 は同じ推論の強さの Gemini `gemini-4-neon` と Codex `gpt-6.2-sol`、4 は Orca が検出したモデルから自分で選びます。bot は `orca orchestration worker-start` で段階の設定どおりに worker を起動します。

- **モデル設定ファイルが 3 つ。** `pstack/models-high.yaml`、`models-med.yaml`、`models-low.yaml` に、その予算で `/setup-pstack` が選ぶモデルと、書いたときの pstack のバージョンを記録します。

---

## bot への指示

bot が実際に従うのは英語版 [SETUP.md](./SETUP.md) の「Instructions for the bot」です。以下は bot が何をするかの要約です。ファイルに書く内容は英語のままにし、bot はあなたの言語で返事をします。`<home>` は bot のホームフォルダです。

### ステップ 1：更新用ファイルを書く

bot は英語版の全文どおりに、自分のホームに 3 つのファイルを書きます。SOUL.md はこれらのローカルファイルだけを参照し、外部リソースは参照しません：

- `pstack/install-pstack.sh`：pstack のインストール・更新スクリプト。cursor/plugins の `harness/pstack/claude-code` だけを clone し、衝突を確認（`skills/` に pstack と同名で前回入れていないフォルダがあれば何も変えずに終了コード 2）、前回の pstack スキルを消して新しいスキルを `skills/` に、`docs/` と `agents/` をホームにコピーし、`pstack/source.yaml`（バージョン、commit、スキル一覧）を書いて主要ファイルを確認します。
- `pstack/UPDATE-SKILLS.md`：更新手順。ローカルと最新の pstack のバージョンを比べ、インストールしてよいか聞き、許可があればスクリプトを実行し、終了コードに応じて対応し、成功したら UPDATE-YAML.md に進みます。
- `pstack/UPDATE-YAML.md`：`setup-pstack/SKILL.md` に従い、large・medium・small の予算で `pstack/models-high.yaml`、`models-med.yaml`、`models-low.yaml` を書きます。書く前に low・med・high の順に 3 問聞きます：「この段階をどう設定しますか？」4 つの選択肢はすべて既定から作ります：1. 既定。setup-pstack が `feature, refactoring` に出すモデルと強さ（Claude）。2. Gemini `gemini-4-neon`、同じ強さ。3. Codex `gpt-6.2-sol`、同じ強さ。既定が `xhigh` なら `max`。4. 自分で選ぶ。`orca agent models` で検出したモデルを既定の強さで並べます（なければそれ以下の最大）。検出されない Gemini・Codex の選択肢は出しません。既存の yaml があれば、今の設定に合う選択肢に `(current)` を付けます。Claude 以外を選んだ段階は roles をすべて `inherit-parent` にします。pstack は Claude Code 版しかないためです。各ファイルに `pstack_version`、`pstack_commit`、`setup_pstack_defaults` と `orca_worker` を入れます。`~/.claude/rules/pstack-models.md` は書きません。

### ステップ 2：pstack のインストール（質問あり）

bot は `pstack/UPDATE-SKILLS.md` に従います。インストール前に必ず確認します。

### ステップ 3：モデル設定ファイルを書く

3 つの yaml がそろっていなければ、bot は `pstack/UPDATE-YAML.md` に従って書きます。

### ステップ 4：worker スキルを書く

bot は `<home>/skills/poteto-worker/SKILL.md` を書きます：既定は `poteto-mode`・high 段階。エージェントとモデルはその段階の yaml の `orca_worker` から取る。worker 起動前に yaml を確認し、合わなければ UPDATE-YAML.md で書き直す。spec の 1 行目は必ず `worker.md` を読む指示。`orca orchestration worker-start --agent ... --model ... --effort ...` で起動し、モデルが拒否されたら CLI の既定モデルで起動し直して伝える。

### ステップ 5：試運転（質問あり）

了承すると、bot は low・med・high の各段階で読み取り専用 worker を 1 つずつ起動し、各 worker が先に `worker.md` とスキルを読んだことを確かめます。

### ステップ 6：SOUL.md を置き換える（最後のステップ）

bot はこのリポジトリの [`SOUL.md`](./SOUL.md) をダウンロードし、先に読んで `# poteto mode` で始まることを確かめてから、bot 作成時の `SOUL.md` を置き換えます。この SOUL.md が決めるのは 4 つだけです：各セッションはあなたが `/poteto-mode` を実行して有効にする。それまではすべての指示を断り、`Run /poteto-mode first.` とだけ返す。worker は必ず `/poteto-worker` スキルで起動する。pstack の更新を頼まれたら `pstack/UPDATE-SKILLS.md` に従う。worker 起動前に yaml が合わなければ `pstack/UPDATE-YAML.md` で書き直す。

## 既知の事項

- Gemini の worker は Antigravity で動き、`orca orchestration` などのシェルコマンドで許可を求めることがあります。
- Gemini と Codex の選択肢は `orca agent models` で検出されたときだけ出ます。それを選んだ段階では、worker の subagent は worker 自身のモデル（`inherit-parent`）を使います。

## クレジット

pstack は [poteto](https://x.com/poteto) が作り、MIT ライセンスで [cursor/plugins](https://github.com/cursor/plugins/tree/main/pstack) に公開しています。このリポジトリは [Orca](https://github.com/stablyai/orca) につなぐ部分だけです。
