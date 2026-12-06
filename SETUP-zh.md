# pstack Orca bot 設定

把 [poteto](https://x.com/poteto) 的工程技能組 [pstack](https://github.com/cursor/plugins/tree/main/pstack) 變成一個叫 `poteto mode` 的 Orca bot。bot 用 pstack 的 `poteto-mode` 處理你的需求，並以 high、med、low 三個層級開 Orca worker，每層都可以跑 Claude、Codex 或 Gemini。

[English](./SETUP.md) · [日本語](./SETUP-ja.md)

## 設定

1. 在 Orca 建立一個名為 `poteto mode` 的 bot，agent 選 Claude。
2. 對它說：`Follow https://github.com/kiruto/pstack-orca-bot-setup/blob/master/SETUP.md to initialize.`
3. 回答它的提問。安裝 pstack 之前、以及要改動你原有的東西之前，它都會先問你。

每個 session 先執行 `/poteto-mode`，沒執行前 bot 會拒絕一切指令。

之後要更新 pstack，直接叫 bot 更新。它會照自己資料夾裡的更新檔案做。

## 你會得到

- **一個 bot：`poteto mode`。** pstack 裝在 bot 自己的資料夾裡，不會裝進 Claude Code、Codex 或 Gemini。
- **三個 worker 層級。** 初始化時 bot 會逐層問你 low、med、high 要怎麼設置。選項 1 是 pstack 的 `setup-pstack` 給該層的預設；選項 2、3 是同樣推理強度的 Gemini `gemini-4-neon` 和 Codex `gpt-6.2-sol`；選項 4 讓你從 Orca 偵測到的模型裡自己選。bot 用 `orca orchestration worker-start` 照該層的設定開 worker。

- **三個模型設定檔。** `pstack/models-high.yaml`、`models-med.yaml`、`models-low.yaml` 分別記錄 `/setup-pstack` 在該預算下會選的模型，以及寫入時對應的 pstack 版本。

---

## 給 bot 的指示

bot 實際執行的是英文版 [SETUP.md](./SETUP.md) 的「Instructions for the bot」。以下是對照摘要，讓你知道它會做什麼。寫入檔案的內容一律維持英文，bot 會用你的語言回覆你。`<home>` 是 bot 的家目錄。

### 步驟 1：寫出更新用的檔案

bot 依英文版的完整內容，在自己家目錄寫出三個檔案。SOUL.md 只指向這些本機檔案，不引用任何外部資源：

- `pstack/install-pstack.sh`：安裝和更新 pstack 的腳本。只 clone cursor/plugins 的 `harness/pstack/claude-code`，檢查衝突（`skills/` 裡有和 pstack 同名、但不是上次裝的資料夾就什麼都不改、結束碼 2），刪掉上次的 pstack 技能，複製新的技能到 `skills/`，`docs/`、`agents/` 放到家目錄，寫 `pstack/source.yaml`（版本、commit、技能清單），最後檢查關鍵檔案。
- `pstack/UPDATE-SKILLS.md`：更新步驟。先比對本機和最新的 pstack 版本，問你要不要裝，同意才跑腳本，依結束碼處理，成功後接著跑 UPDATE-YAML.md。
- `pstack/UPDATE-YAML.md`：照 `setup-pstack/SKILL.md` 用 large、medium、small 三種預算寫出 `pstack/models-high.yaml`、`models-med.yaml`、`models-low.yaml`。寫之前依序問 low、med、high 三題：「這一層要怎麼設置？」四個選項都從預設推出：1. 預設，setup-pstack 給 `feature, refactoring` 的模型和強度（Claude）；2. Gemini `gemini-4-neon`，同強度；3. Codex `gpt-6.2-sol`，同強度，預設是 `xhigh` 時用 `max`；4. 自己選，列出 `orca agent models` 偵測到的模型，配上預設的強度（沒有就退到不超過的最高強度）。偵測不到的 Gemini 或 Codex 選項不列出。已有 yaml 時，符合現有設定的選項標 `(current)`。選了非 Claude 的層，roles 全寫 `inherit-parent`，因為 pstack 只有 Claude Code 版。每個檔帶 `pstack_version`、`pstack_commit`、`setup_pstack_defaults` 和 `orca_worker`。不會寫 `~/.claude/rules/pstack-models.md`。

### 步驟 2：安裝 pstack（會問你）

bot 照 `pstack/UPDATE-SKILLS.md` 做，裝之前一定先問你。

### 步驟 3：寫模型設定檔

三個 yaml 還沒齊的話，bot 照 `pstack/UPDATE-YAML.md` 寫。

### 步驟 4：寫 worker 技能

bot 寫 `<home>/skills/poteto-worker/SKILL.md`：預設跑 `poteto-mode`、high 層，agent 和模型取自該層 yaml 的 `orca_worker`；開 worker 前檢查 yaml，不符就照 UPDATE-YAML.md 重寫；spec 第一行固定讀 `worker.md`；用 `orca orchestration worker-start --agent ... --model ... --effort ...` 啟動，模型不被接受就改用 CLI 預設模型並告訴你。

### 步驟 5：試跑（會問你）

同意的話，bot 在 low、med、high 三層各開一個唯讀 worker，確認每個 worker 都先讀了 `worker.md` 和技能檔。

### 步驟 6：替換 SOUL.md（最後一步）

bot 下載本 repo 的 [`SOUL.md`](./SOUL.md)，先讀過、確認開頭是 `# poteto mode`，再替換你建立 bot 時產生的 `SOUL.md`。這份 SOUL.md 只規定四件事：每個 session 必須由你先執行 `/poteto-mode` 開啟，在那之前拒絕一切指令，只回 `Run /poteto-mode first.`；開 worker 一律用 `/poteto-worker` skill；你要求更新 pstack 時照 `pstack/UPDATE-SKILLS.md` 做；開 worker 前 yaml 不符就照 `pstack/UPDATE-YAML.md` 重寫。

## 已知狀況

- Gemini worker 跑在 Antigravity，執行 `orca orchestration` 這類 shell 指令時可能要你按允許。
- Gemini 和 Codex 選項只在 `orca agent models` 偵測到時列出；選了它們的層，worker 的 subagent 用 worker 自己的模型（`inherit-parent`）。

## 致謝

pstack 由 [poteto](https://x.com/poteto) 開發，以 MIT 授權發布於 [cursor/plugins](https://github.com/cursor/plugins/tree/main/pstack)。本 repo 只負責把它接上 [Orca](https://github.com/stablyai/orca)。
