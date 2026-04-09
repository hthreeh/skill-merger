#!/usr/bin/env python3
"""diff_structure.py — 对比两个 skill 的目录结构差异"""

import os
import sys
import filecmp
from pathlib import Path

def walk_error_handler(e):
    print(f"⚠️  警告: os.walk 枚举目录时发生错误: {e}", file=sys.stderr)


def get_structure(root_path: str) -> dict:
    """获取目录结构"""
    result = {"files": [], "dirs": []}
    for dirpath, dirnames, filenames in os.walk(root_path, onerror=walk_error_handler):
        rel = os.path.relpath(dirpath, root_path)
        if rel != ".":
            result["dirs"].append(rel)
        for f in filenames:
            if not f.startswith("."):
                full = os.path.join(rel, f) if rel != "." else f
                result["files"].append(full)
    return result


def main():
    if len(sys.argv) < 3:
        print("用法: python3 diff_structure.py <skill1路径> <skill2路径>")
        sys.exit(1)

    skill1 = sys.argv[1]
    skill2 = sys.argv[2]

    if not os.path.isdir(skill1):
        print(f"❌ 目录不存在: {skill1}")
        sys.exit(1)
    if not os.path.isdir(skill2):
        print(f"❌ 目录不存在: {skill2}")
        sys.exit(1)

    s1 = get_structure(skill1)
    s2 = get_structure(skill2)

    print(f"=== 目录结构对比 ===")
    print(f"源: {skill1}")
    print(f"目标: {skill2}")
    print()

    # 脚本对比
    s1_scripts = {f for f in s1["files"] if f.startswith("scripts/")}
    s2_scripts = {f for f in s2["files"] if f.startswith("scripts/")}

    print(f"--- 脚本 ({len(s1_scripts)} vs {len(s2_scripts)}) ---")
    only_src = s1_scripts - s2_scripts
    only_dst = s2_scripts - s1_scripts
    common_scripts = s1_scripts & s2_scripts

    if common_scripts:
        print(f"  共有: {len(common_scripts)} 个")
        for f in sorted(common_scripts):
            print(f"    ✅ {f}")
    if only_src:
        print(f"  仅源: {len(only_src)} 个")
        for f in sorted(only_src):
            print(f"    → {f}")
    if only_dst:
        print(f"  仅目标: {len(only_dst)} 个")
        for f in sorted(only_dst):
            print(f"    ← {f}")
    print()

    # References 对比
    s1_refs = {f for f in s1["files"] if f.startswith("references/")}
    s2_refs = {f for f in s2["files"] if f.startswith("references/")}

    print(f"--- 参考文档 ({len(s1_refs)} vs {len(s2_refs)}) ---")
    only_src = s1_refs - s2_refs
    only_dst = s2_refs - s1_refs
    common_refs = s1_refs & s2_refs

    if common_refs:
        print(f"  共有: {len(common_refs)} 个")
        for f in sorted(common_refs):
            print(f"    ✅ {f}")
    if only_src:
        print(f"  仅源: {len(only_src)} 个")
        for f in sorted(only_src):
            print(f"    → {f}")
    if only_dst:
        print(f"  仅目标: {len(only_dst)} 个")
        for f in sorted(only_dst):
            print(f"    ← {f}")

    # Assets 对比
    s1_assets = {f for f in s1["files"] if f.startswith("assets/")}
    s2_assets = {f for f in s2["files"] if f.startswith("assets/")}

    if s1_assets or s2_assets:
        print()
        print(f"--- 资产/模板 ({len(s1_assets)} vs {len(s2_assets)}) ---")
        only_src = s1_assets - s2_assets
        only_dst = s2_assets - s1_assets
        common_assets = s1_assets & s2_assets

        if common_assets:
            print(f"  共有: {len(common_assets)} 个")
            for f in sorted(common_assets):
                print(f"    ✅ {f}")
        if only_src:
            print(f"  仅源: {len(only_src)} 个")
            for f in sorted(only_src):
                print(f"    → {f}")
        if only_dst:
            print(f"  仅目标: {len(only_dst)} 个")
            for f in sorted(only_dst):
                print(f"    ← {f}")

    # 根目录特殊文件对比 (.gitignore 等)
    s1_roots = {f for f in s1["files"] if not "/" in f and not "\\" in f and f != "SKILL.md"}
    s2_roots = {f for f in s2["files"] if not "/" in f and not "\\" in f and f != "SKILL.md"}
    
    important_roots = {"README.md", ".gitignore"}
    common_roots = (s1_roots & s2_roots) & important_roots
    if common_roots:
        print()
        print(f"--- 根目录关键文件 ---")
        for f in sorted(common_roots):
            p1 = os.path.join(skill1, f)
            p2 = os.path.join(skill2, f)
            try:
                if not filecmp.cmp(p1, p2, shallow=False):
                    print(f"  ⚠️  检测到基础配置文件存在内容差异: {f}，请人工合并其内容")
                else:
                    print(f"  ✅ 基础配置文件内容一致: {f}")
            except Exception as e:
                print(f"  ⚠️  检测到基础配置文件 {f}，但比对时出错: {e}")
    # 融合建议
    print()
    print(f"--- 融合建议 ---")
    new_scripts = s1_scripts - s2_scripts
    new_refs = s1_refs - s2_refs

    if new_scripts:
        print(f"  需迁移 {len(new_scripts)} 个脚本")
    if new_refs:
        print(f"  需迁移 {len(new_refs)} 个参考文档")
    
    common_assets = s1_assets & s2_assets
    total_common = len(common_scripts) + len(common_refs) + len(common_assets)
    if total_common > 0:
        print(f"  {total_common} 个文件需要冲突检测")


if __name__ == "__main__":
    main()
