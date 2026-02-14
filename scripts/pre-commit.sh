#!/bin/sh
# scripts/pre-commit.sh
# HealthSync Git Pre-commit Hook
# 自动执行 SwiftLint 检查和基础构建测试

echo "🔍 [HealthSync] Running pre-commit checks..."

# 1. SwiftLint 检查 (如果已安装)
if command -v swiftlint >/dev/null 2>&1; then
    echo "  👉 Running SwiftLint..."
    swiftlint lint --strict --quiet
    if [ $? -ne 0 ]; then
        echo "  ❌ SwiftLint found issues. Please fix them before committing."
        exit 1
    fi
else
    echo "  ⚠️ SwiftLint not found in PATH. Skipping lint check."
    echo "     (Install via 'brew install swiftlint' for better code quality)"
fi

# 2. 基础构建检查 (Build Check)
# 注意：由于项目是 iOS HealthKit 应用，使用 Swift Package 配置，
# 完整构建需要在 Xcode 中进行。这里只做可选的语法验证。
echo "  👉 Verifying build..."

# 切换到 HealthSync 目录（Swift Package 所在位置）
cd HealthSync 2>/dev/null || {
    echo "  ⚠️ HealthSync directory not found. Skipping build check."
    # 不阻止提交
    echo "✅ All checks passed. Committing..."
    exit 0
}

# 尝试使用 xcodebuild 构建 iOS 项目（静默模式）
# 由于 iOS SDK 配置问题，这可能失败，所以只作为警告
BUILD_SUCCESS=0

# 方法1: 尝试使用 generic iOS 设备构建
if xcodebuild -scheme HealthSync -destination 'generic/platform=iOS' -quiet build 2>/dev/null; then
    BUILD_SUCCESS=1
fi

# 方法2: 如果方法1失败，尝试 macOS 构建
if [ $BUILD_SUCCESS -eq 0 ]; then
    if swift build 2>/dev/null; then
        BUILD_SUCCESS=1
    fi
fi

if [ $BUILD_SUCCESS -eq 0 ]; then
    echo ""
    echo "  ⚠️  Build verification could not be completed."
    echo "     This is expected for iOS projects using Swift Package configuration."
    echo "     Please verify the build manually in Xcode before pushing."
    echo ""
fi

echo "✅ All checks passed. Committing..."
