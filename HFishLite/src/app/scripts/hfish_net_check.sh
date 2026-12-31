#!/bin/bash
# HFish 轻量版：网络监听自检脚本（1.1.5 新增）
#
# 解决什么问题
#   1.2.8 起 web_addr 恒为回环 127.0.0.1:14433，对外 4433 由前置转发进程绑 0.0.0.0 提供；
#   「监听地址」字段早已从安装向导与应用设置移除。
#   早期版本用 select 下拉，候选由 hfish_inject_bind_options 在 install / upgrade / config /
#   start 四个时点注入，该链路现在只作历史兼容与自愈兜底保留。本脚本仍逐项检测这些环节，
#   给出 PASS / WARN / FAIL，用于确认历史配置不会把旧绑定地址带回 config.toml。
#
# 用法
#   bash /var/apps/HFishLite/target/scripts/hfish_net_check.sh
#   bash /var/apps/HFishLite/target/scripts/hfish_net_check.sh --json
#
# 退出码
#   0 全部通过；1 存在 FAIL；2 仅存在 WARN
#
# 说明：只读检测，不修改任何配置、不重启服务；日志同时追加到 ${TRIM_PKGVAR}/net-check.log。

set -u

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
JSON_MODE=0
case "${1:-}" in
    --json) JSON_MODE=1 ;;
    -h|--help)
        sed -n '1,20p' "$0" | sed 's/^# \{0,1\}//'
        exit 0
        ;;
    "") : ;;
    *)
        printf '未知参数：%s（仅支持 --json / --help）\n' "${1}" >&2
        exit 1
        ;;
esac

# ---------- 定位 common.sh（与 cmd/ 脚本同一套查找顺序，取第一个可用副本） ----------
HFISH_COMMON_PATH=""
for _cand in \
    "${SCRIPT_DIR}/common.sh" \
    "${SCRIPT_DIR}/../cmd/_shared/common.sh" \
    "${TRIM_APPDEST:-/var/apps/HFishLite/target}/scripts/common.sh" \
    "/var/apps/HFishLite/target/scripts/common.sh"; do
    [ -f "${_cand}" ] && { HFISH_COMMON_PATH="${_cand}"; break; }
done
if [ -z "${HFISH_COMMON_PATH}" ]; then
    printf '未找到 common.sh，无法检测。请确认应用已安装（预期位置：%s/scripts/common.sh）。\n' \
        "${TRIM_APPDEST:-/var/apps/HFishLite/target}" >&2
    exit 1
fi
# shellcheck source=/dev/null
. "${HFISH_COMMON_PATH}"

CHECK_LOG="${TRIM_PKGVAR}/net-check.log"
PASS_N=0
WARN_N=0
FAIL_N=0
RESULT_LINES=""
JSON_ITEMS=""

record() {
    # $1=等级 PASS/WARN/FAIL  $2=检测项  $3=结论
    local level="$1" name="$2" msg="$3"
    case "${level}" in
        PASS) PASS_N=$((PASS_N + 1)) ;;
        WARN) WARN_N=$((WARN_N + 1)) ;;
        FAIL) FAIL_N=$((FAIL_N + 1)) ;;
    esac
    RESULT_LINES="${RESULT_LINES}$(printf '[%s] %s：%s\n' "${level}" "${name}" "${msg}")"
    # JSON 字符串转义：反斜杠、双引号、换行
    local esc
    esc="$(printf '%s' "${msg}" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' | tr '\n' ' ')"
    JSON_ITEMS="${JSON_ITEMS}${JSON_ITEMS:+,}{\"level\":\"${level}\",\"item\":\"${name}\",\"detail\":\"${esc}\"}"
}

# ---------- 1. 运行环境 ----------
ARCH="$(hfish_detect_arch 2>/dev/null || uname -m)"
PY_BIN=""
if command -v python3 >/dev/null 2>&1; then
    PY_BIN="python3"
elif command -v python >/dev/null 2>&1; then
    PY_BIN="python"
fi
if [ -n "${PY_BIN}" ]; then
    record PASS "运行环境" "架构 ${ARCH}，JSON 写入可用（${PY_BIN}）"
else
    record WARN "运行环境" "架构 ${ARCH}，但未找到 python3/python；候选注入会失败，下拉只剩「自动 / 手动填写」"
fi

