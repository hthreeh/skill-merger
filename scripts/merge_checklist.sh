#!/bin/bash
# merge_checklist.sh — 生成融合检查清单
# 用法: bash merge_checklist.sh <源skill路径> <目标skill路径>

set -euo pipefail

SRC="${1:?用法: $0 <源skill> <目标skill>}"
DST="${2:?用法: $0 <源skill> <目标skill>}"

SRC="$(cd "$SRC" && pwd)"
DST="$(cd "$DST" && pwd)"

echo "=== 融合检查清单 ==="
echo ""

extract_desc() {
    awk '
    BEGIN { in_fm=0; in_desc=0; desc="" }
    /^---$/ { if(in_fm==0){in_fm=1;next}else{exit} }
    in_fm==1 {
        if ($0 ~ /^description:/) {
            in_desc=1
            sub(/^description:[ \t]*[>|]?[ \t]*/, "")
            desc=$0
        } else if (in_desc==1) {
            if ($0 ~ /^[a-zA-Z0-9_-]+:/ && $0 !~ /^[ \t]/) {
                in_desc=0
            } else {
                val=$0; sub(/^[ \t]+/, "", val)
                if (val != "") desc=desc (desc==""?"":" ") val
            }
        }
    }
    END {
        gsub(/^[ \t\047"]+|[ \t\047"]+$/, "", desc)
        print desc
    }' "$1"
}
echo "源: $SRC"
echo "目标: $DST"
echo ""

# 1. 脚本冲突检测
echo "--- 脚本冲突检测 ---"
if [ -d "$SRC/scripts" ]; then
    while IFS= read -r f; do
        [ -f "$f" ] || continue
        rel_path="${f#$SRC/}"
        target_f="$DST/$rel_path"
        
        if [ -f "$target_f" ]; then
            echo "⚠️  路径完全重叠: $rel_path"
            echo "   源: $f"
            echo "   目标: $target_f"
            if diff -q "$f" "$target_f" &>/dev/null; then
                echo "   → 内容相同，保留一个即可"
            else
                echo "   → 内容不同，需合并或重命名"
            fi
        fi
    done < <(find "$SRC/scripts" \( -name "*.sh" -o -name "*.py" \) -type f 2>/dev/null)
else
    echo "  (源无 scripts/ 目录)"
fi
echo ""

# 2. References 冲突检测
echo "--- References 冲突检测 ---"
if [ -d "$SRC/references" ]; then
    while IFS= read -r f; do
        [ -f "$f" ] || continue
        rel_path="${f#$SRC/}"
        target_f="$DST/$rel_path"
        
        if [ -f "$target_f" ]; then
            echo "⚠️  文档路径重叠: $rel_path"
            if diff -q "$f" "$target_f" &>/dev/null; then
                echo "   → 内容相同，保留一个"
            else
                echo "   → 内容不同，需合并或重命名"
            fi
        fi
    done < <(find "$SRC/references" -name "*.md" -type f 2>/dev/null)
else
    echo "  (源无 references/ 目录)"
fi
echo ""

# 3. 描述关键词重叠
echo "--- 描述关键词 ---"
src_desc=$(extract_desc "$SRC/SKILL.md" 2>/dev/null || echo "")
dst_desc=$(extract_desc "$DST/SKILL.md" 2>/dev/null || echo "")
echo "源: $src_desc"
echo "目标: $dst_desc"
echo ""

# 4. 模式建议
echo "--- 融合模式建议 ---"
if [ -d "$SRC/scripts" ]; then
    src_scripts=$(find "$SRC/scripts" \( -name "*.sh" -o -name "*.py" \) -type f 2>/dev/null | wc -l || echo 0)
else
    src_scripts=0
fi

if [ -d "$SRC/references" ]; then
    src_refs=$(find "$SRC/references" -name "*.md" -type f 2>/dev/null | wc -l || echo 0)
else
    src_refs=0
fi

if [ "$src_scripts" -gt 5 ] || [ "$src_refs" -gt 3 ]; then
    echo "模式 D（保留 sub-skill）：脚本=$src_scripts, references=$src_refs"
elif [ "$src_scripts" -eq 0 ] && [ "$src_refs" -gt 0 ]; then
    echo "模式 C（方法论注入）：无脚本，仅参考文档"
else
    echo "模式 A（分支插入）或 B（现有分支扩展）：脚本=$src_scripts, references=$src_refs"
fi
echo ""

echo "=== 清单完成 ==="
