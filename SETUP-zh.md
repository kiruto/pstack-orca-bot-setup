# pstack Orca bot 設定

把 [poteto](https://x.com/poteto) 的工程技能組 [pstack](https://github.com/cursor/plugins/tree/main/pstack) 變成一個叫 `poteto mode` 的 Orca bot。bot 用 pstack 的 `poteto-mode` 處理你的需求，並以 high、med、low 三個層級開 Orca worker，每層都可以跑 Claude、Codex 或 Gemini。

[English](./SETUP.md) · [日本語](./SETUP-ja.md)

## 設定

1. 在 Orca 建立一個名為 `poteto mode` 的 bot，agent 選 Claude。
2. 對它說：`Follow https://github.com/kiruto/pstack-orca-bot-setup/blob/master/SETUP.md to initialize.`
3. 回答它的提問。安裝 pstack 之前、以及要改動你原有的東西之前，它都會先問你。

之後要更新，對它說 `Follow SETUP.md again`。每一步都可以安全重跑。

## 你會得到

- **一個 bot：`poteto mode`。** pstack 裝在 bot 自己的資料夾裡，不會裝進 Claude Code、Codex 或 Gemini。
- **三個 worker 層級。** bot 用 `orca orchestration worker-start` 開 worker，並套用該層的模型和推理強度：

  | 層級 | setup-pstack 預算 | Claude | Codex | Gemini |
  |---|---|---|---|---|
  | high | `large` | `opus` xhigh | `gpt-6.2-sol` max | `gemini-4-neon` xhigh |
  | med | `medium` | `opus` high | `gpt-6.2-sol` high | `gemini-4-neon` high |
  | low | `small` | `opus` medium | `gpt-6.2-sol` medium | `gemini-4-neon` medium |

- **三個模型設定檔。** `pstack/models-high.yaml`、`models-med.yaml`、`models-low.yaml` 分別記錄 `/setup-pstack` 在該預算下會選的模型，以及寫入時對應的 pstack 版本。

---

## 給 bot 的指示

bot 實際執行的是英文版 [SETUP.md](./SETUP.md) 的「Instructions for the bot」。以下是對照摘要，讓你知道它會做什麼。寫入檔案的內容一律維持英文，bot 會用你的語言回覆你。`<home>` 是 bot 的家目錄。

### 步驟 1：安裝 pstack（會問你）

全部指令都在 bot 家目錄執行，完整指令見英文版 Step 1。

1. **檢查**：讀 `pstack/source.yaml` 的 `pstack_version`，再用 `curl` 取 cursor/plugins 上 `harness/pstack/claude-code/plugin.json` 的最新版本，印出 `installed=... latest=...`。沒裝或版本不同才往下走。
2. **問你**：告訴你目前狀況，問「要把 pstack <版本> 裝進我的資料夾嗎？」，你不同意就停。
3. **下載並先讀過安裝腳本**：[`scripts/install-pstack.sh`](./scripts/install-pstack.sh)。腳本做的事：
   - 確認目前資料夾有 `SOUL.md`（確認在 bot 家目錄）
   - 只 clone cursor/plugins 的 `harness/pstack/claude-code`
   - 檢查衝突：`skills/` 裡有和 pstack 同名、但不是上次裝的資料夾，就什麼都不改、結束碼 2
   - 刪掉上次裝的 pstack 技能，複製新的技能到 `skills/`，`docs/`、`agents/` 放到家目錄
   - 寫 `pstack/source.yaml`（版本、commit、技能清單），檢查關鍵檔案都在
4. **執行並看結束碼**：0 成功；1 不在家目錄；2 有衝突，問你要不要把衝突的資料夾移到 `backup-<日期>/` 再重跑；3 有檔案缺漏，回報後停止。

### 步驟 2：寫三個模型設定檔

bot 照 `setup-pstack/SKILL.md` 和 Claude Code 對照文件，用 large、medium、small 三種預算各跑一次，寫成 `<home>/pstack/models-<層級>.yaml`。不會寫 `~/.claude/rules/pstack-models.md`。每個檔都帶 `pstack_version`、`pstack_commit`、`setup_pstack_defaults` 三個版本欄位，以及 `orca_workers`（該層在 Claude、Codex、Gemini 上用的 agent、模型、推理強度）。

### 步驟 3：寫 worker 技能

bot 寫 `<home>/skills/poteto-worker/SKILL.md`，規定怎麼開 worker：

- 預設跑 `poteto-mode`，你點名其他技能就用那個；預設 high 層、預設 Claude，你可以指定 med、low，或 Codex、Gemini。
- 開 worker 前檢查該層 yaml 的版本，對不上或不符合 setup-pstack 的規則就先重寫。
- spec 第一行固定是 `Read <home>/skills/poteto-mode/worker.md before anything else.`，接著給 pstack 路徑、要跑的技能、該層 yaml 的路徑。pstack 的子代理（`poteto-agent`、`comment-sicko`）改成一般子代理，開頭先讀 `<home>/agents/<名稱>.md`。
- 用 `orca orchestration worker-start --agent ... --model ... --effort ...` 啟動。worker 的 CLI 不認得某個模型時，改用該 CLI 的預設模型重開，並告訴你哪個模型被拒絕。

### 步驟 4：寫 SOUL.md

重點：pstack 裝在 bot 家目錄；每次對話開始和開 worker 前都檢查 pstack 是否安裝、是否過期，更新前先問你；模型以 `setup-pstack/SKILL.md` 為準，yaml 不符就重寫；所有程式工作交給 worker；pstack 用法問題由 bot 讀 `poteto-help` 自己回答。永不：自己改專案程式碼、未經同意安裝或更新 pstack、寫 `~/.claude/rules/pstack-models.md`、沒有證據就說完成。

### 步驟 5：試跑（會問你）

同意的話，bot 用 low 層在 Claude、Codex、Gemini 各開一個唯讀 worker，跑 `how` 技能解釋你指定的一個檔案，確認每個 worker 都先讀了 `worker.md` 和技能檔。

### 步驟 6：完成

bot 告訴你 pstack 版本和 commit、三個 yaml 檔、已寫好的 `SOUL.md` 和 `skills/poteto-worker/SKILL.md`，再給三個範例需求。

## 已知狀況

- Gemini worker 跑在 Antigravity，執行 `orca orchestration` 這類 shell 指令時可能要你按允許。
- 你的 Codex CLI 不認得 `gpt-6.2-sol` 時，worker 會改用 Codex 的預設模型。

## 致謝

pstack 由 [poteto](https://x.com/poteto) 開發，以 MIT 授權發布於 [cursor/plugins](https://github.com/cursor/plugins/tree/main/pstack)。本 repo 只負責把它接上 [Orca](https://github.com/stablyai/orca)。
