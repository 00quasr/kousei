#!/bin/bash
set -e

echo "=== Installing Claude Skills ==="
echo ""

# Ensure we're in a directory where skills can be installed
mkdir -p ~/projects
cd ~/projects

# -------------------------
# Core skills
# -------------------------

echo "[1/3] Installing browser automation..."
npx skills add vercel-labs/agent-browser

echo "[2/3] Installing skill discovery..."
npx skills add vercel-labs/skills --skill find-skills

echo "[3/3] Installing development skills..."
# Best practices and patterns
npx skills add vercel-labs/agent-skills/vercel-react-best-practices 2>/dev/null || true
npx skills add obra/superpowers/test-driven-development 2>/dev/null || true
npx skills add obra/superpowers/systematic-debugging 2>/dev/null || true

echo ""
echo "=== Skills installed ==="
echo ""
echo "Browse more skills at: https://skills.sh"
