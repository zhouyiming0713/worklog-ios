#!/usr/bin/env python3
"""离线静态校验：不依赖 Xcode，提前抓出最常见的工程错误。"""
import json
import plistlib
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
errors = []


def scan_swift_balanced(path: Path):
    """字符扫描器：正确处理字符串字面量、转义与插值，避免误报。"""
    src = path.read_text(encoding="utf-8")
    stack = []
    pairs = {")": "(", "]": "[", "}": "{"}
    i = 0
    n = len(src)
    in_line_comment = False
    in_block_comment = False
    in_string = False
    in_multiline = False
    while i < n:
        c = src[i]
        nxt = src[i + 1] if i + 1 < n else ""
        if in_multiline:
            if src.startswith('"""', i):
                in_multiline = False
                i += 3
                continue
            i += 1
            continue
        if in_line_comment:
            if c == "\n":
                in_line_comment = False
            i += 1
            continue
        if in_block_comment:
            if c == "*" and nxt == "/":
                in_block_comment = False
                i += 2
                continue
            i += 1
            continue
        if in_string:
            if c == "\\":
                i += 2
                continue
            if c == '"':
                in_string = False
            i += 1
            continue
        if c == "/" and nxt == "/":
            in_line_comment = True
            i += 2
            continue
        if c == "/" and nxt == "*":
            in_block_comment = True
            i += 2
            continue
        if src.startswith('"""', i):
            in_multiline = True
            i += 3
            continue
        if c == '"':
            in_string = True
            i += 1
            continue
        if c in "([{":
            stack.append((c, i))
        elif c in ")]}":
            if not stack or stack[-1][0] != pairs[c]:
                errors.append(f"{path.name}: 括号不匹配 {c} at {i}")
                return
            stack.pop()
        i += 1
    if stack:
        errors.append(f"{path.name}: 未闭合 {stack[-1][0]} at {stack[-1][1]}")


def main():
    plist = ROOT / "WorkLog" / "Info.plist"
    try:
        with plist.open("rb") as f:
            info = plistlib.load(f)
        for key in ("CFBundleDisplayName", "CFBundleIdentifier", "UILaunchScreen",
                    "UIApplicationSceneManifest", "UIRequiredDeviceCapabilities"):
            if key not in info:
                errors.append(f"Info.plist 缺少 {key}")
    except Exception as e:
        errors.append(f"Info.plist 解析失败: {e}")

    icon = ROOT / "WorkLog" / "Assets.xcassets" / "AppIcon.appiconset" / "icon-1024.png"
    if not icon.exists():
        errors.append("缺少 1024 图标")
    else:
        try:
            from PIL import Image
            im = Image.open(icon)
            if im.size != (1024, 1024):
                errors.append(f"图标尺寸错误: {im.size}")
            if im.mode == "RGBA" and im.getextrema()[3][0] < 255:
                errors.append("图标含 alpha 通道，iOS 图标必须不透明")
        except ImportError:
            pass

    for j in (ROOT / "WorkLog" / "Assets.xcassets").rglob("Contents.json"):
        try:
            json.loads(j.read_text(encoding="utf-8"))
        except Exception as e:
            errors.append(f"{j.name} JSON 非法: {e}")

    for s in (ROOT / "WorkLog").glob("*.swift"):
        scan_swift_balanced(s)

    yml = (ROOT / "project.yml").read_text(encoding="utf-8")
    if "schemes:" not in yml or "WorkLog:" not in yml:
        errors.append("project.yml 缺少 schemes 定义")
    ci = (ROOT / ".gitlab-ci.yml").read_text(encoding="utf-8")
    for token in ("macos-", "saas-macos", "xcodegen generate", "WorkLog-unsigned.ipa"):
        if token not in ci:
            errors.append(f".gitlab-ci.yml 缺少 {token}")

    required = ["WorkLogApp.swift", "ContentView.swift", "Models.swift", "Store.swift",
                "NotificationManager.swift", "XLSXWriter.swift", "ZipWriter.swift"]
    for name in required:
        if not (ROOT / "WorkLog" / name).exists():
            errors.append(f"缺少源码 {name}")

    if errors:
        print("FAIL")
        for e in errors:
            print(" -", e)
        sys.exit(1)
    print("OK: iOS 工程静态检查通过")


if __name__ == "__main__":
    main()
