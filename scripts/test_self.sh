#!/bin/bash
# test_self.sh — 项目自检测集
# 用法: bash test_self.sh

set -e

echo "=== 执行自我验证 (Self-Test) ==="
cd "$(dirname "$0")/.."

echo "1. 执行 validate_merge 验证自身"
val_out=$(bash scripts/validate_merge.sh .)
echo "$val_out"
if echo "$val_out" | grep -q '❌'; then
    echo "❌ 严重错误：validate_merge 发生假报警阳性！"
    exit 1
fi

echo "2. 执行 analyze_skill 抽取自身元数据"
ana_out=$(bash scripts/analyze_skill.sh .)
echo "$ana_out"
if ! echo "$ana_out" | grep -q 'Guide for merging multiple skills'; then
    echo "❌ 严重错误：analyze_skill 遗失了YAML描述解析能力！"
    exit 1
fi

echo "3. 执行 diff_structure 与自身比对"
python3 scripts/diff_structure.py . . > /dev/null

echo "=== ✅ 全部自检通过 ==="
