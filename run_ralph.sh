#!/bin/bash

# Ralph Wiggum Runner for WhatsApp Analyzer MVP
# This script runs Ralph Wiggum to autonomously develop the WhatsApp Analyzer macOS app

# Get the directory where this script is located
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
cd "$SCRIPT_DIR"

echo "🚀 WhatsApp Analyzer - Ralph Wiggum Autonomous Development"
echo "==========================================================="
echo ""

# Setup Bun path if needed
if [ -d "$HOME/.bun/bin" ]; then
    export BUN_INSTALL="$HOME/.bun"
    export PATH="$BUN_INSTALL/bin:$PATH"
fi

# Check if Bun is installed
if ! command -v bun &> /dev/null; then
    echo "❌ Bun runtime is not installed!"
    echo ""
    echo "To install Bun, run:"
    echo "  curl -fsSL https://bun.com/install | bash"
    echo ""
    echo "For more info: https://bun.sh/docs/installation"
    exit 1
fi

echo "✅ Bun found ($(bun --version))"
echo ""

# Check if ralph is installed
if ! command -v ralph &> /dev/null; then
    echo "❌ Ralph Wiggum is not installed!"
    echo ""
    echo "To install Ralph Wiggum, run:"
    echo "  npm install -g @th0rgal/ralph-wiggum"
    echo ""
    echo "Or with Bun:"
    echo "  bun add -g @th0rgal/ralph-wiggum"
    echo ""
    echo "For more info: https://github.com/Th0rgal/open-ralph-wiggum"
    exit 1
fi

echo "✅ Ralph Wiggum found"
echo ""

# Check for opencode
if ! command -v opencode &> /dev/null; then
    echo "⚠️  OpenCode CLI not found in PATH"
    echo "Make sure opencode is available or use --agent flag"
    echo ""
fi

# Display current status
echo "📋 Project Status:"
echo "------------------"
if [ -f "logs/context_log.md" ]; then
    echo "✅ Context log exists"
else
    echo "⚠️  Context log not found - this may be the first run"
fi

if [ -f "features.json" ]; then
    echo "✅ Features list exists"
else
    echo "❌ features.json not found!"
    exit 1
fi

if [ -f "RALPH_PROMPT.md" ]; then
    echo "✅ Ralph prompt file exists"
else
    echo "❌ RALPH_PROMPT.md not found!"
    exit 1
fi

echo ""
echo "🎯 Starting Ralph Wiggum with:"
echo "  - Prompt file: RALPH_PROMPT.md"
echo "  - Features: features.json"
echo "  - Max iterations: 50"
echo "  - Tasks mode: ENABLED"
echo ""

# Run Ralph Wiggum
# Using opencode as the agent with tasks mode
ralph --file RALPH_PROMPT.md \
      --tasks \
      --max-iterations 50 \
      --completion-promise "MVP_COMPLETE" \
      --task-promise "READY_FOR_NEXT_TASK" \
      --allow-all

echo ""
echo "✨ Ralph Wiggum session completed!"
echo ""
echo "Check the following for status:"
echo "  - logs/development_log.md - Development activities"
echo "  - logs/context_log.md - Current project state"
echo "  - ralph --status - Ralph status dashboard"
