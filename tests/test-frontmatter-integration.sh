#!/bin/bash
# test-frontmatter-integration.sh
# Phase A 完成验证测试 + 实务场景测试
#
# 测试项目:
# 1. 模板 frontmatter 校验
# 2. 版本一致性校验
# 3. 文件生成模拟
# 4. 向后兼容测试
# 5. 边界情况测试

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
TEMPLATES_DIR="$PLUGIN_ROOT/templates"
REGISTRY_FILE="$TEMPLATES_DIR/template-registry.json"
VERSION_FILE="$PLUGIN_ROOT/VERSION"

# 彩色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

TESTS_PASSED=0
TESTS_FAILED=0
TESTS_SKIPPED=0

log_pass() {
  echo -e "${GREEN}✅ PASS${NC}: $1"
  ((TESTS_PASSED+=1))
}

log_fail() {
  echo -e "${RED}❌ FAIL${NC}: $1"
  ((TESTS_FAILED+=1))
}

log_skip() {
  echo -e "${YELLOW}⚠️ SKIP${NC}: $1"
  ((TESTS_SKIPPED+=1))
}

log_info() {
  echo -e "   ℹ️  $1"
}

# ================================
# Test 1: 模板 frontmatter 存在校验
# ================================
test_template_frontmatter_exists() {
  echo ""
  echo "=== Test 1: 模板 frontmatter 存在校验 ==="
  
  local templates=(
    "CLAUDE.md.template"
    "AGENTS.md.template"
    "Plans.md.template"
    "rules/workflow.md.template"
    "rules/coding-standards.md.template"
    "rules/testing.md.template"
    "rules/plans-management.md.template"
    "rules/ui-debugging-agent-browser.md.template"
    "memory/decisions.md.template"
    "memory/patterns.md.template"
  )
  
  for template in "${templates[@]}"; do
    local file="$TEMPLATES_DIR/$template"
    if [ ! -f "$file" ]; then
      log_fail "$template: 文件不存在"
      continue
    fi
    
    # 检查 frontmatter 是否存在（以 --- 开始）
    if head -1 "$file" | grep -q "^---$"; then
      # 检查 _harness_template 字段
      if grep -q "_harness_template:" "$file"; then
        # 检查 _harness_version 字段
        if grep -q "_harness_version:" "$file"; then
          log_pass "$template: frontmatter 完整"
        else
          log_fail "$template: 找不到 _harness_version"
        fi
      else
        log_fail "$template: 找不到 _harness_template"
      fi
    else
      log_fail "$template: 找不到 YAML frontmatter"
    fi
  done
}

# ================================
# Test 2: JSON 模板元数据校验
# ================================
test_json_template_metadata() {
  echo ""
  echo "=== Test 2: JSON 模板元数据校验 ==="
  
  local json_templates=(
    "claude/settings.local.json.template"
    "claude/settings.security.json.template"
  )
  
  for template in "${json_templates[@]}"; do
    local file="$TEMPLATES_DIR/$template"
    if [ ! -f "$file" ]; then
      log_skip "$template: 文件不存在"
      continue
    fi
    
    if command -v jq >/dev/null 2>&1; then
      local harness_template harness_version
      harness_template=$(jq -r '._harness_template // empty' "$file" 2>/dev/null)
      harness_version=$(jq -r '._harness_version // empty' "$file" 2>/dev/null)
      
      if [ -n "$harness_template" ] && [ -n "$harness_version" ]; then
        log_pass "$template: 元数据完整"
      else
        log_fail "$template: 元数据不完整 (template: $harness_template, version: $harness_version)"
      fi
    else
      log_skip "$template: 因缺少 jq 跳过校验"
    fi
  done
}

