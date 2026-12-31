#!/bin/bash
# HFish 轻量版：执行 HFish 安装命令
# 流程：按 CPU 架构确定官方安装包 → 获取（本地包优先，其次联网下载）→ 完整性/架构校验
#       → 解压部署到应用数据目录 → 在数据目录内执行官方 install.sh
#       → 回收官方脚本的副作用（root 进程、crontab 守护项、/etc/profile 追加行）
#       → 目录权限归属应用专属低权限用户 + 清除文件能力（不授予 setcap；蜜罐启用状态不改，
#         非 root 无法绑定 1024 以下端口，控制台「蜜罐部分离线」属预期）
#       → 记录安装状态（含监听地址）
# 幂等：目标版本已完整安装时直接跳过；--force 强制重新部署程序文件（保留数据与配置）。
set -u

HFISH_FORCE=0
for _arg in "$@"; do
    case "${_arg}" in
        --force) HFISH_FORCE=1 ;;
        *)
            _msg="安装脚本收到未知参数：${_arg}"
            printf '%s\n' "${_msg}" >&2
            if [ -n "${TRIM_TEMP_LOGFILE:-}" ]; then
                printf '%s\n' "${_msg}" >> "${TRIM_TEMP_LOGFILE}" 2>/dev/null || true
            fi
            exit 1
            ;;
    esac
done

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
if [ ! -f "${SCRIPT_DIR}/common.sh" ]; then
    _msg="缺少公共脚本 common.sh（当前路径：${SCRIPT_DIR}），应用包可能不完整，请重新下载安装包后重试。"
    printf '%s\n' "${_msg}" >&2
    if [ -n "${TRIM_TEMP_LOGFILE:-}" ]; then
        printf '%s\n' "${_msg}" >> "${TRIM_TEMP_LOGFILE}" 2>/dev/null || true
    fi
    exit 1
fi
# shellcheck source=/dev/null
. "${SCRIPT_DIR}/common.sh"

fail() { hfish_fail "$1"; exit 1; }

# 挂接诊断 trap 并记录初始上下文（固定诊断日志 ${TRIM_PKGVAR}/install-debug.log）
hfish_install_traps
hfish_diag_begin "installer"
hfish_diag_env "installer"

# 官方 install.sh 会 kill 掉命令行中含 "hfish" 的进程（ps aux | grep "/hfish" | kill -9，
# 部分版本按大小写不敏感匹配）。本脚本位于 /var/apps/HFishLite/... 且文件名含 hfish，
# 正好命中该特征：安装过程中自身被 SIGKILL（退出码 137），EXIT/信号 trap 都不会执行，
# 平台侧只会显示"执行脚本出错且原因未知"。
# 处理：把执行主体与 common.sh 复制到不含该字样的中性临时目录后 exec，结束时清理该目录。
guard_self_path() {
    # 仅在自身路径确实含 hfish 字样时才迁移；已在中性路径下再次进入时不再迁移（防循环）
    hfish_path_has_hfish "${0}" || return 0
    if [ "${HFISH_SELF_GUARDED:-0}" = "1" ]; then
        hfish_diag "self-guard: 已在中性路径下运行（${0}），跳过迁移"
        return 0
    fi
    local rundir rc=0
    hfish_install_traps
    rundir="$(hfish_neutral_dir)" || rundir=""
    if [ -z "${rundir}" ] && command -v mktemp >/dev/null 2>&1; then
        rundir="$(mktemp -d "${TMPDIR:-/tmp}/.fnsetup.XXXXXX" 2>/dev/null)"
    fi
    if [ -z "${rundir}" ] || hfish_path_has_hfish "${rundir}"; then
        fail "无法创建不含 hfish 字样的临时运行目录（已尝试 TRIM_PKGTMP、/tmp、/var/tmp 与 mktemp）。官方安装脚本会终止命令行含 hfish 的进程，缺少该目录时安装会被中途杀掉且不产生任何提示，因此安装已中止。请确认设备 /tmp 可写后重试，诊断日志：${HFISH_INSTALL_LOG}。"
    fi
    hfish_diag "self-guard: 需要在 ${rundir} 建立脚本副本，以规避官方 install.sh 按 hfish 杀进程"
    mkdir -p "${rundir}" 2>/dev/null || rc=1
    if [ "${rc}" -eq 0 ]; then
        cp -f "${SCRIPT_DIR}/common.sh" "${rundir}/common.sh" 2>/dev/null || rc=1
    fi
    if [ "${rc}" -eq 0 ]; then
        # 副本文件名同样不能含 hfish 字样，否则迁移后依旧被官方脚本命中
        cp -f "${0}" "${rundir}/step.sh" 2>/dev/null || rc=1
    fi
    if [ "${rc}" -ne 0 ]; then
        # 副本建立失败时不能静默继续：官方 install.sh 会按 hfish 匹配并 kill 本脚本，
        # 导致安装被中途杀掉、且没有任何错误输出（应用中心只会显示"原因未知"）。
        fail "无法在临时目录 ${rundir} 建立安装脚本副本，安装已中止。官方安装脚本会终止命令行含 hfish 的进程，副本是防止安装过程被杀的必要条件。请确认 ${rundir} 可写且剩余空间充足后重试，诊断日志：${HFISH_INSTALL_LOG}。"
    fi
    chmod 0755 "${rundir}/step.sh" 2>/dev/null || true
    # 记录副本目录，脚本结束（含异常退出）时由清理钩子删除
    printf '%s\n' "${rundir}" > "${HFISH_NEUTRAL_MARK}" 2>/dev/null || true
    hfish_diag "self-guard: re-exec via ${rundir}/step.sh（原路径含 hfish 字样）"
    hfish_log "self-guard: re-exec via ${rundir}/step.sh（规避官方 install.sh 按 hfish 杀进程）"
    export HFISH_SELF_GUARDED=1
    exec bash "${rundir}/step.sh" "$@" \
        || fail "重新进入安装脚本失败：${rundir}/step.sh（请检查该文件是否存在且可读）。"
}

# 退出时清理中性运行目录（由 common.sh 的 TRAP/EXIT 链路调用）
hfish_cleanup_hook() {
    hfish_cleanup_neutral_dir
}

HFISH_ARCH=""
HFISH_VERSION=""
HFISH_BASE_URL=""
HFISH_PACKAGE=""
HFISH_EXTRACT_DIR=""
HFISH_SVC_USER=""
HFISH_LOCAL_PKG=""
HFISH_LOCAL_MSG=""
HFISH_VERIFY_MSG=""

# ---------- 前置条件 ----------

require_root() {
    local who
    who="$(id -u 2>/dev/null)/$(id -un 2>/dev/null)"
    hfish_diag "require_root: uid/user=${who}"
    [ "$(id -u 2>/dev/null)" = "0" ] || fail "当前身份不是 root（uid/user=${who}），无法执行 HFish 官方安装命令（官方脚本需要写入 /etc/profile 与 crontab）（分类：NOT_ROOT）。请在应用中心重新安装本应用。"
}

