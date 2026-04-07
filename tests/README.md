# 测试套件

这个目录里放的是用于保障 `claude-code-harness` 插件质量的测试。

## 面向 VibeCoder 的测试

这些不是企业级的复杂测试，而是让**独自承接客户项目的 VibeCoder**也能快速确认插件是否正常工作的轻量测试。

## 如何运行测试

### 验证插件结构

用于检查插件的基础结构是否正确：

```bash
./tests/validate-plugin.sh
./tests/validate-plugin-v3.sh
./scripts/ci/check-consistency.sh
```

### Unified Memory 验证

验证统一 memory daemon 的基础行为：

```bash
./tests/test-memory-daemon.sh
```

循环验证是否会残留僵尸进程：

```bash
./tests/test-memory-daemon-zombie.sh 100
```

验证搜索质量（hybrid ranking / privacy filter / API 路径）：

```bash
./tests/test-memory-search-quality.sh
```

这些验证主要确认以下内容：

1. **插件结构**：plugin.json 是否存在且有效
2. **命令**：已注册的命令文件是否存在
3. **技能**：技能定义是否存在且具备基本质量
4. **代理**：代理定义是否存在
5. **Hooks**：hooks.json 是否有效
6. **脚本**：自动化脚本是否存在且具备执行权限
7. **文档**：README 等必需文档是否存在

### 期望输出

```
==========================================
Claude harness - 插件验证测试
==========================================

1. 插件结构验证
----------------------------------------
✓ plugin.json 存在
✓ plugin.json 是合法 JSON
✓ plugin.json 包含 name 字段
✓ plugin.json 包含 version 字段
...

==========================================
测试结果汇总
==========================================
合格: 25
警告: 1
失敗: 0

✓ 所有测试均已通过！
```

## 新增测试时

新增命令或技能后，请运行这些测试，确认结构依然正确。

## 在 CI/CD 中的使用

GitHub Actions 中的 `.github/workflows/validate-plugin.yml` 会执行以下命令。

- `./tests/validate-plugin.sh`
- `./scripts/ci/check-consistency.sh`
- `./tests/test-codex-package.sh`
- `cd core && npm test`

`/harness-work all` 的 success / failure fixture 采用 smoke / full 分层管理。详情见 [docs/evidence/work-all.md](../docs/evidence/work-all.md)。

## 故障排查

### 找不到 `jq` 命令

测试脚本依赖 `jq`。如果本机没有安装，可按下面方式安装：

```bash
# macOS
brew install jq

# Ubuntu/Debian
sudo apt-get install jq

# Windows (WSL)
sudo apt-get install jq
```

### 测试失败时

1. 先看错误信息
2. 确认相关文件是否存在
3. 确认 JSON 文件是否有语法错误

## 对 VibeCoder 来说的重点

- **简单**：不依赖复杂的测试框架
- **实用**：重点发现真正会造成问题的结构性错误
- **快速**：通常几秒就能跑完
- **直观**：结果一眼就能看懂

这些测试的目的，就是在修改插件后，快速确认“有没有被改坏”。