# ================================
# Test 3: 版本一致性校验
# ================================
test_version_consistency() {
  echo ""
  echo "=== Test 3: 版本一致性校验 ==="
  
  local plugin_version
  plugin_version=$(cat "$VERSION_FILE" | tr -d '\n')
  log_info "插件版本: $plugin_version"
  
  # 检查 registry 里的版本
  if command -v jq >/dev/null 2>&1; then
    local registry_versions
    registry_versions=$(jq -r '.templates[].templateVersion' "$REGISTRY_FILE" 2>/dev/null | sort -u)
    
    local inconsistent=0
    while IFS= read -r ver; do
      if [ "$ver" != "$plugin_version" ]; then
        log_fail "template-registry.json: 版本不一致 ($ver != $plugin_version)"
        inconsistent=1
      fi
    done <<< "$registry_versions"
    
    if [ $inconsistent -eq 0 ]; then
      log_pass "template-registry.json: 所有版本一致 ($plugin_version)"
    fi
  else
    log_skip "template-registry.json: 因缺少 jq 跳过校验"
  fi
  
  # 检查模板文件中的版本
  local md_templates=(
    "CLAUDE.md.template"
    "AGENTS.md.template"
    "Plans.md.template"
  )
  
  for template in "${md_templates[@]}"; do
    local file="$TEMPLATES_DIR/$template"
    if [ -f "$file" ]; then
      local file_version
      file_version=$(grep "_harness_version:" "$file" | head -1 | sed 's/.*: *"//' | sed 's/".*//')
      
      if [ "$file_version" = "$plugin_version" ]; then
        log_pass "$template: 版本一致 ($file_version)"
      else
        log_fail "$template: 版本不一致 ($file_version != $plugin_version)"
      fi
    fi
  done
}

# ================================
# Test 4: frontmatter 解析测试
# ================================
test_frontmatter_parsing() {
  echo ""
  echo "=== Test 4: frontmatter 解析测试 ==="
  
  # 创建测试用临时文件
  local test_file="/tmp/test_frontmatter_$$.md"
  
  cat > "$test_file" << 'MDEOF'
---
_harness_template: "test.md.template"
_harness_version: "2.5.27"
description: 测试用
paths: "**/*.ts"
---

# Test Content

This is test content.
MDEOF
  
  # frontmatter 提取测试
  local extracted_version
  extracted_version=$(sed -n '/^---$/,/^---$/p' "$test_file" | grep "_harness_version:" | sed 's/.*: *"//' | sed 's/".*//')
  
  if [ "$extracted_version" = "2.5.27" ]; then
    log_pass "frontmatter 解析: 版本提取成功"
  else
    log_fail "frontmatter 解析: 版本提取失败 (got: $extracted_version)"
  fi
  
  local extracted_template
  extracted_template=$(sed -n '/^---$/,/^---$/p' "$test_file" | grep "_harness_template:" | sed 's/.*: *"//' | sed 's/".*//')
  
  if [ "$extracted_template" = "test.md.template" ]; then
    log_pass "frontmatter 解析: 模板名提取成功"
  else
    log_fail "frontmatter 解析: 模板名提取失败 (got: $extracted_template)"
  fi
  
  rm -f "$test_file"
}

# ================================
# Test 5: 向后兼容测试
# ================================
test_backward_compatibility() {
  echo ""
  echo "=== Test 5: 向后兼容测试 ==="
  
  # 模拟没有 frontmatter 的旧文件
  local old_file="/tmp/test_old_file_$$.md"
  
  cat > "$old_file" << 'MDEOF'
# Old Style CLAUDE.md

This file has no frontmatter.
MDEOF
  
  # 检测无 frontmatter 的情况
  if ! head -1 "$old_file" | grep -q "^---$"; then
    log_pass "向后兼容: 正确识别无 frontmatter 文件"
  else
    log_fail "向后兼容: 误判为存在 frontmatter"
  fi
  
  rm -f "$old_file"
  
  # 检查 template-tracker.sh 是否存在且可运行
  local tracker_script="$PLUGIN_ROOT/scripts/template-tracker.sh"
  if [ -f "$tracker_script" ] && [ -x "$tracker_script" ]; then
    log_pass "向后兼容: template-tracker.sh 存在且可执行"
  else
    log_skip "向后兼容: 找不到 template-tracker.sh（用于 fallback）"
  fi
}

