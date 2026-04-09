
# utils.sh — 共享辅助函数 (提取 YAML Frontmatter 元数据)

extract_name() {
    awk '
    BEGIN { in_fm=0; name="" }
    /^---[ \t]*$/ { if(in_fm==0){in_fm=1;next}else{exit} }
    in_fm==1 && /^name:/ { sub(/^name:[ \t]*/, ""); gsub(/^[ \047"]+|[ \047"]+$/, ""); name=$0; exit }
    END { print name }
    ' "$1"
}

extract_desc() {
    awk '
    BEGIN { in_fm=0; in_desc=0; desc="" }
    /^---[ \t]*$/ { if(in_fm==0){in_fm=1;next}else{exit} }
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
