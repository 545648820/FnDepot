#!/bin/bash
# HFish 轻量版公共定义与工具函数
# 由 cmd/ 生命周期脚本与 app/scripts/ 下的脚本通过 source 引用，不直接执行。
# 约定：本文件只定义变量与函数；失败信息统一写入 $TRIM_TEMP_LOGFILE（审核要求 G2/G5）。

# 1.2.9 起「HFish 版本号」与「官方下载地址前缀」改为内置固定值，不再从安装向导读取：
# 向导里已无对应输入项，用户无法改动，避免填错版本导致 404 或架构不匹配。
HFISH_DEFAULT_VERSION="3.3.6"
HFISH_DEFAULT_BASE="https://hfish.cn-bj.ufileos.com"
# 备用下载源（1.0.4）：主源失败/返回非 200 时按顺序回退。置空即关闭该源。
: "${HFISH_BASE_BACKUP_1:=https://hfish.cn-sh2.ufileos.com}"
: "${HFISH_BASE_BACKUP_2:=https://hfish-1253374531.cos.ap-shanghai.myqcloud.com}"
# 下载重试与超时（1.0.4）：单次连接超时、单次传输上限、重试次数与全部下载源的总耗时预算，
# 均可用同名环境变量覆盖，便于按设备网络状况调整后再试。
: "${HFISH_DOWNLOAD_CONNECT_TIMEOUT:=30}"
: "${HFISH_DOWNLOAD_MAX_TIME:=600}"
: "${HFISH_DOWNLOAD_RETRY:=2}"
: "${HFISH_DOWNLOAD_TOTAL_BUDGET:=900}"
# 官方 Linux 安装包约 118MB，低于 50MB 视为下载不完整
HFISH_MIN_PACKAGE_BYTES=52428800
# 官方 /etc/profile 追加行，用于安装后回收
HFISH_PROFILE_MARKER="unset MAILCHECK"

: "${TRIM_PKGVAR:=/var/apps/HFishLite/var}"
: "${TRIM_APPDEST:=/var/apps/HFishLite/target}"
: "${TRIM_PKGETC:=/var/apps/HFishLite/etc}"

HFISH_DATA_DIR="${TRIM_PKGVAR}/hfish"
HFISH_CACHE_DIR="${TRIM_PKGVAR}/cache"
HFISH_LINK_DIR="/usr/share/hfish"
HFISH_PID_FILE="${TRIM_PKGVAR}/app.pid"
HFISH_STATE_FILE="${TRIM_PKGVAR}/.fpk_state"
# 网卡候选注入标记（1.0.9 引入）：记录最近一次把本机 IPv4 注入 wizard/config 候选的时间、目标文件与 IP 列表。\n# 1.1.9 起向导已无「监听地址」字段，注入链路只作历史兼容兜底，标记内容可能保持为空。
HFISH_BIND_OPTIONS_FILE="${TRIM_PKGVAR}/.bind_options"
# 监听网卡回退标记（1.0.9）：记录上次启动被判定"已不在本机"而回退的地址，
# 用于压住平台可能重复注入的旧 wizard_bind_addr，避免每次启动都回退一遍。
HFISH_BIND_FALLBACK_FILE="${TRIM_PKGVAR}/.bind_fallback"
HFISH_INFO_LOG="${TRIM_PKGVAR}/info.log"
# 安装/升级阶段诊断日志：固定路径，记录每个阶段的时间戳、退出码与关键变量。
# 生命周期脚本以非零退出时，用户可见错误会指向本文件，避免只看到"原因未知"。
HFISH_INSTALL_LOG="${TRIM_PKGVAR}/install-debug.log"
# 官方 install.sh 执行期间的哨兵文件：若 installer 被外部 kill（如官方脚本按 "/hfish" 杀进程），
# EXIT trap 不会执行，只能靠该哨兵在下次安装时定位"上次被中断"。
HFISH_OFFICIAL_SENTINEL="${TRIM_PKGVAR}/.official_install_running"
# 执行主体迁移记录：安装脚本被复制到不含 hfish 字样的中性目录时，把该目录路径写入此处，
# 供脚本结束时（含卸载阶段兜底）清理，避免残留副本。
HFISH_NEUTRAL_MARK="${TRIM_PKGVAR}/.neutral_run_dir"
# 当前阶段名、阶段开始时间、以及「是否已向用户输出过失败原因」标记
HFISH_STAGE="${HFISH_STAGE:-init}"
HFISH_STAGE_START="${HFISH_STAGE_START:-0}"
HFISH_FAIL_MSG_DONE="${HFISH_FAIL_MSG_DONE:-0}"
# 低端口蜜罐能力授予记录（本应用绝不向主二进制授予文件能力；蜜罐启用状态不改，
# 非 root 无法绑定 1024 以下端口，控制台「蜜罐部分离线」属预期，见 README 4.3）
HFISH_LOWPORT_MARKER="${TRIM_PKGVAR}/.lowport_disabled"
# 版本状态修复的隔离目录（1.0.5）：被判定为「未完成升级残留」的文件一律移动到这里，
# 不直接删除，便于事后核查；隔离内容不进包、不影响启动。
HFISH_QUARANTINE_DIR="${TRIM_PKGVAR}/quarantine"
# 监听地址默认值（1.0.8）：这里只是「向导未指定」时的占位值，
# hfish_validate_bind 会把它规范化成空 host，最终写入 config.toml 的是 ":4433" / ":4434"，
# 与 HFish 官方 config.init.toml 一致，不会写出 0.0.0.0:端口。
HFISH_DEFAULT_BIND="0.0.0.0"

# manifest 中 service_port 仅声明管理台端口 4433（单端口，兼容低版本系统）；
# 节点通信 4434 由 HFish 自身监听，不属于 manifest 声明范围。
HFISH_PORT_RAW="${TRIM_SERVICE_PORT:-4433}"
HFISH_WEB_PORT="${HFISH_PORT_RAW%%,*}"
HFISH_WEB_PORT="${HFISH_WEB_PORT:-4433}"
HFISH_API_PORT="4434"

# ---------- 管理台「回环 + 前置转发」（1.2.8） ----------
# 对外端口 4433（HFISH_WEB_PORT）由前置转发进程绑 0.0.0.0，纯 IPv4 通配：
#   任意网卡 IPv4 与 127.0.0.1 都可达，换 IP / DHCP 续租 / 多网卡 / 容器网桥都不受影响。
# HFish 自身只绑 127.0.0.1:14433（HFISH_WEB_INNER_PORT）：config.toml 里既不写通配 host
#   （HFish 会归一成空 host，Go 随即建 AF_INET6 双栈 socket，4433 就暴露 IPv6），
#   也不写某块网卡的 IPv4（1.2.7 做法，换址后管理台不可达）。
# 两个端口必须不同：Linux 上 0.0.0.0:p 与 127.0.0.1:p 无法共存，后绑者 EADDRINUSE。
HFISH_WEB_INNER_PORT="${HFISH_WEB_INNER_PORT:-$((HFISH_WEB_PORT + 10000))}"
HFISH_FORWARD_PID="${TRIM_PKGVAR}/forward.pid"
HFISH_FORWARD_LOG="${TRIM_PKGVAR}/forward.log"

# ---------- 日志与失败上报 ----------

hfish_log() {
    local line
    mkdir -p "${TRIM_PKGVAR}" 2>/dev/null || true
    line="$(printf '%s [%s] %s' "$(date '+%Y-%m-%d %H:%M:%S')" "$$" "$*")"
    printf '%s\n' "${line}" >> "${HFISH_INFO_LOG}" 2>/dev/null || true
    # 同一条记录同步落到固定诊断日志，安装失败时只需查看一个文件
    printf '%s\n' "${line}" >> "${HFISH_INSTALL_LOG}" 2>/dev/null || true
}

hfish_note_failure() {
    local msg="$1"
    # 1.0.4 起统一在失败信息末尾补上阶段名与诊断日志位置：
    # 设备端看到的提示必须能直接指向唯一日志文件，避免「退出码 1 但无原因」。
    case "${msg}" in
        *"诊断日志"*) : ;;
        *) msg="${msg}（阶段 ${HFISH_STAGE}；诊断日志：${HFISH_INSTALL_LOG}）" ;;
    esac
    hfish_log "ERROR: ${msg}"
    HFISH_FAIL_MSG_DONE=1
    if [ -n "${TRIM_TEMP_LOGFILE:-}" ]; then
        printf '%s\n' "${msg}" >> "${TRIM_TEMP_LOGFILE}" 2>/dev/null || true
        printf '诊断日志：%s\n' "${HFISH_INSTALL_LOG}" >> "${TRIM_TEMP_LOGFILE}" 2>/dev/null || true
    fi
    printf '诊断日志：%s\n' "${HFISH_INSTALL_LOG}" >&2
}

# 记录失败并返回非零，调用处需显式 exit
hfish_fail() {
    hfish_note_failure "$1"
    printf '%s\n' "$1" >&2
    return 1
}

# ---------- 执行主体迁移（规避官方安装脚本按 hfish 字样误杀） ----------
# HFish 官方 install.sh 会用 ps 结合 grep 清理命令行中含 "/hfish" 的进程（部分版本按
# 大小写不敏感匹配 hfish）并 kill -9。本工程的安装脚本路径为 /var/apps/HFishLite/...，
# 脚本自身、父调用链与数据目录都带 hfish/HFishLite 字样，因此安装期间会被官方脚本当成
# HFish 进程杀掉：没有任何输出、退出码 137，平台只显示"执行脚本出错且原因未知"。
# 规避方式：把执行主体复制到不含该字样的中性临时目录后 exec，结束时清理该目录。

# 大小写不敏感地判断字符串中是否含 hfish
hfish_path_has_hfish() {
    case "$(printf '%s' "${1:-}" | tr 'A-Z' 'a-z')" in
        *hfish*) return 0 ;;
        *) return 1 ;;
    esac
}

# 输出一个可用的中性运行目录（由调用方创建）；无可用位置时返回 1。
# 优先 TRIM_PKGTMP（平台临时目录），其次 /tmp、/var/tmp；路径本身不得含 hfish 字样。
hfish_neutral_dir() {
    local base cand
    for base in "${TRIM_PKGTMP:-}" /tmp /var/tmp; do
        [ -n "${base}" ] || continue
        [ -d "${base}" ] || continue
        [ -w "${base}" ] || continue
        cand="${base%/}/.fnsetup"
        hfish_path_has_hfish "${cand}" && continue
        printf '%s' "${cand}"
        return 0
    done
    return 1
}

# 清理中性运行目录：只接受形如 <tmp>/.fnsetup 的路径，且路径不得含 hfish 字样
hfish_cleanup_neutral_dir() {
    local dir
    [ -f "${HFISH_NEUTRAL_MARK}" ] || return 0
    dir="$(tr -d ' \r\n' < "${HFISH_NEUTRAL_MARK}" 2>/dev/null)"
    rm -f "${HFISH_NEUTRAL_MARK}" 2>/dev/null || true
    case "${dir}" in
        /*/.fnsetup|/*/.fnsetup.*) : ;;
        *) return 0 ;;
    esac
    hfish_path_has_hfish "${dir}" && return 0
    [ -d "${dir}" ] || return 0
    if rm -rf "${dir}" 2>/dev/null; then
        hfish_diag "self-guard: cleaned neutral dir ${dir}"
    else
        hfish_diag "self-guard: 清理中性运行目录失败（可忽略，位于临时目录）：${dir}"
    fi
    return 0
}

# 调用可选的清理钩子（由具体脚本按需定义 hfish_cleanup_hook）
hfish_run_cleanup_hook() {
    if declare -F hfish_cleanup_hook >/dev/null 2>&1; then
        hfish_cleanup_hook
    fi
    return 0
}

# ---------- 安装阶段诊断（时间戳 / 退出码 / 关键变量） ----------

# 直接追加一行诊断记录（自动带时间戳与阶段名）
hfish_diag() {
    local line
    mkdir -p "${TRIM_PKGVAR}" 2>/dev/null || true
    line="$(printf '%s [%s] stage=%s %s' "$(date '+%Y-%m-%d %H:%M:%S')" "$$" "${HFISH_STAGE}" "$*")"
    printf '%s\n' "${line}" >> "${HFISH_INSTALL_LOG}" 2>/dev/null || true
}

# 阶段开始：记录阶段名与起始时间
hfish_diag_begin() {
    HFISH_STAGE="$1"
    HFISH_STAGE_START="$(date +%s 2>/dev/null || printf '0')"
    hfish_diag "STAGE BEGIN $1"
}

# 阶段结束：记录退出码与耗时（秒）
hfish_diag_end() {
    local rc="$1" now cost
    now="$(date +%s 2>/dev/null || printf '0')"
    cost=$((now - ${HFISH_STAGE_START:-0}))
    [ "${cost}" -lt 0 ] && cost=0
    hfish_diag "STAGE END ${HFISH_STAGE} rc=${rc} cost=${cost}s"
}

