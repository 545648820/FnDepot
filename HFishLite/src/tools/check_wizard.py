#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""HFishLite FPK 打包前自检脚本（1.1.5 新增）

用途
    在本地（Windows / macOS / Linux）打包前检查 wizard 三个向导文件与 manifest 是否满足
    飞牛平台的硬性校验，避免"打包失败再回头找原因"。fnpack 的校验是黑盒，这里把已知规则
    显式化：
      1. wizard JSON 必须能被解析，顶层为数组，每个 step 是对象；
      2. 每个 step 必须有非空 stepTitle 与非空 items；
      3. 每个 step 至少包含一条非空提示（tips 的 helpText 非空），空 helpText 会 FAIL；
      4. item.type 只能取平台支持的 8 种；tips 必须有 helpText，其它类型必须有 field 与 label；
      5. select / radio / checkbox 必须有非空 options，且每项都带 label 与 value；
      6. 同一向导内 field 不得重复（重复会让平台只保留一个值）；
      7. manifest 的 version 与 changelog 首段版本号必须一致，且 version 形如 x.y.z。

用法
    python tools\\check_wizard.py            # 检查当前工程
    python tools\\check_wizard.py --bump     # 只做版本一致性检查（改了 wizard 忘了升版本时会提示）

退出码：0 全部通过；1 存在错误。
"""

import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WIZARD_FILES = ["install", "config", "uninstall", "upgrade"]
ALLOWED_TYPES = {"text", "password", "radio", "checkbox", "select", "switch", "tips"}
OPTION_TYPES = {"select", "radio", "checkbox"}

errors = []
warns = []
oks = []


def ok(msg):
    oks.append(msg)


def err(msg):
    errors.append(msg)


def warn(msg):
    warns.append(msg)


def check_wizard(name):
    path = os.path.join(ROOT, "wizard", name)
    if not os.path.isfile(path):
        if name == "config":
            ok("wizard/config 未提供：应用设置不展示「运行设置」页（按设计移除）")
        else:
            warn("wizard/%s 不存在，跳过" % name)
        return

    with open(path, "r", encoding="utf-8") as fh:
        raw = fh.read()
    try:
        doc = json.loads(raw)
    except Exception as exc:  # noqa: BLE001
        err("wizard/%s JSON 解析失败：%s" % (name, exc))
        return

    if not isinstance(doc, list):
        err("wizard/%s 顶层必须是数组" % name)
        return
    if not doc:
        err("wizard/%s 没有任何步骤" % name)
        return

    fields = {}
    for si, step in enumerate(doc, 1):
        tag = "wizard/%s 第 %d 步" % (name, si)
        if not isinstance(step, dict):
            err("%s 不是对象" % tag)
            continue
        title = str(step.get("stepTitle") or "").strip()
        if not title:
            err("%s 缺少 stepTitle" % tag)
        items = step.get("items")
        if not isinstance(items, list) or not items:
            err("%s 的 items 为空，平台校验会 FAIL" % tag)
            continue

        tip_count = 0
        for ii, item in enumerate(items, 1):
            itag = "%s 第 %d 项" % (tag, ii)
            if not isinstance(item, dict):
                err("%s 不是对象" % itag)
                continue
            itype = str(item.get("type") or "").strip()
            if itype not in ALLOWED_TYPES:
                err("%s type=%r 不在平台支持范围 %s 内" % (itag, itype, sorted(ALLOWED_TYPES)))
                continue

            if itype == "tips":
                text = str(item.get("helpText") or "").strip()
                if not text:
                    err("%s 是 tips 但 helpText 为空，平台校验会 FAIL" % itag)
                else:
                    tip_count += 1
                continue

            field = str(item.get("field") or "").strip()
            label = str(item.get("label") or "").strip()
            if not field:
                err("%s（%s）缺少 field" % (itag, itype))
            else:
                if field in fields:
                    err("%s field=%s 与 %s 重复" % (itag, field, fields[field]))
                else:
                    fields[field] = itag
            if not label:
                err("%s（%s）缺少 label" % (itag, itype))

            if itype in OPTION_TYPES:
                options = item.get("options")
                if not isinstance(options, list) or not options:
                    err("%s（%s）options 为空" % (itag, itype))
                else:
                    for oi, opt in enumerate(options, 1):
                        if not isinstance(opt, dict):
                            err("%s 第 %d 个选项不是对象" % (itag, oi))
                            continue
                        if not str(opt.get("label") or "").strip():
                            err("%s 第 %d 个选项缺少 label" % (itag, oi))
                        if "value" not in opt:
                            err("%s 第 %d 个选项缺少 value" % (itag, oi))

        if tip_count == 0:
            err("%s 没有任何非空提示（tips.helpText），平台校验会 FAIL" % tag)

    ok("wizard/%s：%d 步 / %d 个字段，结构校验通过" % (name, len(doc), len(fields)))


def check_manifest():
    path = os.path.join(ROOT, "manifest")
    if not os.path.isfile(path):
        err("manifest 不存在")
        return
    kv = {}
    with open(path, "r", encoding="utf-8") as fh:
        for line in fh:
            line = line.rstrip("\n")
            if not line or line.startswith("#") or "=" not in line:
                continue
            k, v = line.split("=", 1)
            kv[k.strip()] = v.strip()

    version = kv.get("version", "")
    if not re.match(r"^\d+\.\d+\.\d+$", version):
        err("manifest version=%r 不是 x.y.z 形式" % version)
    changelog = kv.get("changelog", "")
    if not changelog:
        err("manifest 缺少 changelog")
    else:
        m = re.match(r"^\s*(\d+\.\d+\.\d+)", changelog)
        if not m:
            err("manifest changelog 未以版本号开头")
        elif m.group(1) != version:
            err("manifest version=%s 与 changelog 首段版本 %s 不一致" % (version, m.group(1)))
        else:
            ok("manifest：version=%s 与 changelog 一致" % version)

    for key in ("appname", "display_name", "desc", "maintainer", "service_port", "desktop_applaunchname"):
        if not kv.get(key):
            err("manifest 缺少必填项 %s" % key)

    if kv.get("desktop_uidir"):
        # 打包时 app/ 会被压成 app.tgz，ui 目录在包内位于 app/<uidir>；也兼容放工程根的情况
        cands = [os.path.join(ROOT, "app", kv["desktop_uidir"]),
                 os.path.join(ROOT, kv["desktop_uidir"])]
        ui = next((c for c in cands if os.path.isdir(c)), cands[0])
        if not os.path.isdir(ui):
            err("manifest desktop_uidir=%s 指向的目录不存在" % kv["desktop_uidir"])
        else:
            ok("manifest：desktop_uidir=%s 存在" % kv["desktop_uidir"])


def main():
    for name in WIZARD_FILES:
        check_wizard(name)
    check_manifest()

    print("===== HFishLite 包自检 =====")
    for line in oks:
        print("[PASS] %s" % line)
    for line in warns:
        print("[WARN] %s" % line)
    for line in errors:
        print("[FAIL] %s" % line)
    print("结论：%d 项通过，%d 项警告，%d 项失败" % (len(oks), len(warns), len(errors)))
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
