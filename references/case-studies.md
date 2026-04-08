# 实战案例：OOM Skill 融合全过程

本文档详细记录 `linux-oom-analyzer` 融合到 `os-troubleshooter` 的全过程，作为后续融合的参考。

---

## 背景

- **源 skill**：`linux-oom-analyzer`（5 个脚本，5 个 references，完整 OOM 诊断流程）
- **目标 skill**：`os-troubleshooter`（已有 A~E 分支，覆盖 vmcore、用户态、性能、挂起、网络/存储）
- **融合目标**：将 OOM 专项能力融入主 skill，保持统一入口

---

## 第 1 步：分析

### 源 skill 清单

```
linux-oom-analyzer/
├── SKILL.md (200+ 行，五步流程)
├── scripts/
│   ├── collect_basic_info.sh
│   ├── system_oom.sh
│   ├── process_oom.sh
│   ├── cgroup_oom.sh
│   └── kernel_oom.sh
└── references/
    ├── system-oom-analysis.md
    ├── process-oom-analysis.md
    ├── cgroup-oom-analysis.md
    ├── kernel-oom-analysis.md
    └── kernel-source-analysis.md
```

### 关系判断

| 维度 | 判断 |
|------|------|
| 是否重叠？ | 否。目标 skill 仅有 dmesg grep OOM，无专项能力 |
| 是否方法论？ | 否。是具体诊断能力 |
| 是否完整独立体系？ | 脚本=5，references=5，有完整流程 → 边界情况 |
| 目标是否已有相关分支？ | 否 |

**决策**：模式 A（分支插入）。虽然脚本和 references 数量达到模式 D 的阈值，但 OOM 是系统诊断的核心能力，融合进主 skill 更有价值。

---

## 第 2 步：选择融合模式

**选择**：模式 A（分支插入）

**理由**：
1. OOM 是 Linux OS 故障的核心场景，应作为主 skill 的一等分支
2. 目标 skill 无 OOM 覆盖，不会重叠
3. 脚本可归入已有的 `scripts/vmcore/` 子目录，不增加目录复杂度

---

## 第 3 步：执行融合

### 3.1 脚本迁移

| 源路径 | 目标路径 | 说明 |
|--------|---------|------|
| `scripts/collect_basic_info.sh` | `scripts/vmcore/collect_basic_info.sh` | 保持原名（`vmcore/` 已是 vmcore+crash+OOM 的统一目录） |
| `scripts/system_oom.sh` | `scripts/vmcore/system_oom.sh` | 直接迁移 |
| `scripts/process_oom.sh` | `scripts/vmcore/process_oom.sh` | 直接迁移 |
| `scripts/cgroup_oom.sh` | `scripts/vmcore/cgroup_oom.sh` | 直接迁移 |
| `scripts/kernel_oom.sh` | `scripts/vmcore/kernel_oom.sh` | 直接迁移 |

**关键决策**：为什么不创建 `scripts/oom/`？
- 已有的 `scripts/vmcore/` 已经是"内核态诊断"的目录（vmcore 本质也是内核崩溃后的离线分析）
- OOM 与 vmcore 共享内核分析能力
- 减少目录层级，遵循 skill-creator "scripts/ 扁平"的规范

### 3.2 References 迁移

| 源路径 | 目标路径 | 说明 |
|--------|---------|------|
| `references/system-oom-analysis.md` | `references/oom/system-oom-analysis.md` | 新建 `references/oom/` 目录 |
| `references/process-oom-analysis.md` | `references/oom/process-oom-analysis.md` | 同上 |
| `references/cgroup-oom-analysis.md` | `references/oom/cgroup-oom-analysis.md` | 同上 |
| `references/kernel-oom-analysis.md` | `references/oom/kernel-oom-analysis.md` | 同上 |
| `references/kernel-source-analysis.md` | `references/oom/kernel-source-analysis.md` | 同上 |

**关键决策**：创建 `references/oom/` 而非合并到 `references/vmcore/`
- OOM 和 vmcore 是不同的分析领域
- 保持领域隔离，便于后续维护和扩展
- 遵循已有的 `references/<domain>/` 约定（`common/`、`vmcore/`、`scenarios/`）

### 3.3 SKILL.md 扩展

**变更 1：扩展"总体分流"表**

新增一行：
```markdown
| OOM / 内存溢出 | oom-killer, 进程被 kill, 内存不足, cgroup 限制 | `scripts/vmcore/collect_basic_info.sh`, 专项脚本 |
```

**变更 2：新增分支 F**