# 记录运行上下文与关键变量（安装开始时调用一次）
hfish_diag_env() {
    local ctx="${1:-env}"
    {
        printf '\n===== %s | %s | pid=%s | stage=%s =====\n' \
            "${ctx}" "$(date '+%Y-%m-%d %H:%M:%S')" "$$" "${HFISH_STAGE}"
        printf 'run_uid=%s run_user=%s kernel_arch=%s\n' \
            "$(id -u 2>/dev/null)" "$(id -un 2>/dev/null)" "$(uname -m 2>/dev/null)"
        printf 'appver=%s app_status=%s sys_version=%s sys_arch=%s\n' \
            "${TRIM_APPVER:-}" "${TRIM_APP_STATUS:-}" "${TRIM_SYS_VERSION:-}" "${TRIM_SYS_ARCH:-}"
        printf 'TRIM_APPDEST=%s\n' "${TRIM_APPDEST:-}"
        printf 'TRIM_PKGVAR=%s\n' "${TRIM_PKGVAR:-}"
        printf 'TRIM_PKGETC=%s\n' "${TRIM_PKGETC:-}"
        printf 'TRIM_PKGTMP=%s\n' "${TRIM_PKGTMP:-}"
        printf 'TRIM_TEMP_LOGFILE=%s\n' "${TRIM_TEMP_LOGFILE:-<unset>}"
        printf 'TRIM_PKGINST_TEMP_DIR=%s\n' "${TRIM_PKGINST_TEMP_DIR:-<unset>}"
        printf 'TRIM_SERVICE_PORT=%s -> web=%s api=%s\n' \
            "${TRIM_SERVICE_PORT:-<unset>}" "${HFISH_WEB_PORT}" "${HFISH_API_PORT}"
        printf 'HFISH_DATA_DIR=%s link=%s\n' "${HFISH_DATA_DIR}" "${HFISH_LINK_DIR}"
        printf 'wizard: version=%s（固定） base=%s（固定） bind=%s bind_custom=%s\n' \
            "${HFISH_DEFAULT_VERSION}" "${HFISH_DEFAULT_BASE}" \
            "${wizard_bind_addr:-<empty>}" "${wizard_bind_custom:-<empty>}"
        printf 'listen: forward=%s hfish_web=%s expect_api=%s inner_port=%s iface_ipv4=[%s]\n' \
            "$(hfish_web_forward_addr)" "$(hfish_web_listen_addr)" "$(hfish_api_listen_addr)" \
            "${HFISH_WEB_INNER_PORT}" "$(hfish_iface_ipv4_list)"
        printf 'disk(%s): %s\n' "${TRIM_PKGVAR}" \
            "$(df -Pm "${TRIM_PKGVAR}" 2>/dev/null | awk 'NR==2 {print $4"MB free / "$2"MB total"}')"
    } >> "${HFISH_INSTALL_LOG}" 2>/dev/null || true
}

# 记录依赖命令的绝对路径或 MISSING（只记录，不改变既有校验逻辑）
hfish_diag_commands() {
    local c path
    for c in id uname bash sh tar gzip sort df awk sed grep tr od ls cp mv chmod \
             curl wget sha256sum getcap setcap runuser su useradd groupadd crontab \
             ss netstat mountpoint readlink pkill pgrep sqlite3 python3 python \
             socat haproxy nc; do
        if path="$(command -v "$c" 2>/dev/null)" && [ -n "${path}" ]; then
            printf '%s\n' "cmd ${c}=${path}"
        else
            printf '%s\n' "cmd ${c}=MISSING"
        fi
    done >> "${HFISH_INSTALL_LOG}" 2>/dev/null || true
}

# 记录端口占用快照（安装阶段只做诊断记录，不改变安装判定）
hfish_diag_ports() {
    local p state
    {
        printf 'ports(%s):\n' "${1:-snapshot}"
        for p in "${HFISH_WEB_PORT}" "${HFISH_API_PORT}" "${HFISH_WEB_INNER_PORT}"; do
            if hfish_port_listening "${p}"; then state="LISTENING"; else state="free"; fi
            printf '  port %s = %s\n' "${p}" "${state}"
        done
        if command -v ss >/dev/null 2>&1; then
            printf '  ss -ltnp match:\n'
            ss -ltnp 2>/dev/null | grep -E ":(${HFISH_WEB_PORT}|${HFISH_API_PORT}|${HFISH_WEB_INNER_PORT})[[:space:]]" | sed 's/^/    /'
        elif command -v netstat >/dev/null 2>&1; then
            printf '  netstat -ltnp match:\n'
            netstat -ltnp 2>/dev/null | grep -E ":(${HFISH_WEB_PORT}|${HFISH_API_PORT}|${HFISH_WEB_INNER_PORT})[[:space:]]" | sed 's/^/    /'
        else
            printf '  ss/netstat 均不可用，无法列出监听进程\n'
        fi
        printf '  已有 HFish 进程: %s\n' "$(hfish_find_pids 2>/dev/null | tr '\n' ' ')"
        if [ -e "${HFISH_LINK_DIR}" ] || [ -L "${HFISH_LINK_DIR}" ]; then
            printf '  %s 已存在: %s\n' "${HFISH_LINK_DIR}" "$(readlink -f "${HFISH_LINK_DIR}" 2>/dev/null)"
        else
            printf '  %s 不存在\n' "${HFISH_LINK_DIR}"
        fi
    } >> "${HFISH_INSTALL_LOG}" 2>/dev/null || true
}

# EXIT 兜底：脚本以非零退出但没有上报过原因时，补写一条可定位的用户可见信息
hfish_trap_install_exit() {
    local rc="$?"
    # 先清理中性运行目录（安装脚本副本），再做日志收尾，避免残留
    hfish_run_cleanup_hook
    if [ "${rc}" -ne 0 ]; then
        hfish_log "ABNORMAL EXIT: stage=${HFISH_STAGE} rc=${rc}"
        if [ "${HFISH_FAIL_MSG_DONE:-0}" = "0" ]; then
            HFISH_FAIL_MSG_DONE=1
            local hint cat
            cat="$(hfish_exit_rc_reason "${rc}")"
            hint="安装脚本在阶段「${HFISH_STAGE}」异常退出（退出码 ${rc}，分类：${cat}），未上报具体错误原因。诊断日志：${HFISH_INSTALL_LOG}（143/137 多表示执行超时或被强制终止）。"
            printf '%s\n' "${hint}" >&2
            if [ -n "${TRIM_TEMP_LOGFILE:-}" ]; then
                {
                    printf '%s\n' "${hint}"
                    printf '%s\n' "---- 诊断日志尾部 ${HFISH_INSTALL_LOG} ----"
                    tail -n 15 "${HFISH_INSTALL_LOG}" 2>/dev/null
                } >> "${TRIM_TEMP_LOGFILE}" 2>/dev/null || true
            fi
        fi
    fi
    return 0
}

# 信号兜底：被 TERM/INT/HUP 终止时留下可定位记录（典型场景是下载耗时长被超时终止）
hfish_trap_signal() {
    local name="$1" rc="$2" hint
    HFISH_FAIL_MSG_DONE=1
    hfish_log "SIGNAL ${name} received at stage ${HFISH_STAGE}"
    hfish_run_cleanup_hook
    hint="安装过程在阶段「${HFISH_STAGE}」被信号 ${name} 终止（常见原因：下载/解压耗时长被超时终止或安装被取消）。诊断日志：${HFISH_INSTALL_LOG}"
    if [ -n "${TRIM_TEMP_LOGFILE:-}" ]; then
        printf '%s\n' "${hint}" >> "${TRIM_TEMP_LOGFILE}" 2>/dev/null || true
    fi
    printf '%s\n' "${hint}" >&2
    exit "${rc}"
}

# 1.0.4：ERR trap 记录每条失败命令（行号 + 命令文本）。
# 目的：把「脚本静默退出 1」变成可定位记录（set -u 未定义变量、命令不存在、参数错误等）。
# 注意：ERR 在 if/while/&&/|| 条件上下文中不触发，因此不会产生条件判断噪声。
hfish_trap_err() {
    local rc="$1" cmd="$2" line="$3"
    hfish_diag "ERR rc=${rc} line=${line} cmd=[${cmd}]"
    return 0
}

# 退出码粗分类（兜底提示用，拿不到具体原因时也能给出方向）
hfish_exit_rc_reason() {
    case "${1:-}" in
        0) printf 'OK' ;;
        1) printf 'EXIT_1 脚本内部未捕获错误（常见：引用未定义变量、外部命令返回非 0、参数错误）' ;;
        2) printf 'SHELL_MISUSE shell 用法错误' ;;
        126) printf 'CMD_NOT_EXECUTABLE 命令存在但不可执行（缺执行权限）' ;;
        127) printf 'CMD_NOT_FOUND 命令不存在（缺少依赖）' ;;
        130) printf 'SIGINT 被中断（安装被取消）' ;;
        137) printf 'SIGKILL 进程被强制终止（常见：OOM 或执行超时）' ;;
        143) printf 'SIGTERM 被终止（常见：平台侧安装超时）' ;;
        *) printf 'EXIT_%s' "${1:-?}" ;;
    esac
}

# 统一挂接诊断 trap（install_init / install_callback / hfish_install.sh 共用）
hfish_install_traps() {
    trap 'hfish_trap_install_exit' EXIT
    trap 'hfish_trap_signal TERM 143' TERM
    trap 'hfish_trap_signal INT 130' INT
    trap 'hfish_trap_signal HUP 129' HUP
    trap 'hfish_trap_err "$?" "$BASH_COMMAND" "$LINENO"' ERR
    set -o errtrace
}

# ---------- 架构与参数 ----------

hfish_detect_arch() {
    local m
    m="$(uname -m 2>/dev/null)"
    case "${m}" in
        x86_64|amd64|x64) printf 'amd64' ;;
        aarch64|arm64) printf 'arm64' ;;
        *) return 1 ;;
    esac
}

hfish_resolve_version() {
    # 1.2.9：固定为内置版本号，安装向导不再提供「HFish 版本号」输入项。
    local v="${HFISH_DEFAULT_VERSION}"
    case "${v}" in
        ""|*[!0-9.]*) return 1 ;;
    esac
    printf '%s' "${v}"
}

hfish_resolve_base() {
    # 1.2.9：固定为内置官方下载地址前缀，安装向导不再提供「官方下载地址前缀」输入项；
    # 主源不可达时由 hfish_download_bases 自动回退备用源。
    local b="${HFISH_DEFAULT_BASE}"
    b="${b%/}"
    case "${b}" in
        http://*|https://*) printf '%s' "${b}" ;;
        *) return 1 ;;
    esac
}

hfish_package_name() {
    # $1 = 版本号，$2 = amd64|arm64
    printf 'hfish-%s-linux-%s.tgz' "$1" "$2"
}

hfish_service_user() {
    if [ -n "${TRIM_USERNAME:-}" ]; then
        printf '%s' "${TRIM_USERNAME}"
    else
        printf '%s' "HFishLite"
    fi
}

# ---------- 下载诊断辅助（1.0.4） ----------

# 从 URL 取出主机名，用于把「DNS 解析失败」与「TLS/HTTP 失败」区分开
hfish_url_host() {
    local u="${1:-}"
    u="${u#http://}"
    u="${u#https://}"
    u="${u%%/*}"
    u="${u%%\?*}"
    printf '%s' "${u%%:*}"
}

# 主动解析下载主机，结果写入诊断日志（getent/nslookup 均缺失时标注 UNKNOWN）
hfish_dns_probe() {
    local host out=""
    host="$(hfish_url_host "${1:-}")"
    [ -n "${host}" ] || { printf 'HOST_EMPTY'; return 0; }
    if command -v getent >/dev/null 2>&1; then
        out="$(getent ahostsv4 "${host}" 2>/dev/null | awk '{print $1}' | sort -u | tr '\n' ',')"
        [ -n "${out}" ] || out="$(getent hosts "${host}" 2>/dev/null | awk '{print $1}' | sort -u | tr '\n' ',')"
    elif command -v nslookup >/dev/null 2>&1; then
        out="$(nslookup "${host}" 2>/dev/null | awk '/^(Address|Addresses):/{print $2}' | tr '\n' ',')"
    else
        printf 'UNKNOWN host=%s（缺少 getent/nslookup，无法预判 DNS）' "${host}"
        return 0
    fi
    case "${out}" in
        ""|,) printf 'RESOLVE_FAIL host=%s category=DNS_RESOLVE_FAIL' "${host}" ;;
        *) printf 'OK host=%s ips=%s' "${host}" "${out%,}" ;;
    esac
}

# 目录剩余空间（MB），无法读取时输出 unknown
hfish_disk_free_mb() {
    local dir="${1:-}" avail=""
    [ -n "${dir}" ] || dir="${TRIM_PKGVAR}"
    avail="$(df -Pm "${dir}" 2>/dev/null | awk 'NR==2 {print $4}')"
    case "${avail}" in
        ""|*[!0-9]*) printf 'unknown' ;;
        *) printf '%s' "${avail}" ;;
    esac
}

