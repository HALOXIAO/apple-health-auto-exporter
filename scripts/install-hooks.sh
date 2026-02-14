#!/bin/sh
# scripts/install-hooks.sh
# 安装 git hooks 到 .git/hooks 目录

GIT_DIR=$(git rev-parse --git-dir)
HOOKS_DIR="$GIT_DIR/hooks"
SCRIPT_DIR=$(dirname "$0")

echo "🔧 Installing git hooks..."

# 复制 pre-commit 脚本
cp "$SCRIPT_DIR/pre-commit.sh" "$HOOKS_DIR/pre-commit"
chmod +x "$HOOKS_DIR/pre-commit"

echo "✅ Git hooks installed successfully!"
echo "   - pre-commit: Runs SwiftLint and Build Check"