require_commands() {
    local missing="" c
    for c in tar uname bash sed awk cp chmod rm mkdir mv; do
        command -v "${c}" >/dev/null 2>&1 || missing="${missing} ${c}"
    done
    hfish_diag "require_commands: required missing=[${missing# }]"
    [ -z "${missing}" ] || fail "系统缺少必要命令：${missing}，无法完成安装包解压与部署（分类：REQUIRED_CMD_MISSING）。请在设备上确认基础工具可用后重试。"
    if ! command -v curl >/dev/null 2>&1 && ! command -v wget >/dev/null 2>&1; then
        fail "系统缺少 curl 与 wget，无法下载 HFish 安装包（分类：NO_DOWNLOAD_ENGINE）。可先在向导 wizard_package_path 填写已下载的官方安装包绝对路径（hfish-${HFISH_VERSION}-linux-${HFISH_ARCH}.tgz）后重试，该方式不需要联网。"
    fi
    hfish_diag "download engines: [$(hfish_download_engines | tr '\n' ' ')]"
    # 以下命令非必需但有功能影响：缺失时给出可诊断记录，不改变安装判定
    for c in sha256sum od runuser id getcap setcap crontab useradd ss netstat mountpoint; do
        if command -v "${c}" >/dev/null 2>&1; then
            hfish_diag "optional cmd: ${c} -> $(command -v "${c}")"
        else
            hfish_diag "optional cmd MISSING: ${c}"
        fi
    done
}

check_disk() {
    local avail cache
    avail="$(hfish_disk_free_mb "${TRIM_PKGVAR}")"
    cache="$(hfish_disk_free_mb "${HFISH_CACHE_DIR}")"
    hfish_diag "check_disk: vram_free=${avail}MB cache_free=${cache}MB (need>=1024MB)"
    case "${avail}" in
        unknown|"") hfish_log "warn: 无法读取 ${TRIM_PKGVAR} 剩余空间，跳过空间检查" ;;
        *)
            if [ "${avail}" -lt 1024 ]; then
                fail "应用所在存储剩余空间不足：${TRIM_PKGVAR} 剩余 ${avail}MB（下载缓存目录 ${HFISH_CACHE_DIR} 剩余 ${cache}MB），安装 HFish 至少需要 1024MB（安装包约 118MB，解压后约 260MB）（分类：DISK_INSUFFICIENT）。请清理空间后重试。"
            fi
            ;;
    esac
}

ensure_dirs() {
    local d
    for d in "${TRIM_PKGVAR}" "${HFISH_DATA_DIR}" "${HFISH_CACHE_DIR}" "${TRIM_PKGETC}"; do
        mkdir -p "${d}" 2>/dev/null || true
        if [ ! -d "${d}" ]; then
            fail "无法创建应用数据目录：${d}（分类：DIR_NOT_WRITABLE；父目录 $(dirname "${d}") 剩余空间 $(hfish_disk_free_mb "$(dirname "${d}")")MB）。请检查存储权限或剩余空间。"
        fi
    done
    # 缓存目录不仅要存在还要可写：提前区分「目录权限问题」与「网络下载失败」
    if ! ( : > "${HFISH_CACHE_DIR}/.write_probe.$$" ) 2>/dev/null; then
        fail "下载缓存目录不可写：${HFISH_CACHE_DIR}（分类：DIR_NOT_WRITABLE）。请检查该目录权限与存储状态后重试。"
    fi
    rm -f "${HFISH_CACHE_DIR}/.write_probe.$$" 2>/dev/null || true
    hfish_diag "ensure_dirs: cache=${HFISH_CACHE_DIR} free=$(hfish_disk_free_mb "${HFISH_CACHE_DIR}")MB writable=yes"
}

# ---------- 运行用户 ----------

ensure_service_user() {
    local candidate
    candidate="$(hfish_service_user)"
    HFISH_SVC_USER=""
    if id -u "${candidate}" >/dev/null 2>&1; then
        HFISH_SVC_USER="${candidate}"
        hfish_log "service user exists: ${candidate}"
        return 0
    fi
    if command -v useradd >/dev/null 2>&1; then
        useradd --system --no-create-home --shell /usr/sbin/nologin "${candidate}" >/dev/null 2>&1 \
            || hfish_log "warn: useradd ${candidate} 失败"
    fi
    if id -u "${candidate}" >/dev/null 2>&1; then
        HFISH_SVC_USER="${candidate}"
        hfish_log "created system user: ${candidate}"
        return 0
    fi
    # 不做任何降级（不回落 nobody 等通用账号）：审核要求使用应用专属低权限用户
    fail "无法创建应用专属运行用户 ${candidate}，安装已中止。为避免多个应用共用同一通用账号（如 nobody）扩大影响面，本应用不会以其它账号替代运行。请确认系统支持创建应用用户后重新安装。"
}

# ---------- /usr/share/hfish 软链 ----------

ensure_link() {
    local target=""
    if [ -L "${HFISH_LINK_DIR}" ]; then
        target="$(readlink -f "${HFISH_LINK_DIR}" 2>/dev/null)"
        if [ "${target}" = "$(readlink -f "${HFISH_DATA_DIR}" 2>/dev/null)" ]; then
            hfish_log "link ok: ${HFISH_LINK_DIR} -> ${HFISH_DATA_DIR}"
            return 0
        fi
        # 悬空软链（上次卸载/清理后目标已不存在）：直接重建，不因历史残留中止安装
        if [ -z "${target}" ] || [ ! -e "${target}" ]; then
            rm -f "${HFISH_LINK_DIR}" 2>/dev/null \
                || fail "${HFISH_LINK_DIR} 是悬空软链且无法删除，安装已中止。请手动删除该软链后重试。"
            ln -s "${HFISH_DATA_DIR}" "${HFISH_LINK_DIR}" 2>/dev/null \
                || fail "重建软链 ${HFISH_LINK_DIR} -> ${HFISH_DATA_DIR} 失败（需要 root 权限与系统分区可写）。"
            hfish_log "link repaired: dangling link replaced with ${HFISH_LINK_DIR} -> ${HFISH_DATA_DIR}"
            return 0
        fi
        fail "系统已存在 ${HFISH_LINK_DIR} 软链且指向 ${target}，与本应用数据目录不一致。为避免破坏已有 HFish 安装，安装已中止。"
    fi
    if mountpoint -q "${HFISH_LINK_DIR}" 2>/dev/null; then
        fail "${HFISH_LINK_DIR} 是已挂载的目录（可能已有其它 HFish 安装），安装已中止。请先处理该挂载点后重试。"
    fi
    if [ -e "${HFISH_LINK_DIR}" ]; then
        if [ -d "${HFISH_LINK_DIR}" ] && [ -z "$(ls -A "${HFISH_LINK_DIR}" 2>/dev/null)" ]; then
            rmdir "${HFISH_LINK_DIR}" 2>/dev/null || fail "无法移除空目录 ${HFISH_LINK_DIR}。"
        else
            # 系统路径下有实体残留（历史官方安装或旧版本遗留）：整体改名隔离到 quarantine，
            # 既不删除用户数据，也保证后续启动只能使用本应用部署目录内的程序。
            local qrc=0
            hfish_quarantine_system_residue "install" || qrc=$?
            case "${qrc}" in
                0) : ;;
                2) fail "${HFISH_LINK_DIR} 是已挂载的目录（可能已有其它 HFish 安装），安装已中止。请先处理该挂载点后重试。" ;;
                *) fail "系统目录 ${HFISH_LINK_DIR} 已存在且非空，自动隔离失败（需要 root 权限与系统分区可写）。请先备份并移走该目录后重试。" ;;
            esac
        fi
    fi
    ln -s "${HFISH_DATA_DIR}" "${HFISH_LINK_DIR}" 2>/dev/null \
        || fail "创建软链 ${HFISH_LINK_DIR} -> ${HFISH_DATA_DIR} 失败（需要 root 权限与系统分区可写）。"
    hfish_log "linked ${HFISH_LINK_DIR} -> ${HFISH_DATA_DIR}"
}


