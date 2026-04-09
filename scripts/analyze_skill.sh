#!/bin/bash
# analyze_skill.sh — 分析 skill 结构，生成融合清单
# 用法: bash analyze_skill.sh <skill路径>

set -euo pipefail

SKILL_PATH="${1:-.}"
SKILL_PATH="$(cd "$SKILL_PATH" && pwd)"

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; CYAN='\033[0;36m'; NC='\033[0m'

echo -e "${CYAN}=== Skill 分析清单 ===${NC}"
echo ""
echo "路径: $SKILL_PATH"
echo ""

# 提取 name 和 description
extract_name() {
    awk '
    BEGIN { in_fm=0; name="" }
    /^---$/ { if(in_fm==0){in_fm=1;next}else{exit} }
    in_fm==1 && /^name:/ { sub(/^name:[ \t]*/, ""); gsub(/^[ \047"]+|[ \047"]+$/, ""); name=$0; exit }
    END { print name }
    ' "$1"
}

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

# 1. 基本信息
echo -e "${GREEN}[1] 基本信息${NC}"
if [ -f "$SKILL_PATH/SKILL.md" ]; then
    name=$(extract_name "$SKILL_PATH/SKILL.md")
    desc=$(extract_desc "$SKILL_PATH/SKILL.md")
    lines=$(wc -l < "$SKILL_PATH/SKILL.md")
    echo "  名称: ${name:-未知}"
    echo "  描述: ${desc:-未知}"
    echo "  SKILL.md 行数: $lines"
    if [ "$lines" -gt 500 ]; then
        echo -e "  ${YELLOW}⚠️  超限 (>500)，建议拆分${NC}"
    else
        echo -e "  ${GREEN}✅ 符合 <500 行规范${NC}"
    fi
else
    echo -e "  ${RED}❌ 无 SKILL.md${NC}"
fi
echo ""

# 2. 脚本清单
echo -e "${GREEN}[2] 脚本清单${NC}"
script_count=0
if [ -d "$SKILL_PATH/scripts" ]; then
    while IFS= read -r f; do
        size=$(wc -c < "$f" 2>/dev/null || echo "?")
        echo "  📄 $(basename "$f")  ($size bytes)"
        script_count=$((script_count + 1))
    done < <(find "$SKILL_PATH/scripts" \( -name "*.sh" -o -name "*.py" \) -type f 2>/dev/null | sort)
else
    echo "  (无 scripts/ 目录)"
fi
echo "  合计: $script_count 个脚本"
echo ""

# 3. References 清单
echo -e "${GREEN}[3] 参考文档清单${NC}"
ref_count=0
if [ -d "$SKILL_PATH/references" ]; then
    while IFS= read -r f; do
        lines=$(wc -l < "$f" 2>/dev/null || echo "?")
        echo "  📖 $(echo "$f" | sed "s|$SKILL_PATH/references/||")  ($lines 行)"
        ref_count=$((ref_count + 1))
    done < <(find "$SKILL_PATH/references" -name "*.md" 2>/dev/null | sort)
else
    echo "  (无 references/ 目录)"
fi
echo "  合计: $ref_count 个文档"
echo ""

# 4. Assets 清单
echo -e "${GREEN}[4] 资产/模板清单${NC}"
asset_count=0
if [ -d "$SKILL_PATH/assets" ]; then
    while IFS= read -r f; do
        echo "  📎 $(basename "$f")"
        asset_count=$((asset_count + 1))
    done < <(find "$SKILL_PATH/assets" -type f 2>/dev/null | sort)
else
    echo "  (无 assets/ 目录)"
fi
echo "  合计: $asset_count 个文件"
echo ""

# 5. 触发关键词
echo -e "${GREEN}[5] 触发关键词${NC}"
if [ -f "$SKILL_PATH/SKILL.md" ]; then
    # 从 description 中提取关键词（完整支持多行 YAML 语法）
    desc=$(extract_desc "$SKILL_PATH/SKILL.md")
    echo "  描述: $desc"
    echo "  长度: ${#desc} 字符"
    if [ "${#desc}" -gt 1024 ]; then
        echo -e "  ${RED}❌ 超限 (>1024)${NC}"
    else
        echo -e "  ${GREEN}✅ 符合 <1024 字符规范${NC}"
    fi
fi
echo ""

# 6. 融合建议
echo -e "${GREEN}[6] 融合建议${NC}"
if [ "$script_count" -gt 5 ] || [ "$ref_count" -gt 3 ]; then
    echo -e "  ${YELLOW}脚本=$script_count, references=$ref_count → 倾向模式 D（保留 sub-skill）${NC}"
    echo "  或模式 A（分支插入），如果该领域是核心诊断能力"
elif [ "$script_count" -eq 0 ] && [ "$ref_count" -gt 0 ]; then
    echo -e "  ${CYAN}无脚本，仅有参考文档 → 倾向模式 C（方法论注入）${NC}"
else
    echo -e "  ${CYAN}规模适中 → 倾向模式 A（分支插入）或 B（现有分支扩展）${NC}"
fi
echo ""
echo -e "${CYAN}=== 分析完成 ===${NC}"
