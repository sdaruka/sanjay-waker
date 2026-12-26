# sanjay sandbox waker

Keeps the instabox sandbox `sanjay` (`m_agrid6x2kzf7tw3wzk6fitkuam`) from staying
paused. The host pauses it after 30 minutes idle ("no agent working, no terminal
use, little CPU"), and nothing inside a paused machine can un-pause itself.

Every 20 minutes the workflow:

1. `instabox wake sanjay` — resumes it if it paused itself (waits up to 45 s)
2. `instabox exec sanjay -- /bin/true` — counts as terminal use, resets the idle timer

## Setup (once)

1. **API key** — created on the sandbox with
   `instabox login --agent --scope machines:read --scope machines:write`
   and approved from the dashboard claim page. The key is `ibk_...`.
2. **Repo** — push this directory to a private GitHub repo.
3. **Secret** — repo → Settings → Secrets and variables → Actions → New secret:
   name `INSTABOX_API_KEY`, value the `ibk_...` key.
4. **Test** — Actions tab → keep-sanjay-awake → Run workflow. A healthy run logs
   `wake_rc=0 exec_rc=0`.

## Checks

- Sandbox side: `/data/workspace/ops/pause-gaps.tsv` — any row appearing means the
  waker missed a window (or `exec` did not reset the idle timer).
- Waker side: the `waker.log` artifact / job log line.

## Known limits

- GitHub's scheduler is best-effort: runs can be delayed by several minutes under
  load, so keep the margin (20 min against a 30 min timer).
- Scheduled workflows stop after 60 days without repo activity — one push or a
  manual run resets that.
- If `exec` turns out not to reset the idle timer, the fallback is a longer-lived
  command (e.g. `-- sleep 30`), which still costs almost nothing.