# ---------- 安装包获取与校验 ----------
# 1.0.4 起本节每个分支都带唯一原因分类（分类：XXX），并记录 curl/wget 退出码、HTTP 状态码、
# 解析到的地址、已下载字节数、剩余空间与耗时；下载通道为「主源 → 官方默认源 → 备用区域源」，
# 每个源内部 curl 失败自动回退 wget；本地离线包（wizard_package_path）既是首选也是兜底。
# 所有失败信息末尾统一指向 install-debug.log。

HFISH_DL_ATTEMPTS=""
HFISH_DL_START=0
HFISH_PACKAGE_SOURCE=""
HFISH_DL_RC="0"
HFISH_DL_STATUS=""
HFISH_DL_BYTES="0"
HFISH_DL_REMOTE_IP=""
HFISH_DL_COST="0"
HFISH_DL_LAST_REASON=""

hfish_dl_record() {
    HFISH_DL_ATTEMPTS="${HFISH_DL_ATTEMPTS:+${HFISH_DL_ATTEMPTS}; }$1"
    hfish_diag "ACQUIRE $1"
}

# 可用的下载引擎（curl 优先，其次 wget）；两者皆无时输出为空
hfish_download_engines() {
    command -v curl >/dev/null 2>&1 && printf 'curl\n'
    command -v wget >/dev/null 2>&1 && printf 'wget\n'
    return 0
}

