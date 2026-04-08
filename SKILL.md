---
name: skill-merger
description: Guide for merging multiple skills into one. Use when consolidating skills, integrating sub-skills into a parent skill, or reorganizing skill directories. Covers pattern selection, script migration, reference reorganization, and quality validation. When the user wants to combine skills, absorb a skill into another, or restructure a skill repository, use this skill.
---

# Skill Merger

将多个 skill 融合为一个统一 skill 的方法论。覆盖模式选择、脚本迁移、引用重组和质量验证。

## 第 1 步：分析源 skill 和目标 skill

对每个源 skill，生成清单：

```
源 skill: <名称>
├── 核心能力（一句话描述）
├── 脚本清单: scripts/ 下所有文件
├── 参考文档: references/ 下所有文件
├── 模板/资产: assets/ 下所有文件
├── 触发关键词（从 description 提取）
└── 与目标 skill 的关系: 互补 / 重叠 / 方法论注入 / 独立领域
```

**工具**：运行 `scripts/analyze_skill.sh <path>` 自动生成清单。

### 重叠关系矩阵

对每个源 skill 与目标 skill 的每个分支做对比：

| 关系类型 | 特征 | 处理策略 |
|---------|------|---------|
| 完全互补 | 覆盖不同领域 | → 新增分支 |
| 部分重叠 | 有共同场景但粒度不同 | → 扩展现有分支 |
| 高度重叠 | 功能几乎相同 | → 放弃或仅提取差异 |
| 方法论注入 | 提供推理方法而非诊断能力 | → 注入 references |
| 独立领域 | 有完整体系且与主线正交 | → 保留为 sub-skill |

## 第 2 步：选择融合模式

根据第 1 步的分析，为每个源 skill 选择模式：

### 模式 A：分支插入

**适用**：源 skill 是独立领域，目标 skill 无覆盖。

```
目标 SKILL.md                    融合后 SKILL.md
├── 分支 A                      ├── 分支 A
├── 分支 B                      ├── 分支 B
└── 分支 C                      ├── 分支 C
                                └── 分支 D ← 新增
```

**操作**：
1. 在"总体分流"表中新增一行
2. 新增分支段落（编号顺延）
3. 迁移脚本到目标 `scripts/` 的对应子目录
4. 迁移 references 到目标 `references/<domain>/`

**实战案例**：OOM skill → os-troubleshooter 分支 F。详见 `references/case-studies.md`。

### 模式 B：现有分支扩展

**适用**：源 skill 增强目标 skill 已有的领域。

```
目标分支 E（简略）               融合后分支 E（扩展）
├── 基本工具列表                ├── 基本工具列表
└── 简单命令                    ├── 场景分类表
                                ├── 专项脚本引用
                                └── 参考文档链接
```

**操作**：
1. 扩展现有分支的内容，不新增分支编号
2. 补充场景分类和脚本引用
3. 更新"总体分流"表的描述

### 模式 C：方法论注入

**适用**：源 skill 提供方法论、推理框架，而非具体诊断能力。

```
目标 SKILL.md                   融合后 SKILL.md
├── 分支 X                      ├── 分支 X
└── 输出要求                    ├── 输出要求（增强）
                                └── references/rca/ ← 新增方法论
```

**操作**：
1. 不新增分支
2. 将方法论文档放入 `references/<method>/`
3. 在相关分支中引用该方法论
4. 可选：增强根因分析框架

### 模式 D：保留为 sub-skill

**适用**：源 skill 是独立领域且有完整体系，强行融合会导致主 skill 过度膨胀。

```
目标 skill/                     融合后目标 skill/
├── SKILL.md                    ├── SKILL.md
├── scripts/                    ├── scripts/
├── references/                 ├── references/
                                └── sub-skills/
                                    └── <源skill>/ ← 保留完整结构
```

**操作**：
1. 将源 skill 整体移入 `sub-skills/<name>/`
2. 在主 SKILL.md 中增加引用指针
3. 在主 SKILL.md 的"总体分流"表中增加 sub-skill 行
4. 更新 `.gitignore`（如需要）

**决策阈值**：
- 源 skill 脚本数 > 5 个 → 倾向模式 D
- 源 skill references > 3 个文件 → 倾向模式 D
- 源 skill 有独立测试/评估体系 → 倾向模式 D

### 模式选择决策树

```
源 skill 是否与目标 skill 的某个分支功能几乎相同？
├── 是 → 高度重叠，放弃融合或仅提取差异
└── 否 ↓
    源 skill 是否提供方法论/推理框架而非具体诊断能力？
    ├── 是 → 模式 C（方法论注入）
    └── 否 ↓
        源 skill 是否有完整独立体系（脚本>5，references>3，有测试）？
        ├── 是 → 模式 D（保留 sub-skill）
        └── 否 ↓
            目标 skill 是否已有相关分支？
            ├── 是 → 模式 B（现有分支扩展）
            └── 否 → 模式 A（分支插入）
```

