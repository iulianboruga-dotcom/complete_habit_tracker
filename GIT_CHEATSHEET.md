# Git cheat-sheet (shell)

Tailored to your repo: `https://github.com/iulianboruga-dotcom/complete_habit_tracker`

## The mental model

Git moves your work through 4 places:

```
working folder  --git add-->  staging  --git commit-->  local history  --git push-->  GitHub
 (your files)                 (marked)    (snapshots)                    (the cloud)
```

The rhythm is always: **edit → add → commit → push.**

## One-time setup (per computer)

```bash
git --version                                  # check git is installed
git config --global user.name  "JJ"            # stamps your commits
git config --global user.email "iulianboruga@gmail.com"
```

First time you `push`, git asks you to log in to GitHub (a browser window opens, or it asks for a Personal Access Token). Do it once; it's remembered after.

## Connect a folder to the repo (one time)

**If the folder is empty / you want a fresh copy** — clone it:

```bash
git clone https://github.com/iulianboruga-dotcom/complete_habit_tracker.git
cd complete_habit_tracker
```

**If you already have files in a local folder** — attach it:

```bash
cd "path/to/your/folder"
git init
git remote add origin https://github.com/iulianboruga-dotcom/complete_habit_tracker.git
git branch -M main
git add .
git commit -m "first commit"
git push -u origin main          # -u links your branch to GitHub (only needed once)
```

## The daily loop (95% of what you do)

```bash
git status                 # what changed? run this constantly
git add .                  # stage ALL changes  (or: git add lib/main.dart)
git commit -m "fix battery bug"   # save a snapshot, with a message
git push                   # upload to GitHub
git pull                   # download changes (if you edited on github.com or another PC)
```

## Useful extras

```bash
git log --oneline          # history, one line per commit
git diff                   # exact changes you haven't staged yet
git diff --staged          # changes you've added but not committed
git restore lib/main.dart  # throw away unsaved edits to a file
git restore --staged lib/main.dart  # unstage (keep the edits, just un-add)
git branch                 # list branches (you live on 'main' for now)
```

## Good habits

- Commit small and often, with a message that says *why* ("add stop button", not "stuff").
- `git status` before every commit so you know exactly what you're saving.
- `.gitignore` lists files git should ignore — you already have one (it skips `build/`, `android/`, etc.).
- Never commit secrets (API keys, tokens). If you do, treat them as leaked.

## If something looks scary

`git status` almost always tells you what to do next — read its hints. Nothing is committed until you run `git commit`, and nothing reaches GitHub until you `git push`, so local mistakes are cheap.
