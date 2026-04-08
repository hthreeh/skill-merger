# 质量检查清单

融合完成后，逐项检查以下项目。

---

## 必填检查

### 1. SKILL.md 行数

```bash
wc -l SKILL.md
```

- [ ] **行数 < 500**（skill-creator 规范）
- 如果超限：将详细内容移至 references/，SKILL.md 只保留引用指针

### 2. 引用路径有效性

```bash
# 提取 SKILL.md 中所有 references/ 和 scripts/ 引用
grep -oP '(references|scripts)/[^\s`"]+' SKILL.md | sort -u | while read path; do
    [ -f "$path" ] && echo "✅ $path" || echo "❌ $path 不存在"
done
```

- [ ] 所有引用路径有效（文件存在）
- [ ] 无 404 引用

### 3. 脚本语法

```bash
# Bash 脚本
for f in scripts/*.sh scripts/**/*.sh; do
    bash -n "$f" 2>&1 && echo "✅ $f" || echo "❌ $f"
done

# Python 脚本
python3 -m py_compile scripts/**/*.py
```

- [ ] 所有 .sh 脚本语法正确
- [ ] 所有 .py 脚本语法正确

### 4. Frontmatter 有效性

```bash
# 检查 name（kebab-case）
# 检查 description（<1024 字符）
python3 -c "
import yaml, sys
with open('SKILL.md') as f:
    # 解析 frontmatter
    content = f.read()
    fm = content.split('---')[1]
    data = yaml.safe_load(fm)
    name = data.get('name', '')
    desc = data.get('description', '')
    assert '-' in name or len(name) > 0, f'name 应为 kebab-case: {name}'
    assert len(desc) < 1024, f'description 超限: {len(desc)} 字符'
    print(f'✅ name={name}, description={len(desc)} 字符')
"
```

- [ ] name 为 kebab-case
- [ ] description < 1024 字符
- [ ] 仅包含允许的字段（name, description）

### 5. git 状态

```bash
git status --short
```

- [ ] 所有新文件已 `git add`
- [ ] 无遗漏文件
- [ ] 无不需要的文件（如临时文件、测试输出）

---

## 建议检查

### 6. .gitignore 更新

- [ ] 新增的运行时输出目录已加入忽略
- [ ] 源 skill 的忽略规则已合并
- [ ] 无冲突的忽略规则

### 7. README.md 同步

- [ ] 主要脚本列表已更新
- [ ] 目录结构描述已更新
- [ ] 使用示例新增（如适用）
- [ ] 验证状态更新（如适用）

### 8. 脚本风格一致性

- [ ] 颜色输出风格统一
- [ ] 错误处理风格统一（set -e / || true）
- [ ] 参数解析风格统一（getopts / 位置参数）
- [ ] 输出格式一致（[INFO] vs ℹ️）

### 9. 分支平衡

- [ ] 各分支的内容量大致均衡（无一个分支占 50% 以上）
- [ ] 无分支过于简略（< 20 行，可能不需要独立分支）
- [ ] 无分支过于冗长（> 100 行，应拆分到 references）

### 10. 描述触发率

```bash
# 手动测试：使用 5-10 个查询测试 description 是否触发正确分支
# 或使用 skill-creator 的 run_eval.py 自动化测试
```

- [ ] 预期触发词能正确路由
- [ ] 近错过案例不会误路由
- [ ] 无描述过于宽泛导致误触发

---

## 自动化验证

运行 `scripts/validate_merge.sh <目标skill路径>` 自动执行必填检查 1-4 项。

### 预期输出

```
=== 融合质量验证 ===

[1/4] SKILL.md 行数: 487  ✅ (< 500)
[2/4] 引用路径验证: 39/39  ✅
[3/4] 脚本语法: 21/21  ✅
[4/4] Frontmatter: name=skill-name, desc=856 chars  ✅

✅ 所有检查通过
```

### 失败输出

```
=== 融合质量验证 ===

[1/4] SKILL.md 行数: 623  ❌ (> 500)
    建议：将分支 G/H/I 的内容移至 references/
[2/4] 引用路径验证: 37/39  ❌
    ❌ references/oom/kernel-source-analysis.md 不存在
    ❌ references/rca/reasoning.md 不存在
[3/4] 脚本语法: 20/21  ❌
    ❌ scripts/vmcore/system_oom.sh: line 45: syntax error
[4/4] Frontmatter: name=skill-name, desc=1056 chars  ❌ (> 1024)

❌ 4 项检查失败，请修复后重新提交
```