## 第 3 步：执行融合

### 3.1 脚本迁移规则

| 规则 | 说明 |
|------|------|
| **统一前缀**：所有脚本放入目标 skill 的 `scripts/` 对应子目录 | 如 OOM 脚本放入 `scripts/vmcore/` 而非创建新目录 |
| **命名去重**：与现有脚本同名时，加领域前缀 | 如 `collect_basic_info.sh` → `collect_oom_info.sh` |
| **风格统一**：迁移后检查脚本风格是否与目标一致 | 错误处理、颜色输出、参数解析 |
| **依赖检查**：脚本使用的外部命令是否在目标 skill 的 `check_tools.sh` 中声明 | 补充缺失的依赖声明 |

**工具**：运行 `scripts/merge_checklist.sh <源> <目标>` 生成迁移清单。

### 3.2 References 重组规则

| 规则 | 说明 |
|------|------|
| **按领域分组**：创建 `references/<domain>/` 子目录 | 如 `references/oom/`、`references/rca/` |
| **保持文件名**：迁移后不改名，保持引用一致性 | 除非与现有文件冲突 |
| **冲突解决**：同名文件时对比内容，合并或保留一方 | 详见 `references/conflict-resolution.md` |
| **更新引用**：所有脚本和 SKILL.md 中的引用路径必须更新 | 使用 `scripts/validate_merge.sh` 验证 |

### 3.3 SKILL.md 扩展规则

| 规则 | 说明 |
|------|------|
| **行数控制**：融合后 SKILL.md < 500 行（skill-creator 规范） | 超限时将内容移至 references |
| **分支编号**：新分支编号顺延（A/B/C/D...），子阶段用 F1/F2/F3... | 保持编号体系一致 |
| **路由表**：每个新分支在"总体分流"表中有一行 | 列：类型、典型输入、首要工具 |
| **引用指针**：详细方法论放 references，SKILL.md 只保留引用 | 避免内联展开大段内容 |
| **描述更新**：更新 frontmatter description，覆盖新领域的触发关键词 | 避免"欠触发" |

## 第 4 步：冲突解决

融合后必须检查以下冲突：

### 脚本冲突
- 同名脚本内容是否一致？
- 不同名但功能是否重复？
- 脚本使用的输出目录命名是否冲突？

### 描述竞争
- 源 skill 的 description 中的关键词是否已被目标 skill 覆盖？
- 多个分支的触发关键词是否有重叠/竞争？
- 是否存在"近错过"场景（关键词相似但实际需要不同分支）？

### 引用失效
- 迁移后所有 `references/` 路径是否已更新？
- 脚本中引用的 references 路径是否已更新？
- SKILL.md 中引用的所有路径是否有效？

**工具**：运行 `scripts/validate_merge.sh <目标skill路径>` 自动检测。

## 第 5 步：质量验证

融合完成后，逐项检查：

- [ ] **SKILL.md 行数 < 500**：`wc -l SKILL.md`
- [ ] **所有引用路径有效**：逐一验证 `scripts/`、`references/`、`assets/` 下的文件存在
- [ ] **所有脚本语法正确**：`bash -n scripts/*.sh scripts/**/*.sh`
- [ ] **Python 脚本语法**：`python3 -m py_compile scripts/**/*.py`
- [ ] **frontmatter 有效**：name（kebab-case）、description（<1024 字符）
- [ ] **git 状态干净**：所有新文件已 add，无遗漏
- [ ] **.gitignore 更新**：新增的运行时输出目录已加入忽略
- [ ] **README.md 同步**：脚本列表、目录结构、使用示例已更新

**工具**：`scripts/validate_merge.sh` 自动执行前 4 项检查。

## 第 6 步：提交和文档

### git commit 规范

```
feat: 融合 <源skill名>，新增 <能力描述>

- 迁移脚本: <列表>
- 迁移参考文档: <列表>
- SKILL.md 更新: <具体变更>
- 新增/修改 references: <列表>
```

### README.md 同步更新

- [ ] 主要脚本列表新增迁移的脚本
- [ ] 目录结构更新
- [ ] 使用示例新增
- [ ] 验证状态更新（如适用）

## 资源索引

- 融合模式详解：`references/merge-patterns.md`
- 冲突解决策略：`references/conflict-resolution.md`
- 质量检查清单：`references/quality-checklist.md`
- 实战案例（OOM 融合）：`references/case-studies.md`
- 融合报告模板：`assets/merge-report-template.md`
