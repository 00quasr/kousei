#!/bin/bash
# Kousei overnight runner for Ralphy
# Run inside tmux/zellij for long sessions

set -e

PROJECT_DIR="${1:-$(pwd)}"
PRD_FILE="${2:-PRD.md}"
MAX_ITERATIONS="${3:-50}"

if [[ ! -d "$PROJECT_DIR" ]]; then
    echo "Error: Directory not found: $PROJECT_DIR"
    exit 1
fi

cd "$PROJECT_DIR"

if [[ ! -f "$PRD_FILE" ]]; then
    echo "Error: PRD file not found: $PRD_FILE"
    exit 1
fi

echo "=== Kousei Overnight Runner ==="
echo "Project: $PROJECT_DIR"
echo "PRD: $PRD_FILE"
echo "Max iterations: $MAX_ITERATIONS"
echo ""
echo "Starting at $(date)"
echo "---"
echo ""

# Run Ralphy in sequential mode with auto-PR
ralphy \
    --prd "$PRD_FILE" \
    --sequential \
    --auto-pr \
    --max-iterations "$MAX_ITERATIONS" \
    2>&1 | tee -a "overnight-$(date +%Y%m%d).log"

echo ""
echo "---"
echo "Finished at $(date)"