# 本地离线包解析（软失败）：路径不可用不算致命，交由联网通道兜底；
# 但路径穿越/相对路径属配置错误，直接失败（避免读到非预期文件）。
# 成功时 HFISH_LOCAL_PKG 为路径并返回 0；失败时 HFISH_LOCAL_MSG 写明原因并返回 1。
resolve_local_package() {
    local p="${wizard_package_path:-}" cand=""
    HFISH_LOCAL_PKG=""
    HFISH_LOCAL_MSG=""
    # 1.1.1：平台安装向导未提供文件选择控件，用户多为从「文件管理」复制路径粘贴，
    # 因此这里先做一次容错归一化（首尾空白、外层引号、file:// 前缀、~/ 简写），
    # 再按绝对路径严格校验，既方便粘贴又不放宽安全检查。
    p="$(printf '%s' "${p}" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
    case "${p}" in
        \"*\") p="${p#\"}"; p="${p%\"}" ;;
        \'*\') p="${p#\'}"; p="${p%\'}" ;;
    esac
    case "${p}" in
        file://*) p="${p#file://}" ;;
    esac
    case "${p}" in
        "~/"*) p="${HOME:-/root}/${p#\~/}" ;;
    esac
    p="$(printf '%s' "${p}" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
    if [ -z "${p}" ]; then
        HFISH_LOCAL_MSG="向导未填写本地安装包路径（分类：LOCAL_NOT_CONFIGURED）"
        return 1
    fi
    case "${p}" in
        *..*) fail "本地安装包路径不允许包含 '..'：${p}（分类：LOCAL_PATH_INVALID）" ;;
        /*) : ;;
        *) fail "本地安装包路径必须是绝对路径，例如 /vol1/1000/hfish-${HFISH_VERSION}-linux-${HFISH_ARCH}.tgz（当前填写：${p}；分类：LOCAL_PATH_INVALID）" ;;
    esac
    # 填成目录时自动在该目录下按版本与架构取名，省去手拼文件名（只认官方包名，不递归查找）
    if [ -d "${p}" ]; then
        cand="${p%/}/hfish-${HFISH_VERSION}-linux-${HFISH_ARCH}.tgz"
        if [ -f "${cand}" ]; then
            hfish_log "本地安装包：向导填写的是目录 ${p}，已自动使用其中的 $(basename "${cand}")"
            p="${cand}"
        else
            HFISH_LOCAL_MSG="本地安装包路径是目录，且其中没有 hfish-${HFISH_VERSION}-linux-${HFISH_ARCH}.tgz：${p}（分类：LOCAL_DIR_WITHOUT_PACKAGE）"
            return 1
        fi
    fi
    if [ ! -e "${p}" ]; then
        HFISH_LOCAL_MSG="本地安装包不存在：${p}（分类：LOCAL_NOT_FOUND）"
        return 1
    fi
    if [ ! -f "${p}" ]; then
        HFISH_LOCAL_MSG="本地安装包路径不是普通文件：${p}（分类：LOCAL_NOT_FILE）"
        return 1
    fi
    if [ ! -r "${p}" ]; then
        HFISH_LOCAL_MSG="本地安装包不可读：${p}（分类：LOCAL_UNREADABLE）"
        return 1
    fi
    HFISH_LOCAL_PKG="${p}"
    return 0
}

# 单个下载引擎执行一次下载：$1=url $2=临时文件 $3=curl|wget
# 结果写入 HFISH_DL_* 全局变量并返回引擎退出码；此处不 fail，便于汇总多通道原因。
hfish_download_engine() {
    local url="$1" tmp="$2" engine="$3" rc=0 out="" serr="" t0=0 bytes=0
    HFISH_DL_RC="0"
    HFISH_DL_STATUS=""
    HFISH_DL_BYTES="0"
    HFISH_DL_REMOTE_IP=""
    HFISH_DL_COST="0"
    t0="${SECONDS}"
    case "${engine}" in
        curl)
            out="$(curl -sS -fL \
                --retry "${HFISH_DOWNLOAD_RETRY}" --retry-delay 3 \
                --connect-timeout "${HFISH_DOWNLOAD_CONNECT_TIMEOUT}" \
                --max-time "${HFISH_DOWNLOAD_MAX_TIME}" \
                -w '%{http_code} %{remote_ip}' \
                -o "${tmp}" "${url}" 2>>"${HFISH_INFO_LOG}")"
            rc=$?
            HFISH_DL_STATUS="$(printf '%s' "${out}" | awk '{print $1}')"
            HFISH_DL_REMOTE_IP="$(printf '%s' "${out}" | awk '{print $2}')"
            ;;
        wget)
            serr="${tmp}.wget.$$"
            wget -S \
                --timeout="${HFISH_DOWNLOAD_CONNECT_TIMEOUT}" \
                --tries="${HFISH_DOWNLOAD_RETRY}" \
                -O "${tmp}" "${url}" >"${serr}" 2>&1
            rc=$?
            # wget -S 把响应头写入 stderr，从中取最后一次 HTTP 状态码
            HFISH_DL_STATUS="$(grep -oE 'HTTP/[0-9.]+[[:space:]]+[0-9]{3}' "${serr}" 2>/dev/null | tail -n 1 | awk '{print $2}')"
            sed 's/^/[wget] /' "${serr}" >>"${HFISH_INFO_LOG}" 2>/dev/null || true
            rm -f "${serr}" 2>/dev/null || true
            ;;
        *)
            rc=127
            ;;
    esac
    HFISH_DL_COST=$((SECONDS - t0))
    # 目标文件可能压根没落地（DNS/TLS/连接阶段即失败），先判存在性，避免 shell 打印 No such file
    if [ -f "${tmp}" ]; then
        bytes="$(wc -c < "${tmp}" 2>/dev/null | tr -d ' ')"
    else
        bytes=0
    fi
    case "${bytes}" in ""|*[!0-9]*) bytes=0 ;; esac
    HFISH_DL_BYTES="${bytes}"
    HFISH_DL_RC="${rc}"
    [ -n "${HFISH_DL_STATUS}" ] || HFISH_DL_STATUS="unknown"
    [ -n "${HFISH_DL_REMOTE_IP}" ] || HFISH_DL_REMOTE_IP="unknown"
    return "${rc}"
}

# 从单个下载源获取安装包：同一源内 curl 失败自动回退 wget。
# $1=完整 URL $2=目标文件；成功返回 0，每次通道尝试的结果写入 HFISH_DL_ATTEMPTS。
hfish_download_url() {
    local url="$1" dest="$2" tmp="${2}.part" engine rc reason dns free_before free_after budget_left probe
    dns="$(hfish_dns_probe "${url}")"
    free_before="$(hfish_disk_free_mb "${HFISH_CACHE_DIR}")"
    budget_left=$((HFISH_DOWNLOAD_TOTAL_BUDGET - (SECONDS - HFISH_DL_START)))
    hfish_diag "acquire step=download url=${url} dns=[${dns}] free_before=${free_before}MB budget_left=${budget_left}s engines=[$(hfish_download_engines | tr '\n' ' ')]"
    if [ "${budget_left}" -le 60 ]; then
        hfish_dl_record "src=${url} 未发起（下载总耗时预算 ${HFISH_DOWNLOAD_TOTAL_BUDGET}s 已用尽；分类：DOWNLOAD_BUDGET_EXHAUSTED）"
        return 1
    fi
    # 缓存目录可写性预检：把「目录不可写」与「网络失败」区分开
    probe="${HFISH_CACHE_DIR}/.dl_probe.$$"
    if ! ( : > "${probe}" ) 2>/dev/null; then
        hfish_dl_record "src=${url} 未发起（缓存目录不可写：${HFISH_CACHE_DIR}；分类：DIR_NOT_WRITABLE）"
        return 1
    fi
    rm -f "${probe}" 2>/dev/null || true
    for engine in $(hfish_download_engines); do
        hfish_diag "acquire step=download-engine engine=${engine} url=${url}"
        rm -f "${tmp}" 2>/dev/null || true
        hfish_download_engine "${url}" "${tmp}" "${engine}"
        rc="${HFISH_DL_RC}"
        free_after="$(hfish_disk_free_mb "${HFISH_CACHE_DIR}")"
        if [ "${rc}" -eq 0 ] && [ "${HFISH_DL_BYTES}" -gt 0 ]; then
            hfish_dl_record "src=${url} engine=${engine} dns=[${dns}] http=${HFISH_DL_STATUS} remote_ip=${HFISH_DL_REMOTE_IP} rc=0 bytes=${HFISH_DL_BYTES} cost=${HFISH_DL_COST}s free=${free_after}MB -> 下载完成"
            if mv -f "${tmp}" "${dest}" 2>/dev/null; then
                hfish_log "download completed: ${dest} (engine=${engine} bytes=${HFISH_DL_BYTES} cost=${HFISH_DL_COST}s)"
                return 0
            fi
            rm -f "${tmp}" 2>/dev/null || true
            HFISH_DL_LAST_REASON="无法把下载结果保存到 ${dest}（分类：WRITE_FAIL，剩余空间 ${free_after}MB）"
            hfish_dl_record "src=${url} engine=${engine} rc=0 bytes=${HFISH_DL_BYTES} 但保存失败：${HFISH_DL_LAST_REASON}"
            return 1
        fi
        case "${engine}" in
            curl) reason="$(hfish_curl_rc_reason "${rc}")" ;;
            wget) reason="$(hfish_wget_rc_reason "${rc}")" ;;
            *) reason="ENGINE_UNKNOWN 未知下载引擎" ;;
        esac
        if [ "${rc}" -eq 0 ] && [ "${HFISH_DL_BYTES}" -eq 0 ]; then
            reason="EMPTY_RESPONSE 服务器返回空文件（HTTP ${HFISH_DL_STATUS}）"
        fi
        if [ "${HFISH_DL_BYTES}" -gt 0 ] && [ "${rc}" -ne 0 ]; then
            reason="${reason}｜已下载 ${HFISH_DL_BYTES} 字节后被中断"
        fi
        hfish_dl_record "src=${url} engine=${engine} dns=[${dns}] http=${HFISH_DL_STATUS} remote_ip=${HFISH_DL_REMOTE_IP} rc=${rc} bytes=${HFISH_DL_BYTES} cost=${HFISH_DL_COST}s free=${free_after}MB -> ${reason}"
        rm -f "${tmp}" 2>/dev/null || true
        HFISH_DL_LAST_REASON="${reason}"
        if [ "${engine}" = "curl" ] && command -v wget >/dev/null 2>&1; then
            hfish_diag "acquire fallback: curl 失败（rc=${rc}，${reason}），改用 wget 重试同一地址"
        fi
    done
    return 1
}

# 获取安装包：缓存复用 → 离线包 → 主源/默认源/备用源联网下载（每源 curl→wget 回退）
acquire_package() {
    local name pkg url base free_mb attempt=0 local_note=""
    name="$(hfish_package_name "${HFISH_VERSION}" "${HFISH_ARCH}")"
    pkg="${HFISH_CACHE_DIR}/${name}"
    HFISH_PACKAGE="${pkg}"
    HFISH_DL_ATTEMPTS=""
    HFISH_PACKAGE_SOURCE=""
    HFISH_DL_START="${SECONDS}"
    free_mb="$(hfish_disk_free_mb "${HFISH_CACHE_DIR}")"
    hfish_diag "acquire step=begin package=${pkg} version=${HFISH_VERSION} arch=${HFISH_ARCH} cache_free=${free_mb}MB min_bytes=${HFISH_MIN_PACKAGE_BYTES}"

    # 0) 缓存复用：已存在且校验通过时直接使用，避免重复下载
    if [ -s "${pkg}" ]; then
        if verify_package "${pkg}" "${HFISH_VERSION}"; then
            hfish_log "reuse cached package: ${pkg}"
            hfish_diag "acquire step=cache-hit bytes=$(wc -c < "${pkg}" 2>/dev/null | tr -d ' ')"
            HFISH_PACKAGE_SOURCE="cache"
            return 0
        fi
        hfish_diag "acquire step=cache-invalid ${HFISH_VERIFY_MSG}"
        hfish_log "cached package invalid (${HFISH_VERIFY_MSG})，删除后重新获取"
        rm -f "${pkg}" 2>/dev/null || true
    fi

    # 1) 离线包优先（向导 wizard_package_path）；不可用时不再直接失败，转为联网通道兜底
    if [ -n "${wizard_package_path:-}" ]; then
        if resolve_local_package; then
            hfish_diag "acquire step=local-prepare path=${HFISH_LOCAL_PKG} bytes=$(wc -c < "${HFISH_LOCAL_PKG}" 2>/dev/null | tr -d ' ')"
            if cp -f "${HFISH_LOCAL_PKG}" "${pkg}" 2>/dev/null; then
                if verify_package "${pkg}" "${HFISH_VERSION}"; then
                    hfish_log "using local package: ${HFISH_LOCAL_PKG}"
                    HFISH_PACKAGE_SOURCE="local:${HFISH_LOCAL_PKG}"
                    return 0
                fi
                hfish_dl_record "local=${HFISH_LOCAL_PKG} 校验失败（${HFISH_VERIFY_MSG}；分类：LOCAL_PACKAGE_INVALID）"
                hfish_log "本地包校验失败（${HFISH_VERIFY_MSG}），改用联网下载"
            else
                hfish_dl_record "local=${HFISH_LOCAL_PKG} 复制到 ${HFISH_CACHE_DIR} 失败（分类：WRITE_FAIL，剩余空间 $(hfish_disk_free_mb "${HFISH_CACHE_DIR}")MB）"
                hfish_log "复制本地包失败，改用联网下载"
            fi
            rm -f "${pkg}" 2>/dev/null || true
        else
            hfish_diag "acquire step=local-unavailable ${HFISH_LOCAL_MSG}"
            hfish_dl_record "local=${wizard_package_path} 不可用（${HFISH_LOCAL_MSG}）"
            hfish_log "本地包不可用（${HFISH_LOCAL_MSG}），改用联网下载"
        fi
    fi

    # 2) 联网下载：主源（向导）→ 官方默认源 → 备用区域源，每源内 curl 失败回退 wget
    for base in $(hfish_download_bases); do
        url="${base}/${name}"
        attempt=$((attempt + 1))
        if hfish_download_url "${url}" "${pkg}"; then
            if verify_package "${pkg}" "${HFISH_VERSION}"; then
                hfish_log "package acquired: ${url} -> ${pkg}"
                HFISH_PACKAGE_SOURCE="http:${base}"
                return 0
            fi
            hfish_dl_record "src=${url} 下载完成但校验失败（${HFISH_VERIFY_MSG}；分类：PACKAGE_VERIFY_FAILED）"
            hfish_log "下载包校验失败（${HFISH_VERIFY_MSG}），尝试下一个下载源"
            rm -f "${pkg}" 2>/dev/null || true
        fi
    done

    # 3) 全部通道失败：汇总每个通道的原因分类，并给出离线包兜底指引
    if [ -n "${wizard_package_path:-}" ]; then
        local_note="离线包 ${wizard_package_path} 亦不可用"
    else
        local_note="未提供离线包（向导 wizard_package_path 为空）"
    fi
    fail "获取 HFish ${HFISH_VERSION} 安装包失败（分类：ACQUIRE_PACKAGE_FAILED，共尝试 ${attempt} 个下载源）。逐次结果：${HFISH_DL_ATTEMPTS}。${local_note}；可先下载 $(hfish_package_name "${HFISH_VERSION}" "${HFISH_ARCH}") 后在安装向导 wizard_package_path 填写其绝对路径再重试。"
}

verify_package() {
    # 返回 0 表示通过；失败时把原因（含分类）写入 HFISH_VERIFY_MSG
    local file="$1" ver="$2" size listing rc free_mb
    HFISH_VERIFY_MSG=""
    if [ ! -f "${file}" ]; then
        HFISH_VERIFY_MSG="安装包文件不存在：${file}（分类：PACKAGE_MISSING）"
        return 1
    fi
    size="$(wc -c < "${file}" 2>/dev/null | tr -d ' ')"
    case "${size}" in
        ""|*[!0-9]*) HFISH_VERIFY_MSG="无法读取安装包体积：${file}（分类：PACKAGE_UNREADABLE）"; return 1 ;;
    esac
    free_mb="$(hfish_disk_free_mb "${HFISH_CACHE_DIR}")"
    if [ "${size}" -lt "${HFISH_MIN_PACKAGE_BYTES}" ]; then
        HFISH_VERIFY_MSG="安装包体积异常（实际 ${size} 字节，期望大于 ${HFISH_MIN_PACKAGE_BYTES} 字节，剩余空间 ${free_mb}MB），常见原因是下载被中断、网关/登录页返回了 HTML 页面或磁盘写入不完整（分类：PACKAGE_SIZE_TOO_SMALL）"
        return 1
    fi
    listing="$(tar -tzf "${file}" 2>/dev/null)"
    rc=$?
    if [ "${rc}" -ne 0 ]; then
        HFISH_VERIFY_MSG="安装包无法解压（tar 退出码 ${rc}，体积 ${size} 字节，剩余空间 ${free_mb}MB），文件可能损坏或不是 .tgz 官方包（分类：PACKAGE_UNTAR_FAILED）"
        return 1
    fi
    printf '%s\n' "${listing}" | grep -qx "install.sh" \
        || { HFISH_VERIFY_MSG="安装包根目录缺少 install.sh，不是 HFish 官方 Linux 安装包（分类：PACKAGE_NO_INSTALL_SH）"; return 1; }
    printf '%s\n' "${listing}" | grep -qx "${ver}/hfish" \
        || { HFISH_VERIFY_MSG="安装包内缺少 ${ver}/hfish，与所选版本 ${ver} 不一致（分类：PACKAGE_VERSION_MISMATCH）"; return 1; }
    return 0
}

# 1.1.1：安装向导已移除「安装包 SHA256」字段，安装流程不再做哈希比对。
# 完整性仍由 verify_package（体积、可解压、根目录 install.sh、版本目录）与官方 HTTPS 通道保证。
verify_binary_arch() {
    local file="$1" arch="$2" bytes machine size
    [ -f "${file}" ] || fail "安装包内缺少可执行文件：${file}，请确认版本与架构正确（分类：BINARY_MISSING）。"
    command -v od >/dev/null 2>&1 \
        || fail "系统缺少 od 命令，无法校验安装包二进制架构（分类：OD_MISSING；系统 ${arch}）。本应用需要 od 读取 ELF 头以确认 x86_64/aarch64 匹配。"
    bytes="$(od -An -t u1 -j 18 -N 2 "${file}" 2>/dev/null | tr -s ' ')"
    machine="$(printf '%s' "${bytes}" | awk '{print $1+0}')"
    size="$(wc -c < "${file}" 2>/dev/null | tr -d ' ')"
    hfish_diag "verify_binary_arch: file=${file} system=${arch} e_machine=${machine} raw=[${bytes}] bytes=${size}"
    case "${arch}:${machine}" in
        amd64:62) hfish_log "binary arch ok: ${file} (x86_64)" ;;
        arm64:183) hfish_log "binary arch ok: ${file} (aarch64)" ;;
        *)
            fail "安装包内可执行文件架构与当前设备不匹配（分类：ELF_ARCH_MISMATCH；设备 ${arch}，二进制 e_machine=${machine}，允许值 amd64=62/arm64=183，文件体积 ${size} 字节）。请确认下载的是 $( [ "${arch}" = "amd64" ] && echo "linux-amd64" || echo "linux-arm64" ) 版本安装包。"
            ;;
    esac
}

# ---------- 部署 ----------

deploy_payload() {
    HFISH_EXTRACT_DIR="${TRIM_PKGVAR}/.extract.$$"
    local rc=0
    rm -rf "${HFISH_EXTRACT_DIR}"
    mkdir -p "${HFISH_EXTRACT_DIR}" 2>/dev/null || fail "无法创建临时解压目录 ${HFISH_EXTRACT_DIR}。"
    hfish_diag "deploy: package=${HFISH_PACKAGE} bytes=$(wc -c < "${HFISH_PACKAGE}" 2>/dev/null | tr -d ' ') target=${HFISH_DATA_DIR}/${HFISH_VERSION}"
    tar -xzf "${HFISH_PACKAGE}" -C "${HFISH_EXTRACT_DIR}" >>"${HFISH_INFO_LOG}" 2>&1
    rc=$?
    hfish_diag "deploy: tar -xzf rc=${rc} extract_dir=${HFISH_EXTRACT_DIR}"
    if [ "${rc}" -ne 0 ]; then
        tail -n 10 "${HFISH_INFO_LOG}" 2>/dev/null | sed 's/^/  | /' >> "${HFISH_INSTALL_LOG}" 2>/dev/null || true
        rm -rf "${HFISH_EXTRACT_DIR}"
        fail "解压 HFish 安装包失败（tar 退出码 ${rc}），安装包可能已损坏或存储空间不足。请重新下载或更换安装包。"
    fi
    [ -f "${HFISH_EXTRACT_DIR}/install.sh" ] || { rm -rf "${HFISH_EXTRACT_DIR}"; fail "解压结果缺少 install.sh。"; }
    verify_binary_arch "${HFISH_EXTRACT_DIR}/${HFISH_VERSION}/hfish" "${HFISH_ARCH}"

    if [ -d "${HFISH_DATA_DIR}/${HFISH_VERSION}" ]; then
        rm -rf "${HFISH_DATA_DIR:?}/${HFISH_VERSION}" 2>/dev/null \
            || { rm -rf "${HFISH_EXTRACT_DIR}"; fail "无法替换程序目录 ${HFISH_DATA_DIR}/${HFISH_VERSION}。"; }
    fi
    cp -f "${HFISH_EXTRACT_DIR}/install.sh" "${HFISH_DATA_DIR}/install.sh" 2>/dev/null \
        || { rm -rf "${HFISH_EXTRACT_DIR}"; fail "写入 install.sh 失败。"; }
    cp -a "${HFISH_EXTRACT_DIR}/${HFISH_VERSION}" "${HFISH_DATA_DIR}/${HFISH_VERSION}" 2>/dev/null \
        || { rm -rf "${HFISH_EXTRACT_DIR}"; fail "部署程序目录到 ${HFISH_DATA_DIR}/${HFISH_VERSION} 失败，可能是存储空间不足。"; }
    chmod 0755 "${HFISH_DATA_DIR}/install.sh" 2>/dev/null || true
    rm -rf "${HFISH_EXTRACT_DIR}"
    hfish_log "payload deployed: version=${HFISH_VERSION} arch=${HFISH_ARCH} dir=${HFISH_DATA_DIR}"
}

ensure_config() {
    local cfg="${HFISH_DATA_DIR}/config.toml" src="${HFISH_DATA_DIR}/${HFISH_VERSION}/config.init.toml"
    if [ ! -f "${cfg}" ]; then
        [ -f "${src}" ] || fail "缺少模板配置 ${src}，无法初始化 HFish 配置。"
        cp -f "${src}" "${cfg}" 2>/dev/null || fail "无法生成配置文件 ${cfg}。"
        hfish_log "config.toml created from ${src}"
    fi
    # 写入监听地址（1.2.8 起管理台改为「回环 + 前置转发」）：web_addr 固定写
    # "127.0.0.1:14433"（对外 4433 由 python 转发进程绑 0.0.0.0 提供，纯 IPv4 通配）；
    # api_addr 写本机网卡 IPv4 "<IP>:4434"——api_addr 不能写 "0.0.0.0:4434"，
    # 那会被 HFish 拼成 "https://127.0.10.0.0.0:4434" 导致内置节点离线。
    hfish_apply_listen_config || hfish_log "warn: 写入监听地址失败"
    # 内置节点上报地址自愈（1.0.8）：安装与升级（hfish_install.sh --force）都会走到这里。
    # 数据库还没生成时只记录 skipped，不影响安装；生成后再纠正历史非法 server_addr。
    hfish_heal_node_server_addr "install" \
        || hfish_log "warn: 内置节点上报地址自愈未完成（安装继续），详见 node addr heal 日志"
}

# ---------- 官方安装命令与副作用回收 ----------

run_official_install() {
    local had_marker=0 rc=0 t0
    if [ -f /etc/profile ] && grep -qE "^${HFISH_PROFILE_MARKER}$" /etc/profile 2>/dev/null; then
        had_marker=1
    fi
    hfish_log "running official install command: bash ${HFISH_DATA_DIR}/install.sh (cwd=${HFISH_DATA_DIR})"
    hfish_diag "official install begin: cwd=${HFISH_DATA_DIR} had_profile_marker=${had_marker}"
    # install.sh 仅在顶层 hfish 不存在时才从版本目录复制二进制，先清理旧二进制确保装载本次版本
    rm -f "${HFISH_DATA_DIR}/hfish" 2>/dev/null || true
    t0="${SECONDS}"
    # stdin 从 /dev/null 读入：官方脚本若有交互式 read，在应用中心无终端环境下会一直等待，
    # 表现为平台侧"执行脚本超时/出错且原因未知"。这里改为立即得到 EOF 而不是挂起。
    # 哨兵文件：若本进程被官方脚本 kill -9，EXIT trap 不执行，下次安装据此定位"上次被中断"。
    printf 'pid=%s stage=official_install started_at=%s\n' "$$" "$(date '+%Y-%m-%d %H:%M:%S' 2>/dev/null)" > "${HFISH_OFFICIAL_SENTINEL}" 2>/dev/null || true
    ( cd "${HFISH_DATA_DIR}" && bash ./install.sh </dev/null ) >>"${HFISH_INFO_LOG}" 2>&1
    rc=$?
    rm -f "${HFISH_OFFICIAL_SENTINEL}" 2>/dev/null || true
    hfish_diag "official install end: rc=${rc} cost=$((SECONDS - t0))s"
    hfish_log "official install.sh exit code: ${rc}"
    # 把官方脚本输出的尾部写入诊断日志与用户可见输出，避免"原因未知"
    if [ "${rc}" -ne 0 ]; then
        hfish_diag "---- install.sh output tail (last 30 lines) ----"
        tail -n 30 "${HFISH_INFO_LOG}" 2>/dev/null | sed 's/^/  | /' >> "${HFISH_INSTALL_LOG}" 2>/dev/null || true
        hfish_diag "---- end of tail ----"
    fi
    recover_side_effects "${had_marker}"
    if [ "${rc}" -ne 0 ]; then
        local tailmsg
        tailmsg="$(tail -n 3 "${HFISH_INFO_LOG}" 2>/dev/null | tr '\n' ' ' | cut -c1-300)"
        fail "HFish 官方安装命令执行失败（install.sh 退出码 ${rc}，耗时 $((SECONDS - t0))s）。官方输出末尾：${tailmsg:-无输出}；完整输出见 ${HFISH_INFO_LOG}，阶段诊断见 ${HFISH_INSTALL_LOG}。"
    fi
    return 0
}

recover_side_effects() {
    local had_marker="${1:-0}" before after rootleft=""
    # 1) 官方脚本以 root 通过 nohup 启动了 HFish，必须在此彻底回收，
    #    否则会残留 root 业务进程并占用 4433/4434，导致后续以 HFishLite 启动时报“已运行”。
    if [ -n "$(hfish_find_pids)" ]; then
        hfish_log "reclaiming processes started by install.sh: $(hfish_find_pids | tr '\n' ' ')"
        hfish_terminate_pids 15 || hfish_log "warn: 仍有 HFish 进程未能终止"
    fi
    rootleft="$(hfish_find_root_pids)"
    if [ -n "${rootleft}" ]; then
        hfish_terminate_pids 10 || true
        rootleft="$(hfish_find_root_pids)"
        [ -n "${rootleft}" ] && fail "官方安装脚本启动的 root 进程仍未退出（PID：$(printf '%s' "${rootleft}" | tr '\n' ' ')）。为避免以 root 长期运行 HFish，安装已中止，请终止这些进程后重新安装。"
    fi
    # 2) 移除官方脚本写入的 crontab 每分钟守护项（改由应用中心管理启停）
    if command -v crontab >/dev/null 2>&1; then
        before="$(crontab -l 2>/dev/null)"
        if printf '%s\n' "${before}" | grep -qF "${HFISH_DATA_DIR}/hfish"; then
            after="$(printf '%s\n' "${before}" | grep -v -F "${HFISH_DATA_DIR}/hfish")"
            printf '%s\n' "${after}" | crontab - >/dev/null 2>&1 \
                && hfish_log "removed crontab entry pointing to ${HFISH_DATA_DIR}/hfish" \
                || hfish_log "warn: 清理 crontab 失败，请手动检查 crontab -l"
        fi
    fi
    # 3) 撤销官方脚本追加到 /etc/profile 的 unset MAILCHECK（仅当安装前不存在）
    if [ "${had_marker}" = "0" ] && [ -f /etc/profile ]; then
        if grep -qE "^${HFISH_PROFILE_MARKER}$" /etc/profile 2>/dev/null; then
            cp -f /etc/profile "${TRIM_PKGVAR}/.etc_profile.bak" 2>/dev/null || true
            if grep -vE "^${HFISH_PROFILE_MARKER}$" /etc/profile > "${TRIM_PKGVAR}/.etc_profile.new" 2>/dev/null; then
                cp -f "${TRIM_PKGVAR}/.etc_profile.new" /etc/profile 2>/dev/null \
                    && hfish_log "reverted ${HFISH_PROFILE_MARKER} appended to /etc/profile" \
                    || hfish_log "warn: 撤销 /etc/profile 追加行失败，请手动检查"
            fi
            rm -f "${TRIM_PKGVAR}/.etc_profile.new" 2>/dev/null || true
        fi
    fi
}

# ---------- 权限与能力 ----------

apply_ownership() {
    local group f
    [ -n "${HFISH_SVC_USER}" ] || return 0
    group="$(id -gn "${HFISH_SVC_USER}" 2>/dev/null)"
    [ -n "${group}" ] || group="${HFISH_SVC_USER}"
    chown -R "${HFISH_SVC_USER}:${group}" "${HFISH_DATA_DIR}" 2>/dev/null \
        || hfish_log "warn: chown ${HFISH_DATA_DIR} 失败，包用户可能无法写入数据目录"
    chmod 0755 "${HFISH_DATA_DIR}" 2>/dev/null || true
    for f in "${HFISH_DATA_DIR}/hfish" "${HFISH_DATA_DIR}/install.sh" \
             "${HFISH_DATA_DIR}/${HFISH_VERSION}/hfish" \
             "${HFISH_DATA_DIR}/${HFISH_VERSION}/server" \
             "${HFISH_DATA_DIR}/${HFISH_VERSION}/tools"; do
        [ -f "${f}" ] && chmod 0755 "${f}" 2>/dev/null
    done
    hfish_log "ownership applied: ${HFISH_SVC_USER}:${group}"
}

# 低端口蜜罐策略：绝不对主二进制/子进程授予文件能力（setcap），也不以 root 运行 HFish
# 审核要求：低端口特权操作不得由主二进制的特权能力承担。1.0.8 明确：
#   - 不改变 HFish 自身蜜罐的启用状态（Tomcat 80 / TCP 135 保持启用，功能不改）；
#   - 应用以非 root 用户运行，绑定 1024 以下端口必然 permission denied，
#     因此控制台显示「蜜罐部分离线」属预期行为，需用户自行关闭这两个蜜罐或改用高位端口。
lowport_policy() {
    local p
    # 1) 清除历史上可能残留的 security.capability 扩展属性，恢复最小权限
    if command -v setcap >/dev/null 2>&1; then
        for p in "${HFISH_DATA_DIR}/hfish" \
                 "${HFISH_DATA_DIR}/${HFISH_VERSION}/hfish" \
                 "${HFISH_DATA_DIR}/${HFISH_VERSION}/server"; do
            [ -f "${p}" ] || continue
            if getcap "${p}" 2>/dev/null | grep -q 'cap_'; then
                setcap -r "${p}" >>"${HFISH_INFO_LOG}" 2>&1 \
                    && hfish_log "removed stale file capability: ${p}" \
                    || hfish_log "warn: 清除文件能力失败：${p}"
            fi
        done
    fi
    # 2) 记录策略标记，供生命周期脚本与文档核对
    printf '%s\n' \
        "policy=no-setcap-on-main-binary" \
        "honeypot_state=unchanged" \
        "expect=partial-offline-on-ports-below-1024" \
        "note=非 root 运行，无法绑定 1024 以下端口；Tomcat(80)/TCP(135) 未绑定成功属预期" \
        > "${HFISH_LOWPORT_MARKER}" 2>/dev/null || true
    hfish_log "lowport policy: 未对主二进制授予任何文件能力；应用以非 root 用户运行，无法绑定 1024 以下端口。Tomcat(80)/TCP(135) 等低端口蜜罐的启用状态未做任何改动，未绑定成功属预期，控制台显示「蜜罐部分离线」为预期行为，处置方式见 README「低端口蜜罐」章节"
    return 0
}

apply_permissions() {
    apply_ownership
    lowport_policy
}

write_state() {
    local bind
    bind="$(hfish_opt_bind 2>/dev/null)" || bind="${HFISH_DEFAULT_BIND}"
    cat > "${HFISH_STATE_FILE}" 2>/dev/null <<EOF
version=${HFISH_VERSION}
arch=${HFISH_ARCH}
package=${HFISH_PACKAGE}
service_user=${HFISH_SVC_USER}
bind_addr=${bind}
lowport=none-granted
lowport_note=honeypots-unchanged-partial-offline-below-1024-expected
installed_at=$(date '+%Y-%m-%d %H:%M:%S')
EOF
    [ -s "${HFISH_STATE_FILE}" ] || hfish_log "warn: 无法写入状态文件 ${HFISH_STATE_FILE}"
}

# ---------- 主流程 ----------

main() {
    hfish_diag "installer main enter: force=${HFISH_FORCE} argv=$*"

    # 1.2.8：web_addr 固定为回环 127.0.0.1:14433，对外 4433 由前置转发进程绑 0.0.0.0 提供。
    # 安装向导不再收集监听地址，这里显式压住平台可能残留的旧向导变量，保证安装时按回环落盘。
    wizard_bind_addr="auto"
    wizard_bind_custom=""
    hfish_log "install: 监听地址按安装阶段固定值处理（web_addr=$(hfish_web_listen_addr)，对外 $(hfish_web_forward_addr) 由前置转发提供）"

    hfish_diag_begin "installer.require_root"
    require_root
    hfish_diag_end 0

    hfish_diag_begin "installer.require_commands"
    require_commands
    hfish_diag_end 0

    hfish_diag_begin "installer.dirs"
    ensure_dirs
    check_disk
    hfish_diag_end 0

    hfish_diag_begin "installer.params"
    HFISH_ARCH="$(hfish_detect_arch)" \
        || fail "不支持的系统架构（$(uname -m)）。本应用仅支持 x86_64 与 aarch64 设备。"
    HFISH_VERSION="$(hfish_resolve_version)" \
        || fail "向导中的 HFish 版本号不合法：${wizard_hfish_version:-<空>}，请填写形如 3.3.6 的版本号。"
    HFISH_BASE_URL="$(hfish_resolve_base)" \
        || fail "官方下载地址前缀不合法：${wizard_download_base:-<空>}，请填写 http(s) 开头的地址。"
    hfish_diag_end 0

    hfish_log "install start: version=${HFISH_VERSION} arch=${HFISH_ARCH} pkgvar=${TRIM_PKGVAR}"
    hfish_diag "install params: version=${HFISH_VERSION} arch=${HFISH_ARCH} base=${HFISH_BASE_URL} force=${HFISH_FORCE}"

    hfish_diag_begin "installer.service_user"
    ensure_service_user
    hfish_diag_end 0

    hfish_diag_begin "installer.link"
    ensure_link
    hfish_diag_end 0

    if [ "${HFISH_FORCE}" = "0" ] && hfish_is_installed \
        && [ "$(hfish_state_get version)" = "${HFISH_VERSION}" ] \
        && [ -f "${HFISH_DATA_DIR}/${HFISH_VERSION}/hfish" ]; then
        hfish_log "already installed (version=${HFISH_VERSION}), skip install command"
        hfish_diag "skip install: 目标版本已完整安装"
        # 已安装同版本时仍要对齐版本状态：历史遗留的 version 标记/升级包残留
        # 会让启动阶段按不存在的版本目录运行（1.0.4 设备实测故障）
        hfish_align_version_state "${HFISH_VERSION}" "install-skip" \
            || fail "已安装版本的目录 ${HFISH_DATA_DIR}/${HFISH_VERSION} 不完整（缺少 hfish），请先卸载后重新安装。"
        hfish_sync_top_binary "${HFISH_VERSION}" >/dev/null 2>&1 \
            || fail "顶层启动程序 ${HFISH_DATA_DIR}/hfish 与本次部署的 ${HFISH_DATA_DIR}/${HFISH_VERSION}/hfish 不一致且修复失败。详见 ${HFISH_INSTALL_LOG}。"
        ensure_config
        apply_permissions
        write_state
        return 0
    fi

    hfish_diag_begin "installer.acquire_package"
    acquire_package
    # 1.1.1：安装向导已移除「安装包 SHA256」字段，此处不再做哈希比对，
    # 包完整性由 acquire_package 内的 verify_package 与官方 HTTPS 通道保证。
    hfish_diag "acquire result: source=${HFISH_PACKAGE_SOURCE:-unknown} package=${HFISH_PACKAGE} bytes=$(wc -c < "${HFISH_PACKAGE}" 2>/dev/null | tr -d ' ') cost=$((SECONDS - HFISH_DL_START))s"
    hfish_diag_end 0

    hfish_diag_begin "installer.deploy"
    deploy_payload
    # 部署完成即对齐版本状态：顶层 version 标记、config 版本、残留升级包都归位到本次部署版本，
    # 保证随后官方 install.sh 与平台启动都指向真实存在的版本目录（1.0.5 修复点）
    hfish_align_version_state "${HFISH_VERSION}" "install-deploy" \
        || fail "部署后版本目录 ${HFISH_DATA_DIR}/${HFISH_VERSION} 不完整（缺少 hfish），无法启动 HFish。请检查存储空间与安装包完整性。"
    # 官方 install.sh 会自行启动一次 HFish（随后被回收）：先行写入仅 IPv4 的监听配置，
    # 保证任何瞬间的监听只落在 IPv4 上。
    ensure_config
    hfish_diag_end 0

    hfish_diag_begin "installer.official_install"
    run_official_install
    hfish_diag_end 0

    hfish_diag_begin "installer.version_state"
    # 官方 install.sh 运行期间可能再次写坏 version 标记或拉取升级包，这里二次对齐并留痕
    hfish_align_version_state "${HFISH_VERSION}" "install-post-official" \
        || fail "官方安装脚本执行后版本状态异常：${HFISH_DATA_DIR}/${HFISH_VERSION} 缺少 hfish，无法启动 HFish。详见 ${HFISH_INSTALL_LOG}。"
    # 官方 install.sh 会按硬编码路径操作 /usr/share/hfish：若它把软链替换成实体目录，
    # 系统路径下就会留下一份"非本次部署"的程序与版本目录，后续启动若被误用会按错误版本目录运行。
    # 这里再次核对软链，实体残留一律改名隔离后再重建指向本应用数据目录的软链（1.0.5 修复点）。
    ensure_link
    hfish_diag_end 0

    hfish_diag_begin "installer.finalize"
    ensure_config
    # 官方 install.sh 与 HFish 自身的升级流程都可能改写顶层 hfish 二进制，
    # 这里最后一次把它同步回本次部署版本目录内的程序（1.0.5 修复点）
    hfish_sync_top_binary "${HFISH_VERSION}" >/dev/null 2>&1 \
        || fail "顶层启动程序 ${HFISH_DATA_DIR}/hfish 与本次部署的 ${HFISH_DATA_DIR}/${HFISH_VERSION}/hfish 不一致且修复失败，安装已中止。详见 ${HFISH_INSTALL_LOG}。"
    apply_permissions
    write_state
    hfish_diag_end 0

    hfish_log "install finished: version=${HFISH_VERSION} arch=${HFISH_ARCH} user=${HFISH_SVC_USER}"
    return 0
}

guard_self_path
main "$@"
rc=$?
hfish_diag_end "${rc}"
if [ "${rc}" -ne 0 ] && [ "${HFISH_FAIL_MSG_DONE}" = "0" ]; then
    _msg="HFish 安装脚本在第 ${HFISH_STAGE:-installer} 阶段以非 0 状态退出（退出码 ${rc}），完整阶段与退出码记录见诊断日志 ${HFISH_INSTALL_LOG}。"
    printf '%s\n' "${_msg}" >&2
    if [ -n "${TRIM_TEMP_LOGFILE:-}" ]; then
        printf '%s\n' "${_msg}" >> "${TRIM_TEMP_LOGFILE}" 2>/dev/null || true
    fi
fi
exit "${rc}"