# ---------- 2. 网卡枚举 ----------
IFACE_MAP="$(hfish_iface_ipv4_map 2>/dev/null)"
IFACE_COUNT=0
[ -n "${IFACE_MAP}" ] && IFACE_COUNT="$(printf '%s\n' "${IFACE_MAP}" | awk 'NF>=2' | wc -l | tr -d ' ')"
if [ "${IFACE_COUNT}" -gt 0 ]; then
    IFACE_PRETTY="$(printf '%s\n' "${IFACE_MAP}" | awk 'NF>=2 {printf "%s(%s) ", $1, $2}')"
    record PASS "网卡枚举" "检出 ${IFACE_COUNT} 个 IPv4：${IFACE_PRETTY}"
else
    record FAIL "网卡枚举" "未检出任何非回环 IPv4；ip / ifconfig 均不可用或网卡未启用，候选无法生成，请改用「手动填写网卡地址」"
fi

# ---------- 3. wizard/config 定位与可写性 ----------
WIZ_CANDS=""
[ -n "${TRIM_APPDEST:-}" ] && WIZ_CANDS="${WIZ_CANDS} $(dirname "${TRIM_APPDEST%/}")/wizard/config ${TRIM_APPDEST%/}/wizard/config"
[ -n "${TRIM_APPNAME:-}" ] && WIZ_CANDS="${WIZ_CANDS} /var/apps/${TRIM_APPNAME}/wizard/config"
WIZ_CANDS="${WIZ_CANDS} /var/apps/HFishLite/wizard/config"
WIZ_FILE=""
WIZ_RW=""
WIZ_MISSING=""
for _f in ${WIZ_CANDS}; do
    [ -n "${_f}" ] || continue
    if [ -f "${_f}" ]; then
        if [ -w "${_f}" ]; then
            [ -z "${WIZ_FILE}" ] && WIZ_FILE="${_f}" && WIZ_RW="1"
        else
            [ -z "${WIZ_FILE}" ] && WIZ_FILE="${_f}" && WIZ_RW="0"
        fi
    else
        WIZ_MISSING="${WIZ_MISSING} ${_f}"
    fi
done
if [ -z "${WIZ_FILE}" ]; then
    record PASS "wizard/config" "未提供 wizard/config（1.2.4 起按设计移除，应用设置不展示「运行设置」页），无需候选注入"
elif [ "${WIZ_RW}" = "1" ]; then
    record PASS "wizard/config" "${WIZ_FILE} 存在且可写"
else
    record FAIL "wizard/config" "${WIZ_FILE} 存在但当前用户不可写，注入会被跳过；请用 root 或平台生命周期时点执行"
fi

# ---------- 4. 向导候选内容（历史链路：1.1.9 起向导已无「监听地址」字段） ----------
WIZ_OPT_N=-1
if [ -n "${WIZ_FILE}" ] && [ -n "${PY_BIN}" ]; then
    WIZ_OPT_N="$("${PY_BIN}" - "${WIZ_FILE}" <<'PYEOF' 2>/dev/null
import json, sys
try:
    doc = json.load(open(sys.argv[1], encoding="utf-8"))
except Exception:
    print(-1); sys.exit()
steps = doc if isinstance(doc, list) else [doc]
n = -1
for step in steps:
    if not isinstance(step, dict):
        continue
    for item in step.get("items", []) or []:
        if isinstance(item, dict) and item.get("field") == "wizard_bind_addr":
            n = len(item.get("options") or [])
print(n)
PYEOF
)"
fi
[ -n "${WIZ_OPT_N}" ] || WIZ_OPT_N=-1
if [ -z "${WIZ_FILE}" ]; then
    record PASS "候选(历史)" "1.2.4 无 wizard/config，监听地址固定「自动（全部网卡）」，本项不适用"
else
case "${WIZ_OPT_N}" in
    -1) record WARN "候选(历史)" "未解析出 wizard_bind_addr.options（缺少 ${PY_BIN:-python} 或结构不符），无法判断候选是否已注入" ;;
    0)  record FAIL "候选(历史)" "wizard_bind_addr.options 为空；1.1.9 起该字段已移除，此项仅反映历史配置" ;;
    2)  record WARN "候选(历史)" "当前仍是静态候选（自动 / 手动填写），本机网卡尚未注入；常见原因：注入时点未执行或 python 缺失，重新保存一次应用设置即可触发" ;;
    *)  record PASS "候选(历史)" "已含 ${WIZ_OPT_N} 个选项（静态 2 个 + 本机网卡 $((WIZ_OPT_N - 2)) 个）" ;;
