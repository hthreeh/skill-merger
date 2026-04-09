#!/bin/bash
# test_self.sh — 项目自检测集
# 用法: bash test_self.sh

set -e

echo "=== 执行自我验证 (Self-Test) ==="
cd "$(dirname "$0")/.."

echo "1. 执行 validate_merge 验证自身"
bash scripts/validate_merge.sh .

echo "2. 执行 analyze_skill 抽取自身元数据"
bash scripts/analyze_skill.sh .

echo "3. 执行 diff_structure 与自身比对"
python3 scripts/diff_structure.py . .

echo "=== ✅ 全部自检通过 ==="