# curl 退出码 → 原因分类（覆盖任务要求清单：DNS/网络/TLS/HTTP/超时/写入/空响应）
hfish_curl_rc_reason() {
    case "${1:-}" in
        1) printf 'CURL_UNSUPPORTED_PROTOCOL 不支持的协议' ;;
        2) printf 'CURL_INIT_FAILED curl 初始化失败' ;;
        3) printf 'CURL_MALFORMED_URL 下载地址格式错误' ;;
        6) printf 'DNS_RESOLVE_FAIL 域名解析失败（设备无法访问外网或 DNS 异常）' ;;
        7) printf 'CONNECT_FAILED 无法连接服务器（端口被阻断或对端不可达）' ;;
        18) printf 'TRANSFER_INCOMPLETE 传输提前结束（连接被中断）' ;;
        22) printf 'HTTP_ERROR 服务器返回 4xx/5xx（http= 字段为状态码）' ;;
        23) printf 'WRITE_FAIL 本地写入失败（缓存目录不可写或空间不足）' ;;
        27) printf 'OUT_OF_MEMORY 内存不足' ;;
        28) printf 'TIMEOUT 连接或传输超时（connect-timeout/max-time 触发）' ;;
        35) printf 'TLS_CERT_FAIL TLS 握手失败（证书链、系统时间或中间设备拦截）' ;;
        51) printf 'TLS_CERT_FAIL 对端证书校验未通过（自签证书或域名不匹配）' ;;
        52) printf 'EMPTY_RESPONSE 服务器返回空响应' ;;
        56) printf 'RECV_FAILED 接收数据失败（网络中断）' ;;
        60) printf 'TLS_CERT_FAIL CA 证书校验失败（设备 CA 库缺失或过期）' ;;
        77) printf 'TLS_CERT_FAIL 读取 CA 证书文件失败' ;;
        92) printf 'HTTP2_PROTOCOL HTTP/2 协议错误' ;;
        127) printf 'ENGINE_NOT_FOUND curl 不存在' ;;
        *) printf 'CURL_RC_%s curl 异常退出' "${1:-?}" ;;
    esac
}

# wget 退出码 → 原因分类
hfish_wget_rc_reason() {
    case "${1:-}" in
        1) printf 'WGET_GENERIC 通用错误（多为响应异常）' ;;
        2) printf 'WGET_PARSE 命令行解析错误' ;;
        3) printf 'WRITE_FAIL 本地写入失败（缓存目录不可写或空间不足）' ;;
        4) printf 'NETWORK_FAIL 网络故障（DNS/连接失败，详见 info.log 的 [wget] 段）' ;;
        5) printf 'TLS_CERT_FAIL TLS/证书校验失败（--no-check-certificate 前的默认严格校验）' ;;
        6) printf 'AUTH_FAILED 认证失败' ;;
        7) printf 'PROTOCOL_ERROR 协议错误' ;;
        8) printf 'HTTP_ERROR 服务器返回错误状态（http= 字段为状态码）' ;;
        127) printf 'ENGINE_NOT_FOUND wget 不存在' ;;
        *) printf 'WGET_RC_%s wget 异常退出' "${1:-?}" ;;
    esac
}

# 下载源顺序：向导主源 → 官方默认源 → 备用区域源（去重并保持顺序）
hfish_download_bases() {
    local b seen=" "
    for b in "${HFISH_BASE_URL:-}" "${HFISH_DEFAULT_BASE:-}" "${HFISH_BASE_BACKUP_1:-}" "${HFISH_BASE_BACKUP_2:-}"; do
        [ -n "${b}" ] || continue
        b="${b%/}"
        case "${b}" in http://*|https://*) : ;; *) continue ;; esac
        case "${seen}" in *" ${b} "*) continue ;; esac
        seen="${seen}${b} "
        printf '%s\n' "${b}"
    done
    return 0
}

# ---------- 进程与端口 ----------

hfish_is_pid_alive() {
    [ -n "${1:-}" ] && kill -0 "$1" 2>/dev/null
}

