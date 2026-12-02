# ReelTrack monorepo
#
#   make check        全量：Android 单测/打包 + iOS 构建 + 图标一致性
#   make help         列出全部目标

SWIFT_DIR   := apps/swift-ios
ANDROID_DIR := apps/android
# 本机只装了 iOS 18.6 运行时；不写 OS 时 xcodebuild 会去找 latest(26.x) 从而匹配失败。
# 换设备：make ios-test SIM='platform=iOS Simulator,name=iPhone 16e,OS=18.6'
SIM         ?= platform=iOS Simulator,name=iPhone 16 Pro,OS=18.6
DD          := build/DerivedData
SWIFTFLAGS  := OTHER_SWIFT_FLAGS="-disable-sandbox"

.DEFAULT_GOAL := help

.PHONY: help setup icons icons-check fixture android-build android-test android-check \
        ios-generate ios-build ios-test ios-interop \
        interop check

help: ## 列出所有目标
	@grep -hE '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-16s\033[0m %s\n", $$1, $$2}'

setup: ios-generate ## 首次准备：生成 Xcode 工程（Android 构建自动拉依赖）

icons: ## 从 shared/assets/app-icon 生成 Android / iOS 图标
	./scripts/sync-icons.sh

icons-check: ## 校验仓库里的图标与共享源一致
	./scripts/sync-icons.sh check

fixture: ## 用 iOS 版真实实现重新导出 shared/fixtures/backup-v1.json
	./scripts/gen-backup-fixture.sh

# ── iOS 原生 ─────────────────────────────────────────────────────────────

ios-generate: ## xcodegen 生成 ReelTrack.xcodeproj
	cd $(SWIFT_DIR) && xcodegen generate

ios-build: ## 为模拟器编译
	cd $(SWIFT_DIR) && xcodebuild -scheme ReelTrack -destination '$(SIM)' \
		-derivedDataPath $(DD) CODE_SIGNING_ALLOWED=NO $(SWIFTFLAGS) build

ios-test: ## 跑 XCTest（含跨端互读）
	cd $(SWIFT_DIR) && xcodebuild test -scheme ReelTrack -destination '$(SIM)' \
		-derivedDataPath $(DD) $(SWIFTFLAGS)

ios-interop: ## 只跑跨端互读用例
	cd $(SWIFT_DIR) && xcodebuild test -scheme ReelTrack -destination '$(SIM)' \
		-derivedDataPath $(DD) $(SWIFTFLAGS) \
		-only-testing:ReelTrackTests/BackupInteropTests

# ── Android 原生（Kotlin + Compose） ───────────────────────────────────────

android-build: ## 编译 Android debug APK（universal + arm64-v8a）
	cd $(ANDROID_DIR) && ./gradlew :app:assembleDebug

android-test: ## Android 数据层单元测试
	cd $(ANDROID_DIR) && ./gradlew :app:testDebugUnitTest

android-check: android-test android-build ## Android 单测 + 打包

# ── 组合 ─────────────────────────────────────────────────────────────────

interop: android-test ios-interop ## 两端读取同一份备份 fixture

check: android-check ios-build icons-check ## 提交前全量校验
