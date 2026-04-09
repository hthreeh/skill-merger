# Skill Merger

> 将多个 skill 融合为一个统一 skill 的方法论与工具集。

基于 [Claude Code skill-creator](https://github.com/anthropics/skills/tree/main/skills/skill-creator) 的方法论，结合 `linux-oom-analyzer` → `os-troubleshooter` 的实战经验，提供结构化的 skill 融合流程。

## 为什么需要这个 skill

当你在以下场景时需要使用：

- **合并多个 skill**：多个独立 skill 功能重叠或互补，需要统一入口
- **吸收子 skill**：将独立 skill 融入主 skill，作为其一个分支
- **重组 skill 仓库**：重新组织 skill 的目录结构和引用关系
- **质量验证**：融合后验证 SKILL.md 行数、引用路径、脚本语法等

## 快速开始

### 1. 分析源 skill

```bash
bash scripts/analyze_skill.sh <源skill路径>
```

生成源 skill 的脚本清单、参考文档清单、触发关键词和融合建议。

### 2. 检测冲突

```bash
bash scripts/merge_checklist.sh <源skill路径> <目标skill路径>
```

自动检测同名脚本、同名参考文档、描述关键词重叠等冲突。

### 3. 对比目录差异

```bash
python3 scripts/diff_structure.py <源skill路径> <目标skill路径>
```

直观对比两个 skill 的脚本和参考文档差异。

### 4. 验证融合结果

```bash
bash scripts/validate_merge.sh <目标skill路径>
```

自动检查 SKILL.md 行数、引用路径有效性、脚本语法、frontmatter 有效性。

## 4 种融合模式

| 模式 | 适用场景 | 实例 |
|------|---------|------|
| **A. 分支插入** | 源 skill 是独立领域，目标无覆盖 | OOM → os-troubleshooter 分支 F |
| **B. 现有分支扩展** | 源 skill 增强目标已有领域 | network → 分支 E 升级 |
| **C. 方法论注入** | 源 skill 提供推理方法而非诊断能力 | RCA → references/rca/ |
| **D. 保留 sub-skill** | 源 skill 有完整独立体系 | Docker → sub-skills/ |

### 决策树

```
源 skill 是否与目标某个分支功能几乎相同？
├── 是 → 放弃或仅提取差异
└── 否 ↓
    是否提供方法论/推理框架？
    ├── 是 → 模式 C
    └── 否 ↓
        是否有完整独立体系（脚本>5, refs>3）？
        ├── 是 → 模式 D
        └── 否 ↓
            目标是否已有相关分支？
            ├── 是 → 模式 B
            └── 否 → 模式 A
```

## 目录结构

```
skill-merger/
├── SKILL.md                    — 融合流程入口（231 行）
├── scripts/
│   ├── analyze_skill.sh        — 分析源 skill 结构
│   ├── merge_checklist.sh      — 生成冲突检测清单
│   ├── validate_merge.sh       — 验证融合质量
│   ├── diff_structure.py       — 对比两个 skill 的目录差异
│   ├── utils.sh                — 跨脚本的 YAML 描述提取挂载库
│   └── test_self.sh            — 本项目能力的防御性重构自动化检查
├── references/
│   ├── merge-patterns.md       — 4 种融合模式详解 + 决策树
│   ├── conflict-resolution.md  — 脚本/描述/引用/目录/风格冲突策略
│   ├── quality-checklist.md    — 融合质量检查清单 + 自动化验证输出示例
│   └── case-studies.md         — OOM 融合全过程实战案例
└── assets/
    ├── merge-report-template.md — 融合报告模板
    └── logging-template.md      — 通用诊断执行日志挂载模板
```

## 实战案例

[case-studies.md](references/case-studies.md) 详细记录了 `linux-oom-analyzer` 融合到 `os-troubleshooter` 的全过程：

- 5 个脚本迁移到 `scripts/vmcore/`
- 5 个 references 迁移到 `references/oom/`
- SKILL.md 新增分支 F（150 行）
- 发现并修复 3 个隐藏问题（.gitignore 误匹配、管道符转义不一致、参数说明缺失）

## 相关项目

- [os-troubleshooter](https://github.com/hthreeh/linux-osproblem-skill) — Linux OS 故障诊断 skill（已融合 OOM）
- [anthropics/skills](https://github.com/anthropics/skills) — Claude Code 官方 skill 仓库


