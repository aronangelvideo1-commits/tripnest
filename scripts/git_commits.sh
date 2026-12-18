#!/usr/bin/env bash
# Creates a progressive Git history (feature branches merged into main).
# Run from the project root AFTER `bash scripts/setup.sh` (so android/ and ios/ exist).
# Commits use today's real date/time - nothing is backdated.
set -e

if [ ! -f pubspec.yaml ]; then echo "Run this from the project root"; exit 1; fi
if [ -d .git ]; then echo ".git already exists - aborting to avoid duplicating history"; exit 1; fi

git init
git checkout -b main 2>/dev/null || git branch -M main

c() { # c "message" path...
  local msg="$1"; shift
  for p in "$@"; do [ -e "$p" ] && git add -- "$p"; done
  if git diff --cached --quiet; then echo "nothing to commit for: $msg"; else git commit -q -m "$msg"; fi
}

# ---------------------------------------------------------------- main: scaffold
c "chore: project scaffold with pubspec, lints and gitignore" pubspec.yaml analysis_options.yaml .gitignore android ios .metadata
c "docs: add README with setup instructions" README.md

# ---------------------------------------------------------------- feature/core-and-models
git checkout -q -b feature/core-and-models
c "feat(core): add app configuration and Material 3 theme" lib/core/app_config.dart lib/core/theme.dart
c "feat(core): add form validators and formatters" lib/core/validators.dart lib/core/formatters.dart
c "feat(models): add Trip, Stop, Expense and PackingItem models" lib/data/models/entity.dart lib/data/models/trip.dart lib/data/models/stop.dart lib/data/models/expense.dart lib/data/models/packing_item.dart
c "feat(models): add dashboard statistics aggregation" lib/data/models/dashboard_stats.dart
c "test: unit tests for validators and models" test/validators_test.dart test/models_test.dart
git checkout -q main
git merge -q --no-ff feature/core-and-models -m "merge: core utilities and data models"

# ---------------------------------------------------------------- feature/offline-sync
git checkout -q -b feature/offline-sync
c "feat(local): SQLite LocalStore with dirty flag and tombstones" lib/data/local/local_store.dart
c "feat(remote): Firebase Auth and Realtime Database REST clients" lib/data/remote
c "feat(repo): generic RecordRepository, TripRepository and AuthRepository" lib/data/repositories
c "feat(sync): push/pull SyncService with last-write-wins merge" lib/data/sync/sync_service.dart
c "test: unit tests for sync conflict rules" test/sync_rules_test.dart
c "chore: add Firebase database security rules" database.rules.json
git checkout -q main
git merge -q --no-ff feature/offline-sync -m "merge: offline-first data layer and sync engine"

# ---------------------------------------------------------------- feature/state-and-ui
git checkout -q -b feature/state-and-ui
c "feat(state): Riverpod providers for auth, trips, sync and connectivity" lib/providers
c "feat(widgets): custom BudgetRing, SyncBadge, TripCard and shared widgets" lib/widgets
c "feat(app): app entry point and auth gate" lib/main.dart lib/app.dart
c "feat(auth): login and register screens with validation" lib/features/auth
c "feat(trips): trip list with search and filters, trip form and detail screen" lib/features/trips lib/features/home
c "feat(itinerary): stops tab and stop form" lib/features/stops
c "feat(expenses): expenses tab and expense form" lib/features/expenses
c "feat(packing): packing checklist tab" lib/features/packing
c "feat(dashboard): dashboard with budget ring and category breakdown" lib/features/dashboard
c "feat(settings): sync status, manual sync and sign out" lib/features/settings
git checkout -q main
git merge -q --no-ff feature/state-and-ui -m "merge: state management and all screens"

# ---------------------------------------------------------------- docs
c "chore: setup and Android manifest patch scripts" scripts/setup.sh scripts/patch_android_manifest.py scripts/git_commits.sh
c "docs: add architecture diagrams, wireframes and viva notes" docs
c "docs: finalise README with build and troubleshooting notes" README.md

# anything left over (e.g. generated files)
git add -A
if ! git diff --cached --quiet; then git commit -q -m "chore: add remaining generated files"; fi

echo
git log --oneline --graph --decorate | head -40
echo
echo "Next: git remote add origin https://github.com/<user>/tripnest.git && git push -u origin main --all"
