#!/bin/bash
# validate_merge.sh — 验证融合质量
# 用法: bash validate_merge.sh <目标skill路径>

set -euo pipefail

SKILL_PATH="${1:?用法: $0 <目标skill路径>}"
SKILL_PATH="$(cd "$SKILL_PATH" && pwd)"

RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; NC='\033[0m'

PASS=0; FAIL=0; WARN=0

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

check() {
    local desc="$1" result="$2"
    if [ "$result" = "0" ]; then
        echo -e "  ${GREEN}✅ $desc${NC}"
        PASS=$((PASS + 1))
    else
        echo -e "  ${RED}❌ $desc${NC}"
        FAIL=$((FAIL + 1))
    fi
}

warn() {
    echo -e "  ${YELLOW}⚠️  $1${NC}"
    WARN=$((WARN + 1))
}

echo "=== 融合质量验证 ==="
echo "路径: $SKILL_PATH"
echo ""

# 1. SKILL.md 行数
echo "[1/5] SKILL.md 行数"
if [ -f "$SKILL_PATH/SKILL.md" ]; then
    lines=$(wc -l < "$SKILL_PATH/SKILL.md")
    echo "  行数: $lines"
    if [ "$lines" -le 500 ]; then
        check "<= 500 行" "0"
    else
        check "<= 500 行" "1"
        warn "建议：将详细内容移至 references/"
    fi
else
    check "SKILL.md 存在" "1"
fi
echo ""

# 2. 引用路径验证
echo "[2/5] 引用路径验证"
if [ -f "$SKILL_PATH/SKILL.md" ]; then
    total=0; valid=0; invalid=0
    # 提取所有 references/ 和 scripts/ 引用
    while IFS= read -r path; do
        # 清理路径，去除多余字符及 Markdown 锚点 (#xxx)
        path=$(echo "$path" | sed 's/[`"'\'' ]*$//; s/#.*$//')
        full="$SKILL_PATH/$path"
        total=$((total + 1))
        if [ -f "$full" ]; then
            valid=$((valid + 1))
        else
            invalid=$((invalid + 1))
            echo "  ❌ $path 不存在"
        fi
    done < <(awk '/^```/{f=!f; next} !f{print}' "$SKILL_PATH/SKILL.md" | grep -oE '(references|scripts)/[^[:space:]`"'\''|)]+' | sort -u)
    echo "  有效: $valid / $total"
    if [ "$invalid" -eq 0 ] && [ "$total" -gt 0 ]; then
        check "所有引用路径有效" "0"
    elif [ "$total" -eq 0 ]; then
        warn "SKILL.md 中未找到 references/scripts 引用"
    else
        check "所有引用路径有效" "1"
    fi
else
    check "SKILL.md 存在" "1"
fi
echo ""

# 3. 脚本语法
echo "[3/5] 脚本语法"
if [ -d "$SKILL_PATH/scripts" ]; then
    sh_pass=0; sh_fail=0
    while IFS= read -r f; do
        if bash -n "$f" 2>/dev/null; then
            sh_pass=$((sh_pass + 1))
        else
            sh_fail=$((sh_fail + 1))
            echo "  ❌ $(basename "$f")"
        fi
    done < <(find "$SKILL_PATH/scripts" -type f -name "*.sh" 2>/dev/null)

    py_pass=0; py_fail=0
    while IFS= read -r f; do
        export PYTHONDONTWRITEBYTECODE=1
        if python3 -m py_compile "$f" 2>/dev/null; then
            py_pass=$((py_pass + 1))
        else
            py_fail=$((py_fail + 1))
            echo "  ❌ $(basename "$f")"
        fi
    done < <(find "$SKILL_PATH/scripts" -type f -name "*.py" 2>/dev/null)

    total_sh=$((sh_pass + sh_fail))
    total_py=$((py_pass + py_fail))
    echo "  Bash: $sh_pass / $total_sh 通过"
    echo "  Python: $py_pass / $total_py 通过"
    if [ "$sh_fail" -eq 0 ] && [ "$py_fail" -eq 0 ]; then
        check "所有脚本语法正确" "0"
    else
        check "所有脚本语法正确" "1"
    fi
else
    warn "无 scripts/ 目录"
fi
echo ""

# 4. Frontmatter 有效性
echo "[4/5] Frontmatter 有效性"
if [ -f "$SKILL_PATH/SKILL.md" ]; then
    # 更健壮的解析 frontmatter
    name=$(extract_name "$SKILL_PATH/SKILL.md")
    desc=$(extract_desc "$SKILL_PATH/SKILL.md")

    echo "  name: ${name:-未知}"
    echo "  description 长度: ${#desc} 字符"

    # name 检查
    if [ -n "$name" ]; then
        if echo "$name" | grep -qE '^[a-z][a-z0-9-]*$'; then
            check "name 为 kebab-case" "0"
        else
            check "name 为 kebab-case: $name" "1"
        fi
    else
        check "name 存在" "1"
    fi

    # description 检查
    if [ "${#desc}" -le 1024 ]; then
        check "description < 1024 字符" "0"
    else
        check "description < 1024 字符 (${#desc})" "1"
    fi
else
    check "SKILL.md 存在" "1"
fi
echo ""

# 5. 依赖声明一致性
echo "[5/5] 依赖声明一致性"
if [ -f "$SKILL_PATH/scripts/check_tools.sh" ]; then
    check "存在 scripts/check_tools.sh" "0"
else
    warn "缺失 scripts/check_tools.sh - 强烈建议将新增依赖在此声明"
fi
echo ""

# 汇总
echo "=== 汇总 ==="
echo -e "通过: ${GREEN}$PASS${NC}  失败: ${RED}$FAIL${NC}  警告: ${YELLOW}$WARN${NC}"
echo ""

if [ "$FAIL" -eq 0 ]; then
    echo -e "${GREEN}✅ 所有检查通过${NC}"
    exit 0
else
    echo -e "${RED}❌ $FAIL 项检查失败，请修复后重新提交${NC}"
    exit 1
fi
