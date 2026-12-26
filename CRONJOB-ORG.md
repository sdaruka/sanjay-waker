# Reliable waker: cron-job.org → instabox API (no GitHub in the path)

GitHub Actions' `schedule` trigger does not fire for this repo (verified: zero
`schedule` events across both workflows, while `workflow_dispatch` works). So the
waker now calls the instabox API directly. One credential, no repo token.

## Verified endpoints (captured from the CLI, tested against the live API)

| call | method + path | body |
|---|---|---|
| wake (resume a self-paused sandbox) | `POST /v1/machines/<id>/wake` | `{}` |
| activity ping (resets the 30-min idle timer) | `POST /v1/machines/<id>/exec` | `{"cmd":"/bin/true"}` |
| state | `GET /v1/machines/<id>` | — |

- Base URL: `https://api.instabox.sh`
- Auth header: `X-Api-Key: ibk_...`
- Machine ID: `m_agrid6x2kzf7tw3wzk6fitkuam`
- Both POSTs returned `200` against the live machine on 2026-12-26.

## Two cron jobs (cron-job.org, free, custom headers supported)

Why two: `/wake` gets a paused sandbox running again, `/exec` is what actually
counts as terminal use for the idle timer. Neither does both.

**Job 1 — wake**
- URL: `https://api.instabox.sh/v1/machines/m_agrid6x2kzf7tw3wzk6fitkuam/wake`
- Method: `POST`
- Header: `X-Api-Key: <your ibk_ key>` (Advanced → Headers)
- Body: `{}` with `Content-Type: application/json`
- Schedule: every 10 minutes

**Job 2 — ping**
- URL: `https://api.instabox.sh/v1/machines/m_agrid6x2kzf7tw3wzk6fitkuam/exec`
- Method: `POST`
- Header: `X-Api-Key: <same key>`
- Body: `{"cmd":"/bin/true"}` with `Content-Type: application/json`
- Schedule: every 10 minutes (offset 5 min from job 1)

Expected: `200` with a machine object (wake) / `{"exitCode":0,...}` (exec).

## Where the key lives

`~/.config/instabox/credentials.json` → `apiKey` (mode 0600). It is scoped to
`machines:read machines:write` only and expires 2027-03-26. Revoke any time with
`instabox keys rm <key-id>`; a leaked one cannot touch images or billing.

## What this cannot fix

- `maxRunMinutes: 120` on the free plan — the sandbox stops every 2 hours no
  matter who pings it. `hermes-gateway.service` is a user unit with `Linger=yes`,
  so Hermes returns on boot; browser/desktop state does not.
- Only a paid plan turns the pause off (`instabox auto-suspend sanjay 0`).
