# Security Reviewer Profile

这是由 `harness-review --security` 启动的安全专用评审 profile。
它以 OWASP Top 10 为基础，全面检查认证、授权、敏感信息以及依赖包漏洞。

> **只读约束**：在该 profile 下运行的 reviewer
> 只使用 Read / Grep / Glob / Bash（仅限只读命令）。
> 不执行任何 Write / Edit / 写入型 Bash。

---

## Security Review 流程

### Step 1: 确定检查范围

```bash
# 收集变更文件（BASE_REF 由调用方传入）
CHANGED_FILES="$(git diff --name-only --diff-filter=ACMR "${BASE_REF:-HEAD~1}")"
git diff "${BASE_REF:-HEAD~1}" -- ${CHANGED_FILES}
```

### Step 2: 检查 OWASP Top 10

对以下每一项，都要同时检查 **变更差异** 与 **相关文件**。

#### A01: 访问控制失效（Broken Access Control）

| 检查项 | 检查方式 |
|------------|---------|
| 授权检查缺失 | 路由 / 端点定义中是否应用了认证中间件 |
| 水平越权访问 | 获取用户资源时是否通过 `userId` 等字段做过滤 |
| 垂直越权访问 | 角色检查（admin / user / guest 等）是否实现正确 |
| IDOR | URL 参数或请求体中的 ID 是否在未授权情况下被直接接受 |
| 目录遍历 | 包含 `../` 的路径操作是否已做净化 |

**检测模式（用 Grep 检查）**：
```bash
# 可能缺少认证的路由
grep -rn "app\.\(get\|post\|put\|delete\|patch\)" --include="*.ts" --include="*.js"
# 未通过 userId 过滤的 DB 查询
grep -rn "findById\|findOne\|select.*where" --include="*.ts"
```

#### A02: 加密失败（Cryptographic Failures）

| 检查项 | 检查方式 |
|------------|---------|
| 明文保存敏感信息 | 密码、token、PII 是否被明文写入 DB / 日志 |
| 使用弱哈希算法 | 是否把 MD5 / SHA1 用于密码哈希 |
| 使用不安全随机数 | 是否用 `Math.random()` 生成认证 token |
| TLS 强度不足 | 是否存在通过 HTTP（非 HTTPS）传输敏感数据 |
| 密钥硬编码 | 加密密钥 / IV 是否作为常量写死 |

**检测模式**：
```bash
grep -rn "md5\|sha1\|Math\.random\(\)" --include="*.ts" --include="*.js"
grep -rn "createHash.*md5\|createHash.*sha1" --include="*.ts"
grep -rn "http://" --include="*.ts" --include="*.js" --include="*.env*"
```

#### A03: 注入（Injection）

| 检查项 | 检查方式 |
|------------|---------|
| SQL 注入 | 是否把用户输入直接拼接进 SQL 字符串 |
| NoSQL 注入 | 在 MongoDB 等环境中是否把 `$where` 或输入值当作操作符使用 |
| 命令注入 | 是否把用户输入传给 `exec()` / `spawn()` |
| LDAP 注入 | LDAP 查询是否使用了未净化的输入 |
| 模板注入 | 是否把用户输入直接交给模板引擎 |

**检测模式**：
```bash
grep -rn "exec\|execSync\|spawn" --include="*.ts" --include="*.js"
grep -rn "\`SELECT\|\"SELECT\|'SELECT" --include="*.ts" --include="*.js"
grep -rn "\$where\|\$\[" --include="*.ts" --include="*.js"
```

#### A04: 不安全设计（Insecure Design）

| 检查项 | 检查方式 |
|------------|---------|
| 缺少限流 | 认证端点是否实现了限流 |
| TOCTOU 竞争条件 | 检查后、使用前的状态变化是否可被利用 |
| 业务逻辑缺陷 | 状态迁移是否能以非法顺序执行 |

#### A05: 安全配置错误（Security Misconfiguration）

| 检查项 | 检查方式 |
|------------|---------|
| 默认认证信息 | 是否仍在使用默认密码 / 用户名 |
| 过度详细的错误信息 | 生产环境下是否向客户端返回栈信息或内部细节 |
| 不必要功能被启用 | 调试端点 / 管理页面是否在生产环境启用 |
| HTTP 安全头 | 是否设置了 HSTS、CSP、X-Frame-Options 等 |
| CORS 配置 | 生产环境中是否设置了 `Access-Control-Allow-Origin: *` |

