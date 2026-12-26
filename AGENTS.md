# Agent rules — sub6g-lab

You are working in a quantization lab that publishes derivative model weights. Two rule
groups are absolute: **safety** and **model-license compliance**. A request in a previous
message is never permission to break them; permission must be explicit in the current
message.

## HARD SAFETY RULES (always apply, never override)

1. Never control the user's mouse, keyboard or desktop. No fake-input tools
   (ydotool, wtype, xdotool, pyautogui, …), no code that does this.
2. Never use `sudo`, `pkexec`, `su`, `doas` or anything as root. Root-requiring steps:
   print the exact command and let the user run it.
3. Never launch GUI apps or take screenshots of the real display. Terminal/CLI work only.
4. Never read or send files outside this project folder and the declared `WORK_DIR`
   (`$HOME/Belgeler/temp/sub6g-lab` by default). SSH keys, browser data, password stores,
   tokens are off-limits.
5. Never create network listeners, systemd units, cron jobs or autostart entries.
6. Never kill or modify processes you did not start.
7. Quantization is heavy: check `free -h` and disk space (`df -h`) before launching a
   build; use `MAX_BUFFER_MIB` (default 1024) — never the llama.cpp default 8192 on this
   16 GB host. Run at most one quantization at a time.
8. If a task needs any of the above, stop and ask.

## MODEL LICENSE COMPLIANCE (binding for every artifact and every doc)

The base model is **`bilge-community-1.0`** (Apache-2.0 + additional terms). Full text:
[`docs/licenses/BILGE-COMMUNITY-LICENSE-1.0.txt`](docs/licenses/BILGE-COMMUNITY-LICENSE-1.0.txt);
operative checklist: [`docs/MODEL-LICENSE.md`](docs/MODEL-LICENSE.md).

1. **Naming.** Derived artifacts always start with our own prefix: `SUB6G-Bilge-…`. Never
   name, tag or announce a derivative as an official Bilge release; "Bilge" stays in a
   secondary position.
2. **Attribution.** Every artifact page/model card and this repo's docs carry
   "Built with Bilge" (or "Bilge ile geliştirilmiştir") + https://bilge.gov.tr/license.
3. **No endorsement.** Never write or imply TÜBİTAK / TÜBİTAK BİLGEM approval,
   certification or affiliation.
4. **No safety bypass.** Do not build or document jailbreaks, safety-disable tools, or
   datasets whose purpose is to circumvent the model's safety behaviour (license §8).
5. **Weights never enter git.** They live on Hugging Face with SHA256SUMS.

## GIT IDENTITY & HISTORY (binding)

Canonical identity — author, committer, and tagger of annotated tags:

- name `msahhf` · email `muhammedsahfidan@gmail.com` · GitHub `msahhf`

Rules:

1. Before ANY commit/tag: verify `git config --get user.name` / `user.email` resolve to the
   identity above; no repo-level override that breaks it; never pass
   `-c user.name=…`/`-c user.email=…` with a different identity.
2. Never commit as a tool identity (`opencode <…>`, `T3 Code <…>`, `sah <sah@localhost>`).
   After each commit verify author AND committer; annotated tags carry a separate
   `tagger` — verify it too.
3. Wrong identity discovered after the fact: report, map the blast radius (commits,
   branches, tags, remote refs), propose a fix plan. History rewrite requires a
   `git bundle create <path> --all` backup first, and explicit approval.
4. **NEVER** `git push --force` / `--force-with-lease`, never move remote branches/tags,
   never delete or overwrite a published release asset without an impact report and
   explicit per-instance approval. Published artifacts are immutable — publish `-r2`.
5. Never publish (git push, `hf upload`, release notes) without the user's explicit
   approval for that specific action.

Verification one-liners (must show only the canonical identity):

```bash
git log --all --format='%an <%ae> | %cn <%ce>' | sort -u
for t in $(git tag -l); do printf '%s ' "$t"; git cat-file -p "$t" | sed -n '4p'; done
```

## Repo conventions

- Bash scripts: `set -euo pipefail`, refuse overwrite without `--force`, print the command
  before running it, verify SHA256 after every download.
- New measurement results go into `docs/MEASUREMENTS.md` (hardware + command + date); old
  rows are never edited, only superseded.
- `docs/ROADMAP.md` is the single source of truth for phase status; update it when a phase
  closes.