esac
fi

# ---------- 5. 注入标记 ----------
if [ -f "${HFISH_BIND_OPTIONS_FILE}" ]; then
    MARK_AT="$(sed -n 's/^injected_at=//p' "${HFISH_BIND_OPTIONS_FILE}" 2>/dev/null | head -n1)"
    MARK_IPS="$(sed -n 's/^ips=//p' "${HFISH_BIND_OPTIONS_FILE}" 2>/dev/null | head -n1)"
    MARK_TG="$(sed -n 's/^trigger=//p' "${HFISH_BIND_OPTIONS_FILE}" 2>/dev/null | head -n1)"
    record PASS "注入记录" "最近一次注入 触发=${MARK_TG:-未知} 时间=${MARK_AT:-未知} IP=${MARK_IPS:-无}"
else
    if [ -z "${WIZ_FILE}" ]; then
        record PASS "注入记录" "1.2.4 起无 wizard/config，候选注入链路按设计不启用，本项不适用"
    else
        record WARN "注入记录" "未找到 ${HFISH_BIND_OPTIONS_FILE}，说明尚未成功注入过；安装 / 升级 / 保存设置 / 启动任一动作成功后应生成"
    fi
fi

# ---------- 6. 实际监听与配置 ----------
CFG_FILE="${HFISH_DATA_DIR}/config.toml"
if [ -f "${CFG_FILE}" ]; then
    WEB_ADDR="$(sed -n 's/^[[:space:]]*web_addr[[:space:]]*=[[:space:]]*"\{0,1\}\([^"]*\)"\{0,1\}.*/\1/p' "${CFG_FILE}" | head -n1)"
    API_ADDR="$(sed -n 's/^[[:space:]]*api_addr[[:space:]]*=[[:space:]]*"\{0,1\}\([^"]*\)"\{0,1\}.*/\1/p' "${CFG_FILE}" | head -n1)"
    record PASS "配置文件" "${CFG_FILE}：web_addr=${WEB_ADDR:-未读到}，api_addr=${API_ADDR:-未读到}"
else
    record WARN "配置文件" "${CFG_FILE} 不存在，HFish 可能尚未安装完成"
fi

LISTEN_RAW=""
if command -v ss >/dev/null 2>&1; then
    LISTEN_RAW="$(ss -lnt 2>/dev/null | awk 'NR>1 {print $4}' | grep -E ":(${HFISH_WEB_PORT}|${HFISH_API_PORT}|${HFISH_WEB_INNER_PORT})$" | sort -u | tr '\n' ' ')"
elif command -v netstat >/dev/null 2>&1; then
    LISTEN_RAW="$(netstat -lnt 2>/dev/null | awk 'NR>2 {print $4}' | grep -E ":(${HFISH_WEB_PORT}|${HFISH_API_PORT}|${HFISH_WEB_INNER_PORT})$" | sort -u | tr '\n' ' ')"
fi
if [ -n "${LISTEN_RAW}" ]; then
    record PASS "端口监听" "已监听：${LISTEN_RAW}"
else
    record WARN "端口监听" "未检测到 ${HFISH_WEB_PORT}（对外）/ ${HFISH_WEB_INNER_PORT}（内部回环）/ ${HFISH_API_PORT} 的监听（ss / netstat 均不可用或服务未启动）"
fi

# ---------- 汇总输出 ----------
SUMMARY="通过 ${PASS_N} 项，警告 ${WARN_N} 项，失败 ${FAIL_N} 项"
{
    printf '===== HFish 网络监听自检 %s =====\n' "$(date '+%Y-%m-%d %H:%M:%S')"
    printf '%s' "${RESULT_LINES}"
    printf '结论：%s\n' "${SUMMARY}"
} | tee -a "${CHECK_LOG}" 2>/dev/null || printf '%s' "${RESULT_LINES}"

if [ "${JSON_MODE}" = "1" ]; then
    printf '{"time":"%s","arch":"%s","pass":%s,"warn":%s,"fail":%s,"items":[%s]}\n' \
        "$(date '+%Y-%m-%dT%H:%M:%S')" "${ARCH}" "${PASS_N}" "${WARN_N}" "${FAIL_N}" "${JSON_ITEMS}"
fi

if [ "${FAIL_N}" -gt 0 ]; then
    exit 1
fi
if [ "${WARN_N}" -gt 0 ]; then
    exit 2
fi
exit 0