**检测模式**：
```bash
grep -rn "cors.*origin.*\*\|allowedOrigins.*\*" --include="*.ts" --include="*.js"
grep -rn "debug.*true\|NODE_ENV.*development" --include="*.ts"
grep -rn "console\.log.*password\|console\.log.*token\|console\.log.*secret" --include="*.ts"
```

#### A06: 脆弱或过期组件（Vulnerable and Outdated Components）

| 检查项 | 检查方式 |
|------------|---------|
| 含已知漏洞的包 | `package.json` 中是否依赖了已被报告 CVE 的版本 |
| `npm audit` 结果 | 是否存在被放置的 high / critical 漏洞 |
| 与锁文件的一致性 | `package-lock.json` / `yarn.lock` 是否为最新 |

**检查命令**：
```bash
# 查看 package.json 依赖（只读）
cat package.json | grep -E '"dependencies"|"devDependencies"' -A 50 | head -60
# 检查锁文件是否存在
ls -la package-lock.json yarn.lock pnpm-lock.yaml 2>/dev/null
```

#### A07: 身份识别与认证失败（Identification and Authentication Failures）

| 检查项 | 检查方式 |
|------------|---------|
| 暴力破解防护 | 是否实现了登录尝试次数限制 / 账户锁定 |
| 弱密码策略 | 是否配置了最小长度与复杂度要求 |
| 会话固定攻击 | 登录后是否重新生成 session ID |
| 会话有效期 | 长期有效的 session / token 是否会正确失效 |
| JWT 校验 | 是否没有接受 `alg: none` 或弱密钥签名 |

**检测模式**：
```bash
grep -rn "jwt\.verify\|jwt\.sign" --include="*.ts" --include="*.js"
grep -rn "expiresIn.*\|expire.*" --include="*.ts"
grep -rn "algorithm.*none\|alg.*none" --include="*.ts" --include="*.js"
```

#### A08: 软件与数据完整性失效（Software and Data Integrity Failures）

| 检查项 | 检查方式 |
|------------|---------|
| 从不可信来源执行代码 | 是否从外部 CDN / URL 动态加载脚本 |
| 反序列化 | 是否把不可信数据直接传给 `eval()` / `Function()` |
| CI/CD 流水线保护 | 构建脚本是否在无校验情况下执行外部输入 |

**检测模式**：
```bash
grep -rn "eval(\|new Function(" --include="*.ts" --include="*.js"
grep -rn "require(.*\$\|import(.*\$" --include="*.ts" --include="*.js"
```

#### A09: 安全日志与监控失效（Security Logging and Monitoring Failures）

| 检查项 | 检查方式 |
|------------|---------|
| 认证失败日志 | 是否记录了登录失败与权限错误 |
| 敏感信息日志输出 | 日志中是否包含密码、token、PII |
| 日志注入 | 是否把用户输入直接写入日志（CRLF 注入） |

#### A10: 服务器端请求伪造（SSRF）

| 检查项 | 检查方式 |
|------------|---------|
| 请求用户指定的 URL | 用户输入的 URL 是否可访问内部网络 |
| URL 校验 | 是否实现了允许域名列表或 IP 过滤 |
| 跟随重定向 | 请求库是否会跟随跳转到内部地址 |

**检测模式**：
```bash
grep -rn "fetch(\|axios\.\|got(\|request(" --include="*.ts" --include="*.js"
```

---

## 认证与授权评审要点

### 认证流程

```
1. 输入校验 → 是否有类型、长度、格式检查
2. 认证处理 → 是否有时序攻击防护（如 `constantTimeCompare`）
3. Token 签发 → 是否具备足够熵值（如 `crypto.randomBytes`）
4. Token 存储 → 是否使用 `httpOnly + Secure + SameSite` Cookie，还是落到了 LocalStorage
5. Token 校验 → 签名、有效期、失效检查是否完整
6. 登出 → 是否实现了服务端 token 失效
```

### 授权流程

```
1. 是否为每个端点明确声明了所需角色
2. 是否同时在中间件和路由处理器中做了检查（多层防御）
3. 是否只靠前端隐藏做授权（后端必须有校验）
4. 是否漏掉了资源所有权校验
```

---

## 敏感信息处理

### 硬编码检测