# 判定某个 PID 是否为「本应用的 HFish 进程」
# 依据 /proc/<pid>/exe 的 realpath 是否落在本应用数据目录下，而不是匹配命令行文本：
#   1) 通过 /usr/share/hfish 软链启动的进程，realpath 解析后同样落在数据目录，不会漏判；
#   2) 命令行里出现 "<data_dir>/hfish" 的其它进程（如 grep、编辑器）不会被误判为 HFish。
hfish_pid_matches() {
    local pid="${1:-}" exe=""
    [ -n "${pid}" ] || return 1
    [ -d "/proc/${pid}" ] || return 1
    exe="$(readlink -f "/proc/${pid}/exe" 2>/dev/null)" || return 1
    [ -n "${exe}" ] || return 1
    case "${exe}" in
        "${HFISH_DATA_DIR}"/*|"${HFISH_DATA_DIR}") return 0 ;;
    esac
    return 1
}

# 返回 PID 的实际运行 UID（读取 /proc/<pid>/status 的 Uid 行）
hfish_pid_uid() {
    local pid="${1:-}" uid=""
    [ -r "/proc/${pid}/status" ] || return 1
    uid="$(awk '/^Uid:/{print $2}' "/proc/${pid}/status" 2>/dev/null)"
    [ -n "${uid}" ] || return 1
    printf '%s' "${uid}"
}

# 返回本应用数据目录下运行中的所有 PID（一行一个），含 root 残留进程与软链启动路径
hfish_find_pids() {
    local d pid found=""
    if [ -d /proc/self ]; then
        for d in /proc/[0-9]*; do
            [ -d "${d}" ] || continue
            pid="${d#/proc/}"
            if hfish_pid_matches "${pid}"; then
                printf '%s\n' "${pid}"
                found="1"
            fi
        done
        return 0
    fi
    # /proc 不可用时的兜底：仍按命令行匹配，但不作为主判据
    pgrep -f -- "${HFISH_DATA_DIR}/hfish( |$)" 2>/dev/null | grep -E '^[0-9]+$'
    return 0
}

# 以 UID 0 运行的 HFish 进程（官方 install.sh 启动后残留的 root 进程）
hfish_find_root_pids() {
    local pid uid
    for pid in $(hfish_find_pids); do
        uid="$(hfish_pid_uid "${pid}" 2>/dev/null)"
        [ "${uid}" = "0" ] && printf '%s\n' "${pid}"
    done
    return 0
}

# 统一终止本应用的 HFish 进程：TERM -> 等待 -> KILL，成功后确认无残留
# $1 = 等待秒数（默认 15）
hfish_terminate_pids() {
    local timeout="${1:-15}" pids i=0
    pids="$(hfish_find_pids)"
    [ -z "${pids}" ] && return 0
    hfish_log "terminate: TERM $(printf '%s' "${pids}" | tr '\n' ' ')"
    kill -TERM ${pids} 2>/dev/null || true
    while [ "${i}" -lt "${timeout}" ]; do
        sleep 1
        pids="$(hfish_find_pids)"
        [ -z "${pids}" ] && return 0
        i=$((i + 1))
    done
    hfish_log "terminate: KILL $(printf '%s' "${pids}" | tr '\n' ' ')"
    kill -KILL ${pids} 2>/dev/null || true
    sleep 1
    [ -z "$(hfish_find_pids)" ]
}

hfish_port_listening() {
    local p="$1"
    if command -v ss >/dev/null 2>&1; then
        ss -Htln 2>/dev/null | awk '{print $4}' | grep -qE "[:.]${p}\$"
        return $?
    fi
    if command -v netstat >/dev/null 2>&1; then
        netstat -ltn 2>/dev/null | awk '{print $4}' | grep -qE "[:.]${p}\$"
        return $?
    fi
    (exec 3<>"/dev/tcp/127.0.0.1/${p}") >/dev/null 2>&1 && { exec 3<&- 2>/dev/null; return 0; }
    return 1
}

# ---------- 安装状态 ----------

hfish_state_get() {
    local key="$1"
    [ -f "${HFISH_STATE_FILE}" ] || return 1
    sed -n "s/^${key}=//p" "${HFISH_STATE_FILE}" 2>/dev/null | head -n 1
}

# 写入/更新安装状态键值（幂等）
hfish_state_set() {
    local key="$1" value="$2" tmp
    mkdir -p "${TRIM_PKGVAR}" 2>/dev/null || true
    tmp="${HFISH_STATE_FILE}.tmp.$$"
    if [ -f "${HFISH_STATE_FILE}" ]; then
        grep -vE "^${key}=" "${HFISH_STATE_FILE}" > "${tmp}" 2>/dev/null || : > "${tmp}"
    else
        : > "${tmp}" 2>/dev/null || return 1
    fi
    printf '%s=%s\n' "${key}" "${value}" >> "${tmp}" 2>/dev/null || { rm -f "${tmp}" 2>/dev/null; return 1; }
    mv -f "${tmp}" "${HFISH_STATE_FILE}" 2>/dev/null || { rm -f "${tmp}" 2>/dev/null; return 1; }
    return 0
}

hfish_installed_version() {
    local v
    v="$(hfish_state_get version)"
    if [ -n "${v}" ]; then
        printf '%s' "${v}"
        return 0
    fi
    return 1
}

hfish_is_installed() {
    [ -f "${HFISH_DATA_DIR}/hfish" ]
}

# ---------- 监听地址 / IPv6 策略 ----------

# 向导布尔字段取值归一：兼容 switch（true/false）与 checkbox（单选项/多选项、数组序列化、
# 逗号或竖线分隔）两种字段类型的提交形态，命中任一真值即视为勾选/开启。
# 为真返回 0；否则返回 1
hfish_wizard_flag_true() {
    local raw="${1:-}" norm="" item="" oifs=""
    [ -n "${raw}" ] || return 1
    norm="$(printf '%s' "${raw}" | tr '[:upper:]' '[:lower:]' | tr -d '[]" \t')"
    [ -n "${norm}" ] || return 1
    oifs="${IFS}"
    IFS=',|; '
    # shellcheck disable=SC2086
    set -- ${norm}
    IFS="${oifs}"
    for item in "$@"; do
        case "${item}" in
            true|1|yes|on|开启|启用|是) return 0 ;;
        esac
    done
    return 1
}

# 是否启用 IPv6 监听：向导变量优先，其次安装状态，默认关闭（显式 IPv4）
# 输出 1 或 0
hfish_opt_ipv6() {
    # 1.2.6 起应用只监听 IPv4，IPv6 能力整体移除；保留函数名供历史调用点使用，恒返回 0
    printf '0'
}

# 监听地址非法时保存具体原因（供错误提示直接复述，避免只报"地址非法"）
HFISH_BIND_ERROR=""

# 是否为合法 IPv4 字面量（四段十进制、每段 0-255）
# 成功返回 0；失败返回 1
hfish_is_ipv4() {
    local v="${1:-}" oifs="" octet=""
    case "${v}" in
        ''|*[!0-9.]*) return 1 ;;
    esac
    case "${v}" in
        *.*.*.*) : ;;
        *) return 1 ;;
    esac
    oifs="${IFS}"
    IFS='.'
    # shellcheck disable=SC2086
    set -- ${v}
    IFS="${oifs}"
    [ "$#" -eq 4 ] || return 1
    for octet in "$@"; do
        case "${octet}" in
            ''|*[!0-9]*) return 1 ;;
        esac
        [ "${#octet}" -le 3 ] || return 1
        [ "$((10#${octet}))" -le 255 ] || return 1
    done
    return 0
}

# 校验监听地址是否合法（1.0.6 新增，install/upgrade/config 共用；1.0.9 支持指定网卡）
# 1.0.9 起合法取值：
#   a) 「自动/全部网卡」：auto、空、0.0.0.0、::、[::] —— 统一规范化为空 host（空字符串）；
#   b) 「指定网卡」：本机网卡的 IPv4 字面量（如 192.168.1.10、127.0.0.1）—— 原样返回该 IP。
# 具体网卡地址只作用于管理台 web_addr（:4433）；节点通信 api_addr 恒为 host 留空的 ":4434"，
# 原因见 hfish_api_listen_addr 注释（HFish 3.3.6 用 "https://127.0.0.1" + api_addr 拼内置节点
# 上报地址，api_addr 一旦带 host 就会把该 host 直接拼在 "127.0.0.1" 之后，得到无法解析的主机名，
# 导致内置节点永久离线）；因此这里只把具体 IPv4 用于管理台 web_addr，绝不用于 api_addr。
# 成功：stdout 输出规范化后的 host（空字符串 = 全部网卡，或具体 IPv4），返回 0；
# 失败：stdout 输出原因，返回 1。
hfish_validate_bind() {
    local v="${1:-}"
    case "${v}" in
        ""|0.0.0.0|::|"[::]"|auto|AUTO|Auto)
            printf '%s' ""
            return 0
            ;;
    esac
    case "${v}" in
        *:*)
            # 未加中括号的 IPv6 地址、或顺手填了端口，都会在这里被拦下
            printf '不支持带端口或 IPv6 地址的取值，端口由应用固定为 %s/%s；请选择「自动」或填写本机网卡的 IPv4 地址' \
                "${HFISH_WEB_PORT}" "${HFISH_API_PORT}"
            return 1
            ;;
    esac
    if hfish_is_ipv4 "${v}"; then
        printf '%s' "${v}"
        return 0
    fi
    printf '不是合法的 IPv4 地址：请选择「自动」，或填写形如 192.168.1.10 的本机网卡地址（不要带端口）'
    return 1
}

# 监听网卡地址：向导变量优先，其次安装状态，默认全部网卡（自动）
# 1.0.9 起支持「自动」（返回空 host）与「指定网卡」（返回该网卡 IPv4）两种结果。
# 向导取值约定（wizard/config）：
#   auto（默认）/ 空 / 0.0.0.0 / :: / [::]  -> 自动，全部网卡
#   custom                                  -> 读取 wizard_bind_custom 中的手动地址
#   具体 IPv4（如 192.168.1.10）             -> 该网卡（兼容历史状态文件中的旧值）
# 校验失败返回 1，原因写入 HFISH_BIND_ERROR。
hfish_opt_bind() {
    local v="${wizard_bind_addr:-}" normalized="" fb=""
    # 1.1.1：「手动填写网卡地址」只在与它对应的选项（custom）下生效。
    # 平台向导没有按字段取值做条件显示的属性，无法把该输入项真正隐藏，
    # 因此统一在取值层忽略非 custom 时的手填内容，保证行为与界面提示一致。
    case "${v}" in
        custom|CUSTOM|Custom) : ;;
        *)
            if [ -n "${wizard_bind_custom:-}" ]; then
                hfish_log "bind: 监听地址=${v:-<空>}，忽略手动填写的网卡地址 ${wizard_bind_custom}（仅「手动填写网卡地址...」时生效）"
            fi
            ;;
    esac
    case "${v}" in
        custom|CUSTOM|Custom)
            v="${wizard_bind_custom:-}"
            # 选了「手动填写」却没填：退回自动，不因空输入打断配置提交或启动
            [ -n "${v}" ] || v="auto"
            ;;
    esac
    [ -z "${v}" ] && v="$(hfish_state_get bind_addr 2>/dev/null)"
    [ -z "${v}" ] && v="${HFISH_DEFAULT_BIND}"
    # 1.0.9 启动自愈标记：上次启动判定该地址已不在本机并回退为「自动」，
    # 平台若把同一个旧 wizard_bind_addr 重新注入，这里继续按自动处理，不再重复回退。
    if [ -f "${HFISH_BIND_FALLBACK_FILE}" ]; then
        fb="$(sed -n '1p' "${HFISH_BIND_FALLBACK_FILE}" 2>/dev/null)"
        if [ -n "${fb}" ] && [ "${v}" = "${fb}" ]; then
            HFISH_BIND_ERROR=""
            printf '%s' ""
            return 0
        fi
    fi
    if normalized="$(hfish_validate_bind "${v}")"; then
        HFISH_BIND_ERROR=""
        printf '%s' "${normalized}"
        return 0
    fi
    HFISH_BIND_ERROR="${normalized}"
    return 1
}

# 组合出 config.toml 中使用的监听地址（host 留空的 ":端口"）
# $1 = 端口
#
# 设备故障背景（1.0.6 根因）：1.0.5 及以前开启 IPv6 时把地址拼成 ":::4433"（IPv6 通配
# "::" 与端口直接拼接，缺少中括号），Go 的 net.Listen 会以
# "listen tcp: address :::4433: too many colons in address" 拒绝，HFish 主程序根本不监听
# 4433，平台 120 秒健康检查超时后回滚，用户看到的就是"一开 IPv6 就启用失败"。
# 即使写成 "[::]:4433"，在 net.ipv6.bindv6only=1 的机器上只监听 IPv6，平台 IPv4 探测同样连不上。
#
# 设备故障背景（1.0.8 根因）：1.0.7 及以前关闭 IPv6（默认分支）时写入 "0.0.0.0:4433" /
# "0.0.0.0:4434"。HFish 3.3.6 内部按 "https://127.0.0.1" + api_addr 拼接内置节点心跳/上报
# 地址，于是拼出 "https://127.0.10.0.0.0:4434"，上报必然 DNS 解析失败（server.log 实证：
# post client data err: dial tcp: lookup 127.0.10.0.0.0: no such host），控制台因此长期显示
# 内置节点离线，且重启不会自愈。
#
# 监听口径（1.2.8）：应用只监听 IPv4，不提供也不写入任何 IPv6 监听形态。
#   - web_addr：固定回环 "127.0.0.1:14433"（HFISH_WEB_INNER_PORT）；对外 4433 由包内
#     python 前置转发进程绑 "0.0.0.0:4433" 提供，ss 上只出现 IPv4 通配与 IPv4 回环；
#   - api_addr：本机默认路由网卡的 IPv4 "<IP>:4434"（不能写 "0.0.0.0:4434"，HFish 用
#     "https://127.0.0.1" + api_addr 拼内置节点上报地址，会拼出 "https://127.0.10.0.0.0:4434"
#     导致内置节点长期离线；1.0.8 设备实证、1.2.5 回归复现）；
#   - 取不到本机 IPv4 时 api_addr 回退 "0.0.0.0:端口"，并由内置节点自愈段把
#     clients.server_addr 固定为 "https://本机IPv4:端口"。
# 安装向导与应用设置不再提供监听地址与网络选项，恒按上述自动策略生成。
hfish_listen_addr() {
    local port="${1:-}"
    case "${port}" in
        ''|*[!0-9]*) return 1 ;;
    esac
    printf ':%s' "${port}"
}

# 当前生效的绑定网卡 host（空 = 自动/全部网卡），由 hfish_refresh_bind_host 刷新
HFISH_BIND_HOST=""

# 解析当前生效的绑定网卡并缓存到 HFISH_BIND_HOST
# 解析失败（向导/状态里的地址非法）时把 host 置空（等价自动），并通过 HFISH_BIND_ERROR 保留原因，
# 避免一个历史非法值把配置提交或启动直接卡死
hfish_refresh_bind_host() {
    local host=""
    if host="$(hfish_opt_bind 2>/dev/null)"; then
        HFISH_BIND_HOST="${host}"
        return 0
    fi
    HFISH_BIND_HOST=""
    return 1
}

# IPv4 通配写法：应用只监听 IPv4，必须显式绑定 0.0.0.0，空 host 会形成双栈监听
# $1 = 端口
hfish_ipv4_wildcard_addr() {
    printf '0.0.0.0:%s' "${1:-}"
}

# 管理台对外监听地址：前置转发进程绑定的地址（显式 IPv4 通配）
hfish_web_forward_addr() {
    hfish_ipv4_wildcard_addr "${HFISH_WEB_PORT}"
}

# 管理台 web_addr 的最终写入值：固定 127.0.0.1 + 内部端口（1.2.8）
# 为什么不写通配：HFish 把通配 host 归一成空 host（server.log 记为 "[:4433]"），
#   Go 用 ":端口" 建 AF_INET6 双栈 socket，4433 仍会暴露 IPv6。
# 为什么不写网卡 IPv4（1.2.7 做法）：换 IP / DHCP 续租 / 多网卡 / 容器网桥 /
#   平台从其它地址探测时管理台都不可达，属于硬伤。
# 回环 + 前置转发同时满足「只监听 IPv4」与「全部 IPv4 地址可达」。
hfish_web_listen_addr() {
    printf '127.0.0.1:%s' "${HFISH_WEB_INNER_PORT}"
}

# ---------- 前置转发进程管理（1.2.8） ----------
# 设备实证（fnOS 1.2.1202 / x86）：系统没有 socat / haproxy / busybox，
# 常驻 python3 与 python3.12，因此转发层用 python3 实现，不引入额外依赖。

# python3 解释器
hfish_python_bin() {
    local c
    for c in python3 python3.12 python; do
        if command -v "${c}" >/dev/null 2>&1; then
            printf '%s' "${c}"
            return 0
        fi
    done
    return 1
}

# 转发脚本路径：应用部署目录下的 scripts
hfish_forward_script() {
    local d=""
    if [ -n "${TRIM_APPDEST:-}" ] && [ -f "${TRIM_APPDEST}/scripts/hfish_forward.py" ]; then
        d="${TRIM_APPDEST}/scripts"
    elif [ -n "${SCRIPT_DIR:-}" ] && [ -f "${SCRIPT_DIR}/hfish_forward.py" ]; then
        d="${SCRIPT_DIR}"
    fi
    [ -n "${d}" ] || return 1
    printf '%s/hfish_forward.py' "${d}"
}

# 转发进程是否在跑：以 pid 文件为准（python 自己写入），避免误杀同名 python 进程
hfish_forward_pid() {
    local pid=""
    pid="$(tr -d ' \r\n' < "${HFISH_FORWARD_PID}" 2>/dev/null)"
    [ -n "${pid}" ] || return 1
    hfish_is_pid_alive "${pid}" || return 1
    printf '%s' "${pid}"
}

hfish_forward_stop() {
    local pid="" i=0
    pid="$(hfish_forward_pid)" || pid=""
    if [ -z "${pid}" ]; then
        rm -f "${HFISH_FORWARD_PID}" 2>/dev/null || true
        return 0
    fi
    kill -TERM "${pid}" 2>/dev/null || true
    while [ "${i}" -lt 10 ]; do
        hfish_is_pid_alive "${pid}" || break
        sleep 1
        i=$((i + 1))
    done
    if hfish_is_pid_alive "${pid}"; then
        kill -KILL "${pid}" 2>/dev/null || true
        hfish_log "forward: KILL ${pid}"
    fi
    rm -f "${HFISH_FORWARD_PID}" 2>/dev/null || true
    hfish_log "forward: stopped pid=${pid}"
    return 0
}

# 拉起前置转发。$1 = 运行用户（与 HFish 同一低权限用户，不额外提权）
# 成功返回 0；缺 python3 / 缺脚本 / 端口占用导致 pid 未出现时返回 1，由调用方回滚
hfish_forward_start() {
    local user="${1:-}" py="" script="" i=0
    if ! py="$(hfish_python_bin)"; then
        hfish_log "forward: ERROR 未找到 python3（且系统无 socat/haproxy），无法提供对外管理台入口"
        return 1
    fi
    if ! script="$(hfish_forward_script)"; then
        hfish_log "forward: ERROR 部署目录缺少 hfish_forward.py，无法提供对外管理台入口"
        return 1
    fi
    hfish_forward_stop >/dev/null 2>&1 || true
    hfish_log "forward: start listen=$(hfish_web_forward_addr) target=127.0.0.1:${HFISH_WEB_INNER_PORT} python=${py} script=${script} user=${user:-当前用户}"
    if [ -n "${user}" ] && [ "$(id -u 2>/dev/null)" = "0" ] && command -v runuser >/dev/null 2>&1; then
        setsid runuser -u "${user}" -- "${py}" "${script}" \
            --listen "$(hfish_web_forward_addr)" \
            --target "127.0.0.1:${HFISH_WEB_INNER_PORT}" \
            --pid-file "${HFISH_FORWARD_PID}" \
            >>"${HFISH_FORWARD_LOG}" 2>&1 &
    else
        setsid "${py}" "${script}" \
            --listen "$(hfish_web_forward_addr)" \
            --target "127.0.0.1:${HFISH_WEB_INNER_PORT}" \
            --pid-file "${HFISH_FORWARD_PID}" \
            >>"${HFISH_FORWARD_LOG}" 2>&1 &
    fi
    while [ "${i}" -lt 15 ]; do
        if hfish_forward_pid >/dev/null 2>&1; then
            hfish_log "forward: ready pid=$(hfish_forward_pid)"
            return 0
        fi
        sleep 1
        i=$((i + 1))
    done
    hfish_log "forward: ERROR 15 秒内未拿到转发进程 pid（端口可能被占用），日志尾部：$(tail -n 5 "${HFISH_FORWARD_LOG}" 2>/dev/null | tr '\n' ' ')"
    return 1
}

# 节点通信 api_addr：始终绑本机默认路由网卡的 IPv4（仅 IPv4，且 HFish 拼出的上报地址可解析）；
# 取不到本机 IPv4 → 回退 "0.0.0.0:端口"，由内置节点自愈段纠正 clients.server_addr
hfish_api_listen_addr() {
    local ip=""
    if ip="$(hfish_primary_ipv4)"; then
        printf '%s:%s' "${ip}" "${HFISH_API_PORT}"
        return 0
    fi
    hfish_ipv4_wildcard_addr "${HFISH_API_PORT}"
}

# 本机默认路由网卡的 IPv4（api_addr 用它，避免 "0.0.0.0" 污染内置节点上报地址）
# 取不到时返回 1，由调用方回退 IPv4 通配
hfish_primary_ipv4() {
    local ip=""
    if command -v ip >/dev/null 2>&1; then
        ip="$(ip -4 route get 1.1.1.1 2>/dev/null \
            | awk '{ for (i = 1; i <= NF; i++) if ($i == "src") { print $(i + 1); exit } }')"
        if [ -z "${ip}" ]; then
            ip="$(ip -4 route show default 2>/dev/null \
                | awk '{ for (i = 1; i <= NF; i++) if ($i == "src") { print $(i + 1); exit } }')"
        fi
    fi
    case "${ip}" in
        ''|0.0.0.0|127.*|*[!0-9.]*) ip="" ;;
    esac
    if [ -z "${ip}" ]; then
        ip="$(hfish_iface_ipv4_list 2>/dev/null | tr ' ' '\n' | head -n 1)"
    fi
    case "${ip}" in
        ''|*[!0-9.]*) return 1 ;;
    esac
    printf '%s' "${ip}"
}

# 本机所有 IPv4 地址（不含 127.0.0.1 / 0.0.0.0，一行一个），用于「指定网卡」校验与提示
hfish_iface_ipv4_list() {
    local out=""
    if command -v ip >/dev/null 2>&1; then
        out="$(ip -4 -o addr show 2>/dev/null | awk '{print $4}' | sed 's|/.*||')"
    fi
    if [ -z "${out}" ] && command -v ifconfig >/dev/null 2>&1; then
        out="$(ifconfig 2>/dev/null | awk '/inet (addr:)?[0-9]/{ for(i=1;i<=NF;i++) if ($i ~ /^inet$/ || $i ~ /^addr:/) { a=$i; sub(/^addr:/,"",a); print a } }')"
    fi
    printf '%s\n' "${out}" | { grep -E '^[0-9]+(\.[0-9]+){3}$' || true; } \
        | grep -Ev '^(0\.0\.0\.0|127\.|255\.)' | sort -u | tr '\n' ' ' | sed -e 's/[[:space:]]*$//'
}

# 指定网卡地址当前是否存在于本机（网卡下线、DHCP 换址后旧值会失效）
# 回环地址永远视为存在（127.0.0.0/8 由内核在 lo 上应答）
hfish_iface_has_addr() {
    local ip="${1:-}" list=""
    case "${ip}" in
        '') return 1 ;;
        127.*) return 0 ;;
    esac
    hfish_is_ipv4 "${ip}" || return 1
    list=" $(hfish_iface_ipv4_list) "
    case "${list}" in
        *" ${ip} "*) return 0 ;;
    esac
    return 1
}

# 本机 IPv4 与网卡名映射（每行 "IP 网卡名"）；1.1.9 起见不到「监听地址」字段，
# 该映射只服务于历史配置的绑定校验与自检脚本
hfish_iface_ipv4_map() {
    local raw=""
    if command -v ip >/dev/null 2>&1; then
        raw="$(ip -4 -o addr show 2>/dev/null | awk '{split($4,a,"/"); if (a[1]!="" && $2!="") print a[1]" "$2}')"
    fi
    if [ -z "${raw}" ] && command -v ifconfig >/dev/null 2>&1; then
        raw="$(ifconfig 2>/dev/null | awk '
            /^[^ \t]/ { iface=$1; sub(/:$/,"",iface) }
            /inet / || /inet addr:/ {
                for (i=1;i<=NF;i++) if ($i ~ /^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$/) { print $i" "iface; break }
            }')"
    fi
    printf '%s\n' "${raw}" \
        | awk 'NF>=2 && $1 !~ /^0\./ && $1 !~ /^127\./ && $1 !~ /^255\./ && !seen[$1]++'
}

# 把本机网卡 IPv4 写入 wizard/config 的「监听地址」options（1.0.9）
# $1 = wizard/config 路径，其余参数 = "IP@网卡名"
# 平台设置页的下拉候选只能来自 wizard/config 的静态 options，控件本身不支持运行时枚举网卡（1.1.9 起该字段已移除，以下逻辑仅作历史兼容）；
# 所以只能在安装/升级/保存/启动这些后端时点把当时的网卡写进配置文件，属于「尽力而为」：
# 成功返回 0，缺少 python/node 或 JSON 结构不符返回 1（调用方退回静态候选（自动 / 手动填写），不得报错阻断）。
hfish_write_bind_options() {
    local file="$1"; shift
    local py=""
    if command -v python3 >/dev/null 2>&1; then
        py="python3"
    elif command -v python >/dev/null 2>&1; then
        py="python"
    else
        return 1
    fi
    "${py}" - "${file}" "$@" <<'PYEOF'
import json
import os
import sys

path = sys.argv[1]
pairs = []
for arg in sys.argv[2:]:
    ip, _, iface = arg.partition("@")
    ip = ip.strip()
    if not ip or any(p[0] == ip for p in pairs):
        continue
    pairs.append((ip, iface.strip()))

try:
    with open(path, "r", encoding="utf-8") as fh:
        doc = json.load(fh)
except Exception:
    sys.exit(3)

steps = doc if isinstance(doc, list) else [doc]
hit = False
for step in steps:
    if not isinstance(step, dict):
        continue
    for item in step.get("items", []) or []:
        if isinstance(item, dict) and item.get("field") == "wizard_bind_addr":
            opts = [
                {"label": "自动（全部网卡）", "value": "auto"},
            ]
            for ip, iface in pairs:
                opts.append({"label": "%s（%s）" % (ip, iface) if iface else ip, "value": ip})
            opts.append({"label": "手动填写网卡地址...", "value": "custom"})
            item["options"] = opts
            hit = True
if not hit:
    sys.exit(2)

tmp = path + ".tmp.inject"
try:
    with open(tmp, "w", encoding="utf-8") as fh:
        json.dump(steps if isinstance(doc, list) else steps[0], fh, ensure_ascii=False, indent=2)
        fh.write("\n")
    os.replace(tmp, path)
except Exception:
    try:
        os.unlink(tmp)
    except Exception:
        pass
    sys.exit(4)
sys.exit(0)
PYEOF
}

# 探测运行时可写的 wizard/config 并把本机 IPv4 注入候选（1.0.9 引入；1.1.9 起向导无该字段，找不到就跳过）
# $1 = 触发时点标记（install / upgrade / config / start）
# 成功：返回 0 并写标记文件 ${HFISH_BIND_OPTIONS_FILE}；失败：返回 1，仅记日志，不阻断主流程。
hfish_inject_bind_options() {
    local tag="${1:-install}" map="" f="" rc=1 ok_file="" rc_file="" args=() cands=() _ip="" _iface=""
    map="$(hfish_iface_ipv4_map)"
    if [ -z "${map}" ]; then
        hfish_log "wizard inject[${tag}]: 未获取到本机网卡 IPv4，跳过候选注入；页面显示静态候选（自动 / 手动填写），手动填写仍可用"
        return 1
    fi
    while read -r _ip _iface; do
        [ -n "${_ip}" ] || continue
        args+=("${_ip}@${_iface}")
    done <<EOF
${map}
EOF
    # 候选路径按可能性排序：应用根（var/apps/<app>/wizard）、应用目录内、包解压临时目录
    if [ -n "${TRIM_APPDEST:-}" ]; then
        cands+=("$(dirname "${TRIM_APPDEST%/}")/wizard/config")
        cands+=("${TRIM_APPDEST%/}/wizard/config")
    fi
    if [ -n "${TRIM_APPNAME:-}" ]; then
        cands+=("/var/apps/${TRIM_APPNAME}/wizard/config")
    fi
    cands+=("/var/apps/HFishLite/wizard/config")
    if [ -n "${TRIM_PKGINST_TEMP_DIR:-}" ] && [ -d "${TRIM_PKGINST_TEMP_DIR}" ]; then
        cands+=("${TRIM_PKGINST_TEMP_DIR%/}/wizard/config")
    fi
    for f in "${cands[@]}"; do
        [ -f "${f}" ] || continue
        [ -w "${f}" ] || continue
        if hfish_write_bind_options "${f}" "${args[@]}"; then
            ok_file="${f}"
            rc=0
            break
        else
            rc_file="${rc_file} ${f}(rc=$?)"
        fi
    done
    if [ "${rc}" -eq 0 ]; then
        {
            printf 'injected_at=%s\n' "$(date -u '+%Y-%m-%dT%H:%M:%SZ' 2>/dev/null)"
            printf 'target=%s\n' "${ok_file}"
            printf 'trigger=%s\n' "${tag}"
            printf 'ips=%s\n' "$(printf '%s\n' "${map}" | awk '{printf "%s%s", (NR>1?",":""), $1}')"
        } > "${HFISH_BIND_OPTIONS_FILE}" 2>/dev/null \
            || hfish_log "warn: wizard inject: 写入 ${HFISH_BIND_OPTIONS_FILE} 失败（不影响页面候选）"
        hfish_log "wizard inject[${tag}]: 已注入本机网卡候选 -> ${ok_file}，ips=[$(printf '%s\n' "${map}" | awk '{printf "%s%s", (NR>1?",":""), $1}')]"
        return 0
    fi
    hfish_log "wizard inject[${tag}]: 未找到可写的 wizard/config（候选：$(printf '%s ' "${cands[@]}") 失败：${rc_file:-无}），页面保持静态候选（自动 / 手动填写），后端仍接受任意本机 IPv4"
    return 1
}

# 所选监听网卡地址已不存在时的启动自愈（1.0.9）
# $1 = 标记（start / config / preflight 等，仅用于日志）
# 背景：用户可能把监听地址锁定到某块网卡（如 192.168.1.10），此后网卡换址（DHCP 重租、
# 网卡下线、迁移机器）会让 web_addr 指向一个本机不存在的地址，Go 的 net.Listen 直接报
# "cannot assign requested address"，管理台彻底不可达 —— 这是比"暴露面变大"更严重的问题。
# 因此这里以「可用性优先」：一旦发现所选地址不在本机，自动清理为回环监听，
# 清空向导与状态文件中的地址，并写明确日志，保证管理台始终能起来。
# 触发回退返回 0（stdout 输出被丢弃的旧地址）；无需回退返回 1。
hfish_heal_bind_addr() {
    local tag="${1:-start}" host="" prev="" list=""
    hfish_refresh_bind_host >/dev/null 2>&1 || true
    host="${HFISH_BIND_HOST:-}"
    [ -n "${host}" ] || return 1
    hfish_iface_has_addr "${host}" && return 1
    prev="${host}"
    list="$(hfish_iface_ipv4_list)"
    # 清掉向导变量（本进程内的）与状态文件，让后续 hfish_opt_bind 回到 auto
    wizard_bind_addr="auto"
    wizard_bind_custom=""
    HFISH_BIND_HOST=""
    hfish_state_set bind_addr "0.0.0.0" >/dev/null 2>&1 \
        || hfish_log "warn: bind heal: 写入状态文件 ${HFISH_STATE_FILE} 失败，本次启动按「自动」处理"
    # 落一份回退标记：启动脚本可能被平台重新注入旧的 wizard_bind_addr 环境变量，
    # 仅改本进程变量与状态文件不足以压住它，hfish_opt_bind 会用这个标记把同一旧地址继续按自动处理。
    printf '%s\n' "${prev}" > "${HFISH_BIND_FALLBACK_FILE}" 2>/dev/null \
        || hfish_log "warn: bind heal: 写入 ${HFISH_BIND_FALLBACK_FILE} 失败，若平台重新注入旧地址可能触发再次回退"
    hfish_log "bind heal[${tag}]: 所选监听网卡地址 ${prev} 当前不在本机（当前可用网卡 IPv4：[${list}]），已自动回退为回环监听，管理台 web_addr 固定为 $(hfish_web_listen_addr)，对外 ${HFISH_WEB_PORT} 由前置转发进程绑 0.0.0.0 提供。1.2.8 起监听地址恒为回环，无需也无法在应用设置里重新选择。"
    printf '%s' "${prev}"
    return 0
}

# 当前策略期望的监听协议族
#   应用只监听 IPv4，期望协议族恒为 "v4"（1.2.6 移除 IPv6 能力后不再存在双栈形态）。
# 因此这里按实际内核能力收敛期望值。
hfish_expect_families() {
    printf 'v4'
}

# 历史兼容占位函数：应用只监听 IPv4，不再读取任何内核开关（0=允许，1=只收 IPv6）
# 恒返回 na，仅用于历史调用点的日志占位，
# 不受该 sysctl 影响；把实际值写进日志便于用户核对平台探测结果。
hfish_bindv6only() {
    # 应用只监听 IPv4，该值仅用于兼容历史调用点的日志占位
    printf 'na'
}

# 历史兼容占位函数：应用只监听 IPv4，不再探测内核能力
hfish_ipv6_support() {
    # 应用只监听 IPv4，不再探测内核 IPv6 能力
    printf 'no'
}

# 校验 config.toml 中的监听地址是否合法（1.0.8 收紧，1.0.9 放开管理台）
# $1 = 地址值；$2 = 键名（web_addr / api_addr，缺省按 web_addr 处理）
#   api_addr：唯一合法写法是 host 留空的 ":端口"（HFish 用 "https://127.0.0.1"+api_addr 拼内置节点
#             上报地址，任何非空 host 都会被拼成无法解析的主机，内置节点永久离线）；
#   web_addr：1.2.8 起固定为回环 "127.0.0.1:14433"（前置转发对外），回环地址由
#             hfish_iface_has_addr 直接视为存在；同时仍接受主机留空的 ":端口" 与其它
#             本机网卡 IPv4 的 "IP:端口"，用于兜底历史配置。
# "0.0.0.0:4433"、"[::]:4433"、":::4433" 一律拒绝。
# 失败时 stdout 输出原因，返回 1
hfish_validate_listen_addr() {
    local v="${1:-}" key="${2:-web_addr}" host="" port=""
    case "${v}" in
        "")
            printf '监听地址为空'
            return 1
            ;;
        *'['*|*']'*)
            printf '不支持带方括号的地址（应用只监听 IPv4，只接受 "IP:端口" 或 ":端口"）'
            return 1
            ;;
        :*)
            host=""
            port="${v#:}"
            ;;
        *:*:*)
            printf '冒号过多（只接受 IPv4 的 "IP:端口" 或 ":端口"）'
            return 1
            ;;
        *:*)
            host="${v%:*}"
            port="${v##*:}"
            ;;
        *)
            printf '缺少端口（应形如 "0.0.0.0:4433"）'
            return 1
            ;;
    esac
    case "${port}" in
        ''|*[!0-9]*)
            printf '端口必须是数字'
            return 1
            ;;
    esac
    [ "$((10#${port}))" -ge 1 ] && [ "$((10#${port}))" -le 65535 ] || {
        printf '端口必须在 1-65535 之间'
        return 1
    }
    [ -z "${host}" ] && return 0
    if [ "${host}" = "0.0.0.0" ]; then
        return 0
    fi
    if [ "${key}" = "api_addr" ]; then
        if ! hfish_is_ipv4 "${host}"; then
            printf 'host 只接受留空的 ":%s"、IPv4 通配 "0.0.0.0:%s" 或本机网卡 IPv4；当前 "%s"' \
                "${port}" "${port}" "${v}"
            return 1
        fi
        if ! hfish_iface_has_addr "${host}"; then
            printf '本机不存在网卡地址 "%s"（当前可用：%s），api_addr 必须指向本机 IPv4' \
                "${host}" "$(hfish_iface_ipv4_list)"
            return 1
        fi
        return 0
    fi
    if ! hfish_is_ipv4 "${host}"; then
        printf 'host 只接受本机网卡的 IPv4 地址（如 192.168.1.10），当前 "%s"' "${host}"
        return 1
    fi
    if ! hfish_iface_has_addr "${host}"; then
        printf '本机不存在网卡地址 "%s"（当前可用：%s），请重新选择监听网卡' \
            "${host}" "$(hfish_iface_ipv4_list)"
        return 1
    fi
    return 0
}

# 读取 config.toml 中某个监听键的当前值（去引号、去空白）
hfish_read_toml_addr() {
    local file="$1" key="$2" line=""
    [ -f "${file}" ] || return 1
    line="$(grep -E "^[[:space:]]*${key}[[:space:]]*=" "${file}" 2>/dev/null | head -n 1 | tr -d '\r')"
    [ -n "${line}" ] || return 1
    line="${line#*=}"
    line="$(printf '%s' "${line}" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e 's/^"//' -e 's/"$//')"
    printf '%s' "${line}"
}

# 端口实际监听地址列表（一行内空格分隔，如 "0.0.0.0 [::] 127.0.0.1"）
hfish_listen_snapshot() {
    local p="$1" out=""
    if command -v ss >/dev/null 2>&1; then
        out="$(ss -Htln 2>/dev/null \
            | awk -v port="${p}" '{ a=$4; if (a ~ (":" port "$")) { sub(":" port "$", "", a); print a } }' \
            | sort -u | tr '\n' ' ')"
    elif command -v netstat >/dev/null 2>&1; then
        out="$(netstat -ltn 2>/dev/null \
            | awk -v port="${p}" '{ a=$4; if (a ~ (":" port "$")) { sub(":" port "$", "", a); print a } }' \
            | sort -u | tr '\n' ' ')"
    fi
    printf '%s' "$(printf '%s' "${out}" | sed -e 's/[[:space:]]\+/ /g' -e 's/^ //' -e 's/ $//')"
}

# 回环实际连接测试（bash 内建 /dev/tcp，不依赖 nc/curl）
hfish_port_connect() {
    local host="$1" p="$2"
    (exec 3<>"/dev/tcp/${host}/${p}") >/dev/null 2>&1 || return 1
    exec 3<&- 2>/dev/null || true
    return 0
}

# 端口实际可用的协议族，输出形如 "v4 v6" / "v4" / "v6"，都不通时输出空
# 说明：ss 只反映绑定地址，双栈 socket 只显示 [::]；bindv6only=1 时 [::] 又可能只收
# 因此除读 ss 外，再用回环 IPv4 实际连一次来校正，避免误判。
hfish_listen_families() {
    local p="$1" addrs="" a="" v4=0 out=""
    addrs="$(hfish_listen_snapshot "${p}")"
    for a in ${addrs}; do
        case "${a}" in
            *:*) ;;
            *) v4=1 ;;
        esac
    done
    if [ "${v4}" = "0" ] && hfish_port_connect 127.0.0.1 "${p}"; then
        v4=1
    fi
    [ "${v4}" = "1" ] && out="v4"
    printf '%s' "${out}"
}

# 把监听诊断一次性写入 install-debug.log（实际地址、协议族、bindv6only、config.toml 内容）
# $1 = 标记（如 preflight / start-failed）
hfish_dump_listen_diag() {
    local tag="${1:-listen}" cfg="${HFISH_DATA_DIR}/config.toml" bind_now="" line="" family="" i=0
    bind_now="$(hfish_opt_bind 2>/dev/null)" || bind_now="非法(${HFISH_BIND_ERROR:-unknown})"
    hfish_log "listen diag[${tag}]: listen_mode=ipv4-only bind=${bind_now}"
    hfish_log "listen diag[${tag}]: expect web=$(hfish_web_listen_addr) api=$(hfish_api_listen_addr) families=[$(hfish_expect_families)] iface_ipv4=[$(hfish_iface_ipv4_list)]"
    for i in "${HFISH_WEB_PORT}" "${HFISH_API_PORT}"; do
        family="$(hfish_listen_families "${i}")"
        hfish_log "listen diag[${tag}]: port ${i} addrs=[$(hfish_listen_snapshot "${i}")] families=[${family:-none}]"
    done
    if [ -f "${cfg}" ]; then
        hfish_log "listen diag[${tag}]: web_addr=$(hfish_read_toml_addr "${cfg}" web_addr 2>/dev/null || printf '<缺失>') api_addr=$(hfish_read_toml_addr "${cfg}" api_addr 2>/dev/null || printf '<缺失>')"
        # config.toml 全文（截断到 80 行）便于离线复核监听段与 [webapp] 之外的关键项
        while IFS= read -r line; do
            hfish_log "listen diag[${tag}]: cfg| ${line}"
        done < <(head -n 80 "${cfg}" 2>/dev/null)
    else
        hfish_log "listen diag[${tag}]: ${cfg} 不存在"
    fi
    return 0
}

# ---------- 端口配置写入 ----------

hfish_set_toml_addr() {
    # $1 = 配置文件，$2 = web_addr|api_addr，$3 = 值（如 0.0.0.0:4433 / :4433）
    local file="$1" key="$2" value="$3" why=""
    [ -f "${file}" ] || return 1
    # 写入前先校验：非法值一旦落盘，HFish 主程序会直接拒绝监听，平台只能看到
    # "120 秒未就绪"，排查成本极高，因此在这里就挡住（1.0.6）
    if ! why="$(hfish_validate_listen_addr "${value}" "${key}")"; then
        hfish_log "ERROR: 拒绝写入非法监听地址 ${key}=\"${value}\"（原因：${why}）"
        return 1
    fi
    if grep -qE "^[[:space:]]*${key}[[:space:]]*=" "${file}" 2>/dev/null; then
        sed -i -E "s|^[[:space:]]*${key}[[:space:]]*=.*|    ${key} = \"${value}\"|" "${file}" 2>/dev/null || return 1
        return 0
    fi
    # 模板中不存在该键时补写，保证显式监听地址真正生效
    printf '\n    %s = "%s"\n' "${key}" "${value}" >> "${file}" 2>/dev/null || return 1
    return 0
}

# 兼容旧名：历史脚本以端口形式调用
hfish_set_toml_port() {
    hfish_set_toml_addr "$1" "$2" "$3"
}

# 把 web_addr / api_addr 按当前监听网卡一次性写入配置（只写 IPv4）
# 1.2.8 起 web_addr 恒为回环 "127.0.0.1:${HFISH_WEB_INNER_PORT}"（对外 4433 由前置转发提供）；
#       历史状态里的网卡 IPv4 已被忽略，兼容分支只保留解析与自愈，不再影响落盘值。
#       api_addr 恒为本机默认路由网卡 IPv4 的 "<IP>:端口"（保证内置节点上报地址可解析）。
hfish_apply_listen_config() {
    local cfg="${HFISH_DATA_DIR}/config.toml" web="" api=""
    [ -f "${cfg}" ] || return 1
    web="$(hfish_web_listen_addr)" || return 1
    api="$(hfish_api_listen_addr)" || return 1
    hfish_set_toml_addr "${cfg}" "web_addr" "${web}" || return 1
    hfish_set_toml_addr "${cfg}" "api_addr" "${api}" || return 1
    hfish_log "listen config applied: mode=ipv4-only web_addr=\"${web}\" api_addr=\"${api}\" forward=$(hfish_web_forward_addr) expected_server_addr=$(hfish_node_expected_server_addr) note=管理台 HFish 只绑回环 127.0.0.1:${HFISH_WEB_INNER_PORT}，对外 ${HFISH_WEB_PORT} 由前置转发进程绑 0.0.0.0 提供（纯 IPv4 通配、任意 IPv4 地址可达）；api_addr 绑本机网卡 IPv4，使内置节点上报地址可解析"
    return 0
}

# ---------- 安装向导网络设置落盘（1.1.1） ----------
# 1.2.8 起向导不再提供监听地址字段：wizard_bind_addr 仅为兼容历史配置而解析，落盘值固定为
# 回环；wizard_bind_custom 恒为空；安装向导与应用设置不提交任何网络开关，
# 安装阶段由 hfish_install.sh 的 ensure_config 首次写入 config.toml；本函数在安装回调里再显式复核一次，
# 把选择持久化到状态文件并按当前配置重写 web_addr / api_addr，保证「安装时设置 = 初始配置」。
# 任何失败只记日志不阻断安装。
# $1 = 调用场景（install/upgrade），仅用于日志。
hfish_apply_wizard_network() {
    local ctx="${1:-install}" cfg="${HFISH_DATA_DIR}/config.toml"
    if [ ! -f "${cfg}" ]; then
        hfish_log "${ctx}: config.toml 尚未生成，跳过监听配置复核"
        return 0
    fi
    if hfish_apply_listen_config; then
        hfish_log "${ctx}: 监听配置已复核并写入 ${cfg}"
    else
        hfish_log "warn: ${ctx}: 监听配置复核失败（数据目录权限？），安装继续"
    fi
    return 0
}

# ---------- 内置节点上报地址自愈（1.0.8） ----------
# 设备实证（1.0.7）：
#   config.toml: web_addr="0.0.0.0:4433" api_addr="0.0.0.0:4434"
#   数据库 clients 表唯一行：client_name=内置节点, client_ip=172.18.109.34,
#     server_addr="https://127.0.10.0.0.0:4434", client_status=0, report_time=1970-01-01
#   server.log：post client data err: Post "https://127.0.10.0.0.0:4434/api/v1/report/data?...":
#     dial tcp: lookup 127.0.10.0.0.0: no such host（11:19:32 起共 28 条）
# 结论：server_addr 由 HFish 用 "https://127.0.0.1" + api_addr 拼接生成，一旦历史配置把
# api_addr 写成 "0.0.0.0:4434" 就会固化成一条非法记录；重启只会重写 config.toml，
# 不会修正数据库里的历史行，因此内置节点永久离线。
# 本段在「安装 / 升级 / 启动」三条路径上主动检测并纠正这条非法记录，多级兜底：
#   sqlite3 CLI -> python3(sqlite3 模块) -> python(sqlite3 模块) -> 明确失败日志 + 手工处置命令。

# 内置节点上报地址的期望值（1.2.6）：与 api_addr 的实际形态一致且必须可解析
#   api_addr = "<本机IPv4>:端口" → "https://<该IPv4>:端口"
#   api_addr = ":端口"（双栈）/ "0.0.0.0:端口"（回退）→ "https://<本机IPv4>:端口"
# 统一指向本机 IPv4：内置节点在本机访问该地址可通，同时绕开 HFish 用
# "https://127.0.0.1" + 非空 host 拼出 "127.0.10.0.0.0" 这类无法解析的主机
hfish_node_expected_server_addr() {
    local api="" port="" host="" ip=""
    api="$(hfish_read_toml_addr "${HFISH_DATA_DIR}/config.toml" api_addr 2>/dev/null)"
    case "${api}" in
        :*)
            port="${api#:}"
            ;;
        *:*)
            host="${api%:*}"
            port="${api##*:}"
            ;;
        *)
            port="${HFISH_API_PORT}"
            ;;
    esac
    case "${port}" in
        ''|*[!0-9]*) port="${HFISH_API_PORT}" ;;
    esac
    case "${host}" in
        ''|0.0.0.0|127.*) ;;
        *)
            printf 'https://%s:%s' "${host}" "${port}"
            return 0
            ;;
    esac
    if ip="$(hfish_primary_ipv4)"; then
        printf 'https://%s:%s' "${ip}" "${port}"
        return 0
    fi
    printf 'https://127.0.0.1:%s' "${port}"
}

# 数据目录下所有可能的 SQLite 数据库文件（HFish 不同版本目录结构有差异，逐个探测，不写死路径）
hfish_node_db_files() {
    [ -d "${HFISH_DATA_DIR}" ] || return 0
    command -v find >/dev/null 2>&1 || return 0
    find "${HFISH_DATA_DIR}" -maxdepth 3 -type f \
        \( -name '*.db' -o -name '*.sqlite' -o -name '*.sqlite3' \) 2>/dev/null | sort
}

# 可用的 SQLite 执行手段：sqlite3 CLI 优先，其次 python3，最后 python
hfish_sqlite_engine() {
    if command -v sqlite3 >/dev/null 2>&1; then
        printf 'sqlite3'
    elif command -v python3 >/dev/null 2>&1; then
        printf 'python3'
    elif command -v python >/dev/null 2>&1; then
        printf 'python'
    else
        printf 'none'
    fi
}

# 判断 server_addr 是否非法：非法时 stdout 输出原因并返回 0，合法时返回 1
hfish_node_addr_bad() {
    local a="${1:-}" rest="" host="" p="" octet="" oifs=""
    a="$(printf '%s' "${a}" | tr -d ' \t\r\n')"
    [ -n "${a}" ] || { printf 'empty'; return 0; }
    case "${a}" in
        http://*|https://*) rest="${a#*://}" ;;
        *) printf 'no-scheme'; return 0 ;;
    esac
    rest="${rest%%/*}"
    rest="${rest##*@}"
    case "${rest}" in
        \[*)
            case "${rest}" in
                *\]*) return 1 ;;
                *) printf 'bad-ipv6'; return 0 ;;
            esac
            ;;
        *:*:*)
            printf 'bare-ipv6'; return 0
            ;;
        *:*)
            host="${rest%%:*}"
            p="${rest##*:}"
            case "${p}" in
                ''|*[!0-9]*) printf 'bad-port'; return 0 ;;
            esac
            [ "$((10#${p}))" -ge 1 ] && [ "$((10#${p}))" -le 65535 ] || { printf 'bad-port'; return 0; }
            ;;
        *)
            host="${rest}"
            ;;
    esac
    case "${host}" in
        '') printf 'empty-host'; return 0 ;;
        *[!0-9.]*)
            case "${host}" in
                *[!A-Za-z0-9.-]*) printf 'bad-host'; return 0 ;;
            esac
            return 1
            ;;
    esac
    # 纯数字/点：必须是四段且每段 0-255 的 IPv4，且不能是通配地址
    oifs="${IFS}"
    IFS='.'
    # shellcheck disable=SC2086
    set -- ${host}
    IFS="${oifs}"
    [ "$#" -eq 4 ] || { printf 'bad-ipv4'; return 0; }
    for octet in "$@"; do
        case "${octet}" in
            ''|*[!0-9]*) printf 'bad-ipv4'; return 0 ;;
        esac
        [ "${#octet}" -le 3 ] || { printf 'bad-ipv4'; return 0; }
        [ "$((10#${octet}))" -le 255 ] || { printf 'bad-ipv4'; return 0; }
    done
    [ "${host}" = "0.0.0.0" ] && { printf 'wildcard'; return 0; }
    return 1
}

# Python 兜底实现（sqlite3 模块）：输出与 sqlite3 CLI 分支完全一致的行格式
hfish_node_heal_python() {
    local engine="$1" db="$2" exp="$3" prog="" out="" rc=0
    prog="$(cat <<'PYHFISH'
import re
import sqlite3
import sys

db = sys.argv[1]
exp = sys.argv[2]


def reason(addr):
    a = (addr or '').strip()
    if not a:
        return 'empty'
    m = re.match(r'^https?://([^/]+)', a)
    if not m:
        return 'no-scheme'
    rest = m.group(1)
    if '@' in rest:
        rest = rest.rsplit('@', 1)[-1]
    if rest.startswith('['):
        return '' if ']' in rest else 'bad-ipv6'
    if rest.count(':') > 1:
        return 'bare-ipv6'
    host = rest
    if ':' in rest:
        host, _, port = rest.partition(':')
        if not port.isdigit() or not (1 <= int(port) <= 65535):
            return 'bad-port'
    if not host:
        return 'empty-host'
    if re.match(r'^[0-9.]+$', host):
        parts = host.split('.')
        if len(parts) != 4:
            return 'bad-ipv4'
        for p in parts:
            if not p.isdigit() or len(p) > 3 or int(p) > 255:
                return 'bad-ipv4'
        if host == '0.0.0.0':
            return 'wildcard'
        return ''
    if re.match(r'^[A-Za-z0-9][A-Za-z0-9.-]*$', host):
        return ''
    return 'bad-host'


try:
    con = sqlite3.connect(db, timeout=10)
    con.text_factory = lambda b: b.decode('utf-8', 'replace')
    rows = con.execute(
        "SELECT client_id, IFNULL(client_name,''), IFNULL(server_addr,'') FROM clients"
    ).fetchall()
except Exception as exc:  # noqa: BLE001
    print('error reason=%s' % str(exc).replace('\n', ' '))
    sys.exit(3)

total = len(rows)
fixed = 0
for cid, name, addr in rows:
    why = reason(addr)
    if (name or '').strip() == '内置节点' and (addr or '').strip() != exp and not why:
        # 端口/主机与当前 api_addr 不一致（例如改过端口）同样纠正
        why = 'stale'
    if not why:
        continue
    try:
        con.execute("UPDATE clients SET server_addr=? WHERE client_id=?", (exp, cid))
        con.commit()
        fixed += 1
        print('fix client_id=%s name=%s old=%s reason=%s new=%s'
              % (cid, name, addr, why, exp))
    except Exception as exc:  # noqa: BLE001
        try:
            con.rollback()
        except Exception:  # noqa: BLE001
            pass
        print('error client_id=%s reason=%s' % (cid, str(exc).replace('\n', ' ')))

print('done rows=%d fixed=%d' % (total, fixed))
sys.exit(0)
PYHFISH
)"
    out="$(printf '%s\n' "${prog}" | "${engine}" - "${db}" "${exp}" 2>&1)"
    rc=$?
    if [ -n "${out}" ]; then
        printf '%s\n' "${out}"
    fi
    return "${rc}"
}

# sqlite3 CLI 实现
hfish_node_heal_sqlite3() {
    local db="$1" exp="$2" rows="" line="" cid="" name="" addr="" why="" total=0 fixed=0
    rows="$(sqlite3 -separator '|' "${db}" \
        "SELECT client_id, COALESCE(client_name,''), COALESCE(server_addr,'') FROM clients;" 2>/dev/null)"
    local rc=$?
    if [ "${rc}" -ne 0 ]; then
        printf 'error reason=sqlite3 query failed rc=%s\n' "${rc}"
        return 3
    fi
    if [ -z "${rows}" ]; then
        printf 'done rows=0 fixed=0\n'
        return 0
    fi
    while IFS='|' read -r cid name addr; do
        [ -n "${cid}" ] || continue
        total=$((total + 1))
        why="$(hfish_node_addr_bad "${addr}")" || why=""
        if [ "${name}" = "内置节点" ] && [ -z "${why}" ] && [ "${addr}" != "${exp}" ]; then
            why="stale"
        fi
        [ -n "${why}" ] || continue
        if sqlite3 "${db}" "UPDATE clients SET server_addr='${exp}' WHERE client_id='${cid}';" 2>/dev/null; then
            fixed=$((fixed + 1))
            printf 'fix client_id=%s name=%s old=%s reason=%s new=%s\n' "${cid}" "${name}" "${addr}" "${why}" "${exp}"
        else
            printf 'error client_id=%s reason=update failed\n' "${cid}"
        fi
    done <<EOF
${rows}
EOF
    printf 'done rows=%s fixed=%s\n' "${total}" "${fixed}"
    return 0
}

# 入口：在指定阶段自愈内置节点上报地址
# $1 = 阶段标记（install / upgrade / start / config）
hfish_heal_node_server_addr() {
    local stage="${1:-start}" exp="" engine="" dbs="" db="" out="" line="" line_rc=0
    local ndbs=0 nfix=0 nerr=0
    exp="$(hfish_node_expected_server_addr)"
    dbs="$(hfish_node_db_files)"
    if [ -z "${dbs}" ]; then
        hfish_log "node addr heal: stage=${stage} database not found under ${HFISH_DATA_DIR} (skipped)"
        return 0
    fi
    engine="$(hfish_sqlite_engine)"
    if [ "${engine}" = "none" ]; then
        hfish_log "ERROR node addr heal: stage=${stage} 无可用 SQLite 工具（sqlite3 / python3 / python 均不可用），内置节点上报地址无法自动纠正，控制台可能持续显示内置节点离线。手工处置：sqlite3 <数据库文件> \"UPDATE clients SET server_addr='${exp}' WHERE client_name='内置节点';\"，数据库文件位于 ${HFISH_DATA_DIR} 下（可用 ls -l ${HFISH_DATA_DIR}/*.db ${HFISH_DATA_DIR}/database/*.db 定位），或在应用中心重装本应用。"
        return 1
    fi
    hfish_log "node addr heal: stage=${stage} engine=${engine} expected=${exp} dbs=[$(printf '%s' "${dbs}" | tr '\n' ' ')]"
    for db in ${dbs}; do
        ndbs=$((ndbs + 1))
        if [ "${engine}" = "sqlite3" ]; then
            out="$(hfish_node_heal_sqlite3 "${db}" "${exp}" 2>&1)"
        else
            out="$(hfish_node_heal_python "${engine}" "${db}" "${exp}" 2>&1)"
        fi
        line_rc=$?
        if [ -n "${out}" ]; then
            while IFS= read -r line; do
                [ -n "${line}" ] || continue
                case "${line}" in
                    fix\ *) nfix=$((nfix + 1)) ;;
                    error\ *) nerr=$((nerr + 1)) ;;
                esac
                hfish_log "node addr heal: db=${db} ${line}"
            done <<EOF
${out}
EOF
        fi
        if [ "${line_rc}" -ne 0 ] && [ -z "${out}" ]; then
            nerr=$((nerr + 1))
            hfish_log "node addr heal: db=${db} error reason=engine ${engine} exit ${line_rc}"
        fi
    done
    hfish_log "node addr heal: end stage=${stage} dbs=${ndbs} fixed=${nfix} errors=${nerr}"
    if [ "${nerr}" -gt 0 ]; then
        hfish_log "ERROR node addr heal: stage=${stage} 共 ${nerr} 处修正失败（数据库可能被占用或文件只读）。若控制台持续显示内置节点离线，请停止应用后手工执行：sqlite3 <数据库文件> \"UPDATE clients SET server_addr='${exp}' WHERE client_name='内置节点';\""
        return 1
    fi
    return 0
}

# ---------- 版本状态一致性（1.0.5） ----------
# 设备实测故障（HFishLite 1.0.4）：安装部署的版本是 3.3.6，但 HFish 主程序启动后
# 每秒/每 5 秒重复告警 "not found version dir[/vol1/@appdata/HFishLite/hfish/3.3.7]"，
# 服务端进程始终未拉起，4433 端口不监听，平台 120 秒超时后回滚。
# 定位结论（设备数据目录实物取证）：
#   1) 数据目录顶层 hfish/version 标记被写成 {"version":"3.3.7",...}，
#      同时存在未解包的升级包 hfish/server-3.3.7.tgz，但 hfish/3.3.7 目录从未生成；
#   2) 该状态由 HFish 主程序自身在首轮运行期间自动下载升级包后写坏，属「升级未完成」的半成品状态；
#   3) 后续每次启动，主程序都按 version 标记去找 3.3.7 版本目录，找不到即不拉起 server。
# 本段负责把「version 标记 / config.toml 的 version / 实际版本目录」三者对齐到本次实际部署的版本，
# 并把未完成升级留下的 server-<ver>.tgz 移入隔离目录，使启动状态回到可用的稳定组合。
# 注意：这里只移动/改写数据目录内的状态文件，不删除任何程序文件，必要时可用隔离目录原样回滚。

# 数据目录下所有形如 3.3.6 / 3.3 的版本目录名（按版本号升序，一行一个）
hfish_version_dirs() {
    local d
    for d in "${HFISH_DATA_DIR}"/[0-9]*; do
        [ -d "${d}" ] || continue
        basename "${d}"
    done | grep -E '^[0-9]+(\.[0-9]+)+$' | sort -V
    return 0
}

hfish_max_version_dir() {
    hfish_version_dirs | tail -n 1
}

# 版本目录是否完整可用（目录存在且内含主程序）
hfish_dir_has_version() {
    local ver="${1:-}"
    [ -n "${ver}" ] || return 1
    [ -d "${HFISH_DATA_DIR}/${ver}" ] || return 1
    [ -f "${HFISH_DATA_DIR}/${ver}/hfish" ]
}

# 读取数据目录顶层 version 标记里的版本号（兼容 JSON 与纯文本两种写法）
hfish_read_version_mark() {
    local f="${1:-${HFISH_DATA_DIR}/version}" v=""
    [ -f "${f}" ] || return 1
    v="$(sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([0-9][0-9.]*\)".*/\1/p' "${f}" 2>/dev/null | head -n 1)"
    [ -n "${v}" ] || v="$(tr -d ' \t\r\n' < "${f}" 2>/dev/null | sed -n 's/^\([0-9][0-9.]*\)$/\1/p')"
    [ -n "${v}" ] || return 1
    printf '%s' "${v}"
}