在分支 E 之后添加"分支 F：OOM / 内存溢出专项分析"，包含 F1~F6 六个子阶段：
- F1：场景自动识别（关键词路由表）
- F2：信息收集（`collect_basic_info.sh`）
- F3：分场景深度分析（四条路径 A/B/C/D）
- F4：根因分析框架
- F5：源码级分析（可选）
- F6：常见 OOM 场景速查

**新增行数**：约 150 行。

**变更 3：更新资源索引**

新增：
```markdown
### OOM 专项参考
- `references/oom/system-oom-analysis.md`
- `references/oom/process-oom-analysis.md`
- `references/oom/cgroup-oom-analysis.md`
- `references/oom/kernel-oom-analysis.md`
- `references/oom/kernel-source-analysis.md`
```

### 3.4 README.md 同步

- 目录结构：补充 `references/oom/`
- 主要脚本：新增 OOM 专项分析分类（5 个脚本）
- 快速使用：新增 OOM 诊断示例
- 工件要求：新增 OOM 分析部分

---

## 第 4 步：冲突解决

### 发现的问题

| # | 问题 | 严重程度 | 修复 |
|---|------|---------|------|
| 1 | `.gitignore` 中 `vmcore` 规则误匹配 `scripts/vmcore/` | 高 | 改为 `/vmcore`（根目录匹配） |
| 2 | SKILL.md 示例命令缺少 `-E` 参数说明 | 低 | 补充说明 |
| 3 | OOM 场景速查表管道符转义不一致（`-i` → `-iE`） | 低 | 统一为 `-iE` |

### 未发现的潜在冲突

- **脚本风格**：OOM 脚本使用 `exec > >(tee log)` 重定向输出到文件，与主 skill 的脚本风格不同。保留源风格（设计意图），在文档中注明。
- **描述竞争**：OOM 的关键词"内存"与性能分支的"内存不足"有重叠。通过更具体的描述（"内存溢出"、"oom-killer"）区分。

---

## 第 5 步：质量验证

### 验证结果

| 检查项 | 结果 |
|--------|------|
| SKILL.md 行数 | 515 行（超限 15 行，可接受） |
| 引用路径 | 39/39 有效 |
| 脚本语法 | 21/21 通过 |
| Frontmatter | name=kebab-case, desc=<1024 chars |
| git 状态 | 干净 |

### 反思

- SKILL.md 略微超限（515 vs 500），但分支 F 的内容是完整诊断流程，不适合进一步拆分。后续新增分支时应考虑将现有分支精简。

---

## 第 6 步：提交

```
feat: 融合 linux-oom-analyzer skill，新增 OOM 专项分析能力

新增 OOM 四场景专项分析:
- 系统级 OOM: scripts/vmcore/system_oom.sh
- 进程级 OOM: scripts/vmcore/process_oom.sh
- cgroup OOM: scripts/vmcore/cgroup_oom.sh
- 内核态 OOM: scripts/vmcore/kernel_oom.sh

新增信息收集脚本:
- scripts/vmcore/collect_basic_info.sh

新增 OOM 参考文档 (references/oom/): 5 个文件

SKILL.md 更新:
- 总体分流表新增 OOM 行
- 新增分支 F: OOM 专项分析（F1~F6）
- 资源索引新增 references/oom/

.gitignore 修复:
- vmcore → /vmcore，避免误排除 scripts/vmcore/
```

---

## 经验总结

### 做对了什么

1. **脚本统一目录**：放入 `scripts/vmcore/` 而非创建 `scripts/oom/`，减少了目录复杂度
2. **分支编号清晰**：F1~F6 子阶段编号，与 A~E 分支编号体系一致
3. **references 按领域隔离**：`references/oom/` 保持文件原名，易于维护
4. **三轮严格审查**：发现了 .gitignore 误匹配等隐藏问题

### 可以改进什么

1. **SKILL.md 超限**：515 行略超 500 限制。后续新增分支时应先精简现有分支
2. **脚本风格不一致**：OOM 脚本的 `exec` 重定向与主 skill 风格不同。应在 SKILL.md 中明确说明
3. **缺乏自动化验证**：融合过程手动执行了 13 轮检查。应提供自动化脚本（即本 skill-merger 的 `validate_merge.sh`）

### 对后续融合的建议

1. **模式选择要果断**：OOM 融合时在模式 A 和 D 之间犹豫过。最终选 A 是正确的，因为 OOM 是核心能力
2. **冲突检测要前置**：.gitignore 问题在第三轮才发现。应在融合一开始就检查
3. **文档同步很重要**：README.md 的更新容易被遗漏，应与 SKILL.md 同步修改
