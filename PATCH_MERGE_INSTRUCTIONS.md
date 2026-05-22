# Git Merge & Release Instructions

This document outlines the exact commands needed to move code between branches for different release scenarios (e.g., standard releases and hot-patches).

## Scenario 1: Standard Full Release (Develop -> Main)

When all features in `develop` are tested and ready for a full production release (App Store & Play Store).

```bash
# 1. Update your local develop branch
git checkout develop
git pull origin develop

# 2. Switch to main and pull latest
git checkout main
git pull origin main

# 3. Merge develop into main
git merge develop

# 4. Push to trigger the Store CI/CD
git push origin main

# 5. Switch back to develop for ongoing work
git checkout develop
```

## Scenario 2: Emergency Patch Release (Cherry-pick from Develop -> Patch-Release)

When there is a critical bug fix already in `develop`, but you don't want to release the *entire* `develop` branch yet. You only want that specific fix sent via Shorebird.

```bash
# 1. Find the commit hash of your bug fix on develop
git checkout develop
git pull origin develop
git log --oneline
# (Copy the 7-character hash, e.g., a1b2c3d)

# 2. Switch to patch-release and pull latest
git checkout patch-release
git pull origin patch-release

# 3. Cherry-pick the specific fix onto patch-release
git cherry-pick <commit-hash>
# (If there are conflicts, resolve them, then run `git cherry-pick --continue`)

# 4. Push to trigger the Shorebird CI/CD
git push origin patch-release
```

## Scenario 3: Emergency Patch Release (Direct to Patch-Release -> Back to Develop & Main)

When you create a hotfix directly on the `patch-release` branch and need to ensure `develop` and `main` also get the fix so it isn't lost in the future.

```bash
# 1. You made your fix and pushed it to patch-release
git checkout patch-release
git add .
git commit -m "fix: critical hotfix for shorebird patch"
git push origin patch-release

# 2. Merge the fix back into Develop
git checkout develop
git pull origin develop
git merge patch-release
git push origin develop

# 3. Merge the fix back into Main
git checkout main
git pull origin main
git merge patch-release
git push origin main
```