# 读取 config.toml 中 [default] 段的 version
hfish_read_config_version() {
    local f="${1:-${HFISH_DATA_DIR}/config.toml}"
    [ -f "${f}" ] || return 1
    awk '
        /^[[:space:]]*\[/ { sec = $0; next }
        sec ~ /^[[:space:]]*\[default\]/ && /^[[:space:]]*version[[:space:]]*=/ {
            v = $0
            sub(/^[^"]*"/, "", v)
            sub(/".*$/, "", v)
            if (v != "") { print v; exit }
        }
    ' "${f}" 2>/dev/null
}

# 把文件移入隔离目录，输出隔离后的新路径
hfish_quarantine_file() {
    local src="${1:-}" tag="${2:-residue}" qdst ts
    [ -f "${src}" ] || return 1
    mkdir -p "${HFISH_QUARANTINE_DIR}" 2>/dev/null || return 1
    ts="$(date '+%Y%m%d%H%M%S')"
    qdst="${HFISH_QUARANTINE_DIR%/}/$(basename "${src}").${tag}.${ts}"
    mv -f "${src}" "${qdst}" 2>/dev/null || return 1
    printf '%s' "${qdst}"
}

# 把 version 标记对齐到实际部署版本 $1
# 输出：ok:<ver> / created / repaired:<old>-><new> / quarantined:<old>-><新路径>
hfish_align_version_mark() {
    local want="${1:-}" mark="${HFISH_DATA_DIR}/version" cur="" q=""
    [ -n "${want}" ] || return 1
    if [ ! -f "${mark}" ]; then
        printf '{"version":"%s"}' "${want}" > "${mark}" 2>/dev/null || return 1
        printf 'created'
        return 0
    fi
    cur="$(hfish_read_version_mark "${mark}" 2>/dev/null)" || cur=""
    if [ "${cur}" = "${want}" ]; then
        printf 'ok:%s' "${cur}"
        return 0
    fi
    # 原件先备份到隔离目录，再仅替换 version 字段，保留 date/desc 等原始内容
    mkdir -p "${HFISH_QUARANTINE_DIR}" 2>/dev/null || true
    cp -p "${mark}" "${HFISH_QUARANTINE_DIR%/}/version.orig.$(date '+%Y%m%d%H%M%S')" 2>/dev/null || true
    sed -i "s/\"version\"[[:space:]]*:[[:space:]]*\"[0-9][0-9.]*\"/\"version\":\"${want}\"/" "${mark}" 2>/dev/null
    if [ "$(hfish_read_version_mark "${mark}" 2>/dev/null)" = "${want}" ]; then
        printf 'repaired:%s->%s' "${cur:-none}" "${want}"
        return 0
    fi
    # 改写失败（格式异常或只读）时改为隔离标记文件，让主程序回退到「扫描最大版本目录」这条已验证可用的分支
    q="$(hfish_quarantine_file "${mark}" "mismatch" 2>/dev/null)" || return 1
    printf 'quarantined:%s->%s' "${cur:-none}" "${q}"
    return 0
}

# 把 config.toml [default] 段的 version 对齐到实际部署版本 $1
hfish_align_config_version() {
    local want="${1:-}" f="${HFISH_DATA_DIR}/config.toml" cur="" tmp=""
    [ -n "${want}" ] || return 1
    [ -f "${f}" ] || return 1
    cur="$(hfish_read_config_version "${f}" 2>/dev/null)" || cur=""
    if [ "${cur}" = "${want}" ]; then
        printf 'ok:%s' "${cur}"
        return 0
    fi
    tmp="${f}.tmp.$$"
    awk -v want="${want}" '
        /^[[:space:]]*\[/ { print; sec = $0; next }
        sec ~ /^[[:space:]]*\[default\]/ && /^[[:space:]]*version[[:space:]]*=/ {
            match($0, /^[[:space:]]*version[[:space:]]*=[[:space:]]*/)
            print substr($0, 1, RLENGTH) "\"" want "\""
            next
        }
        { print }
    ' "${f}" > "${tmp}" 2>/dev/null || { rm -f "${tmp}" 2>/dev/null; return 1; }
    if [ ! -s "${tmp}" ]; then
        rm -f "${tmp}" 2>/dev/null
        return 1
    fi
    mv -f "${tmp}" "${f}" 2>/dev/null || { rm -f "${tmp}" 2>/dev/null; return 1; }
    printf 'repaired:%s->%s' "${cur:-none}" "${want}"
}

# 隔离「版本目录不存在」的升级包残留（server-<ver>.tgz）：这类包是升级中断的产物，
# 留着会让主程序继续按该版本找目录。输出 quarantined:<文件名列表>（无残留时不输出）。
hfish_quarantine_orphan_packages() {
    local tgz name ver q list="" keep="${1:-}"
    for tgz in "${HFISH_DATA_DIR}"/server-*.tgz; do
        [ -f "${tgz}" ] || continue
        name="$(basename "${tgz}")"
        ver="${name#server-}"
        ver="${ver%.tgz}"
        case "${ver}" in
            ''|*[!0-9.]*) continue ;;
        esac
        # 与当前实际部署版本一致、且版本目录存在的包属于正常工作缓存，保留
        if [ -n "${keep}" ] && [ "${ver}" = "${keep}" ] && [ -d "${HFISH_DATA_DIR}/${ver}" ]; then
            continue
        fi
        [ -d "${HFISH_DATA_DIR}/${ver}" ] && continue
        q="$(hfish_quarantine_file "${tgz}" "orphan-package" 2>/dev/null)" || continue
        hfish_log "version-state: quarantined orphan upgrade package ${name}（缺少 ${HFISH_DATA_DIR}/${ver}）-> ${q}"
        list="${list},${name}"
    done
    [ -n "${list}" ] && printf 'quarantined:%s' "${list#,}"
    return 0
}

# 清理上一轮异常退出留下的锁文件（主程序据此判断是否已有实例，残留会导致误判/不拉起 server）
hfish_clean_stale_locks() {
    local f pid out=""
    for f in "${HFISH_DATA_DIR}/.hfish.lock" "${HFISH_DATA_DIR}/.server.lock"; do
        [ -f "${f}" ] || continue
        pid="$(tr -cd '0-9' < "${f}" 2>/dev/null | head -c 12)"
        if [ -n "${pid}" ] && hfish_is_pid_alive "${pid}" && hfish_pid_matches "${pid}"; then
            continue
        fi
        if rm -f "${f}" 2>/dev/null; then
            out="${out},$(basename "${f}")"
            hfish_log "version-state: removed stale lock $(basename "${f}") (pid=${pid:-unknown})"
        fi
    done
    [ -n "${out}" ] && printf 'cleaned:%s' "${out#,}"
    return 0
}

# 一行式版本状态快照，写入诊断日志（失败排查时不必再逐个 cat 文件）
hfish_version_state_dump() {
    local tag="${1:-state}" dirs="" mark="-" cfg="-" pkgs="" d f
    dirs="$(hfish_version_dirs 2>/dev/null | tr '\n' ',')"
    mark="$(hfish_read_version_mark "${HFISH_DATA_DIR}/version" 2>/dev/null)" || mark="-"
    cfg="$(hfish_read_config_version "${HFISH_DATA_DIR}/config.toml" 2>/dev/null)" || cfg="-"
    for f in "${HFISH_DATA_DIR}"/server-*.tgz; do
        [ -f "${f}" ] || continue
        pkgs="${pkgs}$(basename "${f}"),"
    done
    hfish_log "version-state[${tag}]: dirs=[${dirs%,}] mark=[${mark}] config=[${cfg}] packages=[${pkgs%,}]"
    printf 'dirs=%s mark=%s config=%s packages=%s' "${dirs%,}" "${mark}" "${cfg}" "${pkgs%,}"
}

# 版本状态对齐总入口：$1 = 实际部署版本；$2 = 标签（写日志用）
# 返回 0 表示版本目录可用且状态已对齐；返回 1 表示实际部署目录缺失（调用方必须中止启动）
hfish_align_version_state() {
    local want="${1:-}" tag="${2:-align}" r1="" r2="" r3="" r4=""
    if [ -z "${want}" ]; then
        hfish_log "version-state[${tag}]: 未提供目标版本，跳过对齐"
        return 1
    fi
    if ! hfish_dir_has_version "${want}"; then
        hfish_log "version-state[${tag}]: 部署目录不完整 ${HFISH_DATA_DIR}/${want}（缺少 hfish），无法对齐"
        hfish_version_state_dump "${tag}" >/dev/null 2>&1 || true
        return 1
    fi
    mkdir -p "${HFISH_QUARANTINE_DIR}" 2>/dev/null || true
    r1="$(hfish_align_version_mark "${want}" 2>/dev/null)" || r1="fail"
    r2="$(hfish_align_config_version "${want}" 2>/dev/null)" || r2="skip"
    r3="$(hfish_quarantine_orphan_packages "${want}" 2>/dev/null)" || r3=""
    r4="$(hfish_clean_stale_locks 2>/dev/null)" || r4=""
    hfish_log "version-state[${tag}]: target=${want} mark=${r1:-none} config=${r2:-none} ${r3} ${r4}"
    hfish_version_state_dump "${tag}" >/dev/null 2>&1 || true
    [ "${r1}" = "fail" ] && return 1
    return 0
}

# 同步数据目录顶层的启动二进制，保证「平台启动的永远是本次部署版本目录里的程序」。
# $1 = 实际部署版本。返回 0 = 已一致或已回填；1 = 版本目录缺二进制或回填失败。
# 输出：ok:<ver> / synced:<ver>
hfish_sync_top_binary() {
    local ver="${1:-}" top="${HFISH_DATA_DIR}/hfish" src="" want="" got="" tmp=""
    [ -n "${ver}" ] || return 1
    src="${HFISH_DATA_DIR}/${ver}/hfish"
    if [ ! -f "${src}" ]; then
        hfish_log "binary sync: 版本目录缺少主程序 ${src}，无法确定启动程序"
        return 1
    fi
    [ -x "${src}" ] || chmod 0755 "${src}" 2>/dev/null || true
    if command -v sha256sum >/dev/null 2>&1; then
        want="$(sha256sum "${src}" 2>/dev/null | awk '{print $1}')"
        [ -f "${top}" ] && got="$(sha256sum "${top}" 2>/dev/null | awk '{print $1}')"
        if [ -n "${want}" ] && [ "${want}" = "${got}" ]; then
            # 内容一致即视为已同步，仅补齐可执行位（避免每次都重复复制 100MB 级二进制）
            if [ ! -x "${top}" ]; then
                chmod 0755 "${top}" 2>/dev/null || true
                hfish_log "binary sync: 内容一致，补齐可执行位 ${top}"
            fi
            hfish_log "binary sync: ok version=${ver} sha=${want}"
            printf 'ok:%s' "${ver}"
            return 0
        fi
    else
        hfish_log "binary sync: 系统缺少 sha256sum，跳过比对，直接以部署目录为准同步"
    fi
    # 同目录临时文件 + mv，避免平台启动到写了一半的二进制
    tmp="${top}.sync.$$"
    if ! cp -f "${src}" "${tmp}" 2>/dev/null; then
        rm -f "${tmp}" 2>/dev/null || true
        hfish_log "binary sync: 复制 ${src} -> ${tmp} 失败（数据目录不可写？）"
        return 1
    fi
    chmod 0755 "${tmp}" 2>/dev/null || true
    if ! mv -f "${tmp}" "${top}" 2>/dev/null; then
        rm -f "${tmp}" 2>/dev/null || true
        hfish_log "binary sync: 替换顶层二进制 ${top} 失败"
        return 1
    fi
    # mv 之后再看一次执行位：个别文件系统/挂载参数会让临时文件的权限位不如预期
    [ -x "${top}" ] || chmod 0755 "${top}" 2>/dev/null || true
    hfish_log "binary sync: synced ${top} from ${src} (version=${ver} before_sha=${got:-none} after_sha=${want:-unknown})"
    printf 'synced:%s' "${ver}"
    return 0
}

# 把主程序自身日志的尾部写入诊断日志：安装/启动失败时用户与排查者只需看一个文件
# $1 = 标签；$2 = 每个文件输出行数（默认 40）
hfish_dump_proc_logs() {
    local tag="${1:-proc}" lines="${2:-40}" f n=0 l
    for f in "${HFISH_DATA_DIR}/logs/fpk-main.log" "${HFISH_DATA_DIR}/logs/hfish.log" \
             "${HFISH_DATA_DIR}/hfish.log" "${HFISH_DATA_DIR}/server.log"; do
        [ -f "${f}" ] || continue
        n=$((n + 1))
        hfish_log "proc-log[${tag}]: ${f} (tail ${lines}) >>>"
        while IFS= read -r l; do
            hfish_log "proc-log[${tag}] | ${l}"
        done <<EOF
$(tail -n "${lines}" "${f}" 2>/dev/null)
EOF
        hfish_log "proc-log[${tag}]: <<<"
    done
    [ "${n}" -gt 0 ] || hfish_log "proc-log[${tag}]: ${HFISH_DATA_DIR}/logs 下没有可读的主程序日志"
    return 0
}

# 从主程序日志第 $2 行之后统计「not found version dir[<目录>]」的条数与首个目录
# 输出：<条数> <目录>；无匹配时输出 "0 -"
hfish_runlog_missing_version() {
    local f="${1:-${HFISH_DATA_DIR}/logs/fpk-main.log}" from="${2:-1}" hits=""
    [ -f "${f}" ] || { printf '0 -'; return 0; }
    hits="$(tail -n +"${from}" "${f}" 2>/dev/null | sed -n 's/.*not found version dir\[\([^]]*\)\].*/\1/p')"
    if [ -z "${hits}" ]; then
        printf '0 -'
        return 0
    fi
    printf '%s %s' "$(printf '%s\n' "${hits}" | wc -l | tr -d ' ')" "$(printf '%s\n' "${hits}" | head -n 1)"
}

# 把系统路径 ${HFISH_LINK_DIR}（/usr/share/hfish）的实体残留整体改名隔离到隔离目录。
# 仅改名不删除，便于事后核查与恢复；软链与不存在的路径一律视为无需处理。
# 返回：0 = 已隔离或无需处理；1 = 改名失败（通常是权限/系统分区只读）；2 = 该路径是挂载点
hfish_quarantine_system_residue() {
    local tag="${1:-misc}" dst="" ts=""
    if [ ! -e "${HFISH_LINK_DIR}" ] || [ -L "${HFISH_LINK_DIR}" ]; then
        return 0
    fi
    if mountpoint -q "${HFISH_LINK_DIR}" 2>/dev/null; then
        return 2
    fi
    ts="$(date '+%Y%m%d%H%M%S')"
    mkdir -p "${HFISH_QUARANTINE_DIR}" 2>/dev/null || true
    dst="${HFISH_QUARANTINE_DIR%/}/$(basename "${HFISH_LINK_DIR}").system-residue.${ts}"
    if ! mv -f "${HFISH_LINK_DIR}" "${dst}" 2>/dev/null; then
        hfish_log "residue[${tag}]: ${HFISH_LINK_DIR} 为实体残留，自动隔离失败（需要 root 权限或系统分区可写）"
        return 1
    fi
    hfish_log "residue[${tag}]: ${HFISH_LINK_DIR} 已整体改名隔离到 ${dst}（未删除，可人工核查或恢复）"
    return 0
}