# ================================
# Test 6: 实务场景测试
# ================================
test_practical_scenarios() {
  echo ""
  echo "=== Test 6: 实务场景测试 ==="
  
  # 场景 6.1: 模拟复制到新项目
  local test_project_dir="/tmp/test_project_$$"
  mkdir -p "$test_project_dir"
  
  # 复制模板
  cp "$TEMPLATES_DIR/CLAUDE.md.template" "$test_project_dir/CLAUDE.md"
  
  # 检查复制后 frontmatter 是否仍然保留
  if grep -q "_harness_template:" "$test_project_dir/CLAUDE.md" && \
     grep -q "_harness_version:" "$test_project_dir/CLAUDE.md"; then
    log_pass "场景 6.1: 复制模板后 frontmatter 仍被保留"
  else
    log_fail "场景 6.1: 复制模板后 frontmatter 丢失"
  fi
  
  # 场景 6.2: 模拟占位符替换
  sed -i.bak 's/{{PROJECT_NAME}}/test-project/g' "$test_project_dir/CLAUDE.md"
  sed -i.bak 's/{{DATE}}/2025-12-23/g' "$test_project_dir/CLAUDE.md"
  sed -i.bak 's/{{LANGUAGE}}/Simplified Chinese/g' "$test_project_dir/CLAUDE.md"
  
  # 检查替换后 frontmatter 是否仍然保留
  if grep -q "_harness_template:" "$test_project_dir/CLAUDE.md" && \
     grep -q "_harness_version:" "$test_project_dir/CLAUDE.md"; then
    log_pass "场景 6.2: 占位符替换后 frontmatter 仍被保留"
  else
    log_fail "场景 6.2: 占位符替换后 frontmatter 丢失"
  fi
  
  # 场景 6.3: 模拟用户追加内容
  echo "" >> "$test_project_dir/CLAUDE.md"
  echo "## 自定义章节" >> "$test_project_dir/CLAUDE.md"
  echo "用户追加的内容" >> "$test_project_dir/CLAUDE.md"
  
  # 检查追加内容后 frontmatter 是否仍被保留
  if grep -q "_harness_template:" "$test_project_dir/CLAUDE.md" && \
     grep -q "_harness_version:" "$test_project_dir/CLAUDE.md"; then
    log_pass "场景 6.3: 用户追加后 frontmatter 仍被保留"
  else
    log_fail "场景 6.3: 用户追加后 frontmatter 丢失"
  fi
  
  # 清理
  rm -rf "$test_project_dir"
}

# ================================
# Test 7: registry 一致性测试
# ================================
test_registry_integrity() {
  echo ""
  echo "=== Test 7: template-registry.json 一致性测试 ==="
  
  if ! command -v jq >/dev/null 2>&1; then
    log_skip "因缺少 jq 跳过校验"
    return
  fi
  
  # JSON 语法检查
  if jq empty "$REGISTRY_FILE" 2>/dev/null; then
    log_pass "registry: JSON 语法正常"
  else
    log_fail "registry: JSON 语法错误"
    return
  fi
  
  # 检查注册的模板是否真实存在
  local missing_templates=0
  while IFS= read -r template_key; do
    local template_file="$TEMPLATES_DIR/$template_key"
    if [ ! -f "$template_file" ]; then
      log_fail "registry: $template_key 不存在"
      missing_templates=1
    fi
  done < <(jq -r '.templates | keys[]' "$REGISTRY_FILE")
  
  if [ $missing_templates -eq 0 ]; then
    log_pass "registry: 所有已注册模板都存在"
  fi
  
  # 检查 tracked: true 的模板是否带有 frontmatter
  local tracked_without_frontmatter=0
  while IFS= read -r template_key; do
    local template_file="$TEMPLATES_DIR/$template_key"
    if [ -f "$template_file" ]; then
      # 仅检查 .md 模板
      if [[ "$template_key" == *.md.template ]]; then
        if ! grep -q "_harness_template:" "$template_file"; then
          log_fail "registry: $template_key (tracked=true) 缺少 frontmatter"
          tracked_without_frontmatter=1
        fi
      fi
    fi
  done < <(jq -r '.templates | to_entries | map(select(.value.tracked == true)) | .[].key' "$REGISTRY_FILE")
  
  if [ $tracked_without_frontmatter -eq 0 ]; then
    log_pass "registry: 所有 tracked 模板的 frontmatter 都完整"
  fi
}

