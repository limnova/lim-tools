#!/usr/bin/env bash
# Build from a disposable checkout copy. Keep Next's normal cache settings for dev.
set -euo pipefail
stage=$(mktemp -d "$RUNNER_TEMP/blueprint.XXXXXXXX")
git -C solution-designs archive HEAD | tar -x -C "$stage"
(
  cd "$stage"
  pnpm install --frozen-lockfile
  pnpm lint
  pnpm test
  pnpm exec playwright install --with-deps chromium
  pnpm test:e2e

  # Next static export does not support cacheComponents or partialPrefetching.
  sed -i 's/cacheComponents: true/output: "export"/; /partialPrefetching: true/d' next.config.ts
  sed -i '/import { cacheLife } from "next\/cache";/d; /"use cache";/d; /cacheLife("max");/d' components/markdown.tsx
  pnpm build
  test -s out/solutions.html
  test -s out/articles.html
  test -s out/solutions/payment-platform.html
)
mkdir -p release
mv "$stage/out" release/blueprint
cp deploy/lim.html release/blueprint/
cp frontend/public/favicon.svg release/blueprint/lim.svg