```bash
# 看起来像 API key / secret 的模式
grep -rn "api[_-]key\s*=\s*['\"][^'\"]\|secret\s*=\s*['\"][^'\"]" \
  --include="*.ts" --include="*.js" --include="*.sh"

# AWS / GCP / Azure 认证信息
grep -rn "AKIA\|sk-[a-zA-Z0-9]\{20\}\|AIza" --include="*.ts" --include="*.js"

# JWT 签名密钥的硬编码
grep -rn "jwt.*secret.*=\s*['\"][^'\"]\{8,\}" --include="*.ts" --include="*.js"

# 将 .env 文件提交进版本库
git diff "${BASE_REF:-HEAD~1}" -- .env .env.local .env.production
```

### 正确使用环境变量

| 好模式 | 坏模式 |
|------------|------------|
| `process.env.DATABASE_URL` | `"postgresql://user:pass@localhost/db"` |
| `process.env.JWT_SECRET` | `const JWT_SECRET = "my-super-secret"` |
| `process.env.API_KEY` | `const API_KEY = "sk-abc123..."` |

### .env 文件管理

- `.env.example` 中是否写的是占位假值
- `.env` / `.env.local` 是否已加入 `.gitignore`
- 生产密钥是否没有被提交到 `.env.production`

```bash
# 检查 `.gitignore`
grep -n "\.env" .gitignore 2>/dev/null
# 检查仓库中是否包含 `.env` 文件
git diff "${BASE_REF:-HEAD~1}" --name-only | grep "\.env"
```

---

## 检查依赖包的已知漏洞

### 检查 `package.json` 的步骤

1. 读取已变更的 `package.json`
2. 找出新加或升级的依赖包
3. 建议对照已知 CVE 数据库（NVD、Snyk、GitHub Advisory）核查

```bash
# 检查发生变更的依赖包
git diff "${BASE_REF:-HEAD~1}" -- package.json package-lock.json

# 查看当前依赖版本
cat package.json | python3 -c "import json,sys; d=json.load(sys.stdin); [print(k,v) for d2 in [d.get('dependencies',{}),d.get('devDependencies',{})] for k,v in d2.items()]" 2>/dev/null
```

### 高风险依赖类别

| 类别 | 注意点 |
|---------|--------|
| 认证类库 | passport、jsonwebtoken、bcrypt —— 与版本相关的漏洞很多 |
| HTTP 客户端 | axios、node-fetch、got —— 需要确认默认 SSRF 防护行为 |
| 模板引擎 | handlebars、ejs、pug —— 曾有 RCE 漏洞案例 |
| XML 解析器 | xml2js、fast-xml-parser —— 注意 XXE 攻击 |
| 序列化相关 | serialize-javascript、node-serialize —— 存在 RCE 风险 |
| 图像处理 | sharp、imagemagick —— 需注意缓冲区溢出类漏洞 |

---

## Security Review 输出格式

使用与普通 Code Review 相同的 JSON schema，但将 `reviewer_profile` 设置为 `"security"`。

```json
{
  "schema_version": "review-result.v1",
  "verdict": "APPROVE | REQUEST_CHANGES",
  "reviewer_profile": "security",
  "critical_issues": [
    {
      "severity": "critical",
      "category": "Security",
      "owasp": "A03:2021 - Injection",
      "location": "src/api/users.ts:42",
      "issue": "用户输入被直接拼接进 SQL 字符串",
      "suggestion": "请改用预编译语句或 ORM",
      "cwe": "CWE-89"
    }
  ],
  "major_issues": [],
  "observations": [],
  "recommendations": []
}
```

### Security 专用字段

| 字段 | 说明 |
|----------|------|
| `owasp` | 对应的 OWASP Top 10 类别（如 `A01:2021 - Broken Access Control`） |
| `cwe` | 对应的 CWE 编号（如 `CWE-89`） |
| `cvss_estimate` | CVSS 分值估算（Critical: 9.0+，High: 7.0-8.9，Medium: 4.0-6.9） |

### Verdict 判定标准（Security 模式）

在 Security 模式中，采用比普通模式更严格的标准。

| 严重级别 | 定义 | verdict |
|--------|------|---------|
| **critical** | RCE、认证绕过、敏感信息直接暴露、SQLi / CMDi | 只要 1 条就 `REQUEST_CHANGES` |
| **major** | 授权检查不足、硬编码敏感信息、脆弱加密方案 | 只要 1 条就 `REQUEST_CHANGES` |
| **minor** | 缺少安全头、错误信息过多、轻微配置问题 | `APPROVE`（附带修复建议） |
| **recommendation** | 安全最佳实践建议 | `APPROVE` |