# ================================
# Test 8: 边界情况测试
# ================================
test_edge_cases() {
  echo ""
  echo "=== Test 8: 边界情况测试 ==="
  
  # 边界情况 8.1: 空 frontmatter
  local edge1="/tmp/edge_empty_frontmatter_$$.md"
  cat > "$edge1" << 'MDEOF'
---
---

# Content
MDEOF
  
  if ! grep -q "_harness_version:" "$edge1"; then
    log_pass "边界 8.1: 成功检测空 frontmatter"
  else
    log_fail "边界 8.1: 检测空 frontmatter 失败"
  fi
  rm -f "$edge1"
  
  # 边界情况 8.2: 看起来像 frontmatter 但不是 YAML
  local edge2="/tmp/edge_fake_frontmatter_$$.md"
  cat > "$edge2" << 'MDEOF'
---
This is not YAML, just dashes
---

# Content
MDEOF
  
  if ! grep -q "_harness_version:" "$edge2"; then
    log_pass "边界 8.2: 成功检测伪 frontmatter"
  else
    log_fail "边界 8.2: 检测伪 frontmatter 失败"
  fi
  rm -f "$edge2"
  
  # 边界情况 8.3: 版本格式校验
  local valid_version_pattern='^[0-9]+\.[0-9]+\.[0-9]+$'
  local plugin_version
  plugin_version=$(cat "$VERSION_FILE" | tr -d '\n')
  
  if [[ "$plugin_version" =~ $valid_version_pattern ]]; then
    log_pass "边界 8.3: 版本格式正常 ($plugin_version)"
  else
    log_fail "边界 8.3: 版本格式异常 ($plugin_version)"
  fi
}

# ================================
# 主执行流程
# ================================
main() {
  echo "========================================"
  echo "Frontmatter Integration Test Suite"
  echo "========================================"
  echo "Plugin Root: $PLUGIN_ROOT"
  echo "Templates Dir: $TEMPLATES_DIR"
  echo ""
  
  # 前置条件检查
  if [ ! -d "$TEMPLATES_DIR" ]; then
    echo "错误: 找不到模板目录: $TEMPLATES_DIR"
    exit 1
  fi

  if [ ! -f "$REGISTRY_FILE" ]; then
    echo "错误: 找不到注册表文件: $REGISTRY_FILE"
    exit 1
  fi
  
  # 执行测试
  test_template_frontmatter_exists
  test_json_template_metadata
  test_version_consistency
  test_frontmatter_parsing
  test_backward_compatibility
  test_practical_scenarios
  test_registry_integrity
  test_edge_cases
  
  # 结果汇总
  echo ""
  echo "========================================"
  echo "测试结果汇总"
  echo "========================================"
  echo -e "${GREEN}合格${NC}: $TESTS_PASSED"
  echo -e "${RED}失敗${NC}: $TESTS_FAILED"
  echo -e "${YELLOW}跳过${NC}: $TESTS_SKIPPED"
  echo ""

  if [ $TESTS_FAILED -gt 0 ]; then
    echo -e "${RED}部分测试失败！${NC}"
    exit 1
  else
    echo -e "${GREEN}所有测试均已通过！${NC}"
    exit 0
  fi
}

main "$@"
