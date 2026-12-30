#!/bin/bash
# HFish 轻量版：执行 HFish 卸载命令
# 流程：停止 HFish 进程 → 清理官方 install.sh 写入的 crontab 守护项 → 撤销 /etc/profile 追加行
#       → 解除 /usr/share/hfish 软链（或挂载）→ 按向导决定是否删除数据与配置
# 说明：HFish 官方未提供 Linux 卸载脚本（官方包内只有 install.sh），本脚本按官方安装动作逐项回滚。
# 幂等：重复执行不产生额外副作用。
set -u

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
if [ ! -f "${SCRIPT_DIR}/common.sh" ]; then
    printf '缺少公共脚本 common.sh：%s\n' "${SCRIPT_DIR}" >&2
    exit 1
fi
# shellcheck source=/dev/null
. "${SCRIPT_DIR}/common.sh"

WARNINGS=0
warn() {
    WARNINGS=$((WARNINGS + 1))
    hfish_log "WARN: $1"
    printf '%s\n' "$1" >&2
}

hfish_log "uninstall start: data_dir=${HFISH_DATA_DIR} purge=${wizard_purge_data:-false}"

# ---------- 1. 停止进程 ----------

stop_processes() {
    local pid
    if [ -z "$(hfish_find_pids)" ]; then
        # 兜底：PID 文件中的进程若确实属于本应用（按 exe realpath 判定，含 root 残留）也要终止
        pid="$(tr -d ' \r\n' < "${HFISH_PID_FILE}" 2>/dev/null)"
        if [ -n "${pid}" ] && hfish_is_pid_alive "${pid}" && hfish_pid_matches "${pid}"; then
            hfish_log "stopping stale pid from pidfile: ${pid}"
            kill -TERM "${pid}" 2>/dev/null || true
            sleep 2
            hfish_is_pid_alive "${pid}" && kill -KILL "${pid}" 2>/dev/null || true
        fi
        rm -f "${HFISH_PID_FILE}" 2>/dev/null || true
        if [ -z "$(hfish_find_pids)" ]; then
            hfish_log "no running HFish process"
            return 0
        fi
    fi
    hfish_log "stopping pids: $(hfish_find_pids | tr '\n' ' ')"
    if ! hfish_terminate_pids 15; then
        warn "HFish 进程未能在超时内全部退出（可能为以 root 运行的残留进程），请手动检查：ps -ef | grep ${HFISH_DATA_DIR}"
    fi
    rm -f "${HFISH_PID_FILE}" 2>/dev/null || true
    return 0
}

# ---------- 2. crontab ----------

clean_crontab() {
    local before after
    command -v crontab >/dev/null 2>&1 || { hfish_log "crontab 不可用，跳过"; return 0; }
    before="$(crontab -l 2>/dev/null)"
    [ -n "${before}" ] || { hfish_log "crontab 为空，跳过"; return 0; }
    if ! printf '%s\n' "${before}" | grep -qF "${HFISH_DATA_DIR}/hfish"; then
        hfish_log "crontab 无本应用条目，跳过"
        return 0
    fi
    after="$(printf '%s\n' "${before}" | grep -v -F "${HFISH_DATA_DIR}/hfish")"
    if printf '%s\n' "${after}" | crontab - >/dev/null 2>&1; then
        hfish_log "removed crontab entry: ${HFISH_DATA_DIR}/hfish"
    else
        warn "清理 crontab 失败，请手动检查：crontab -l"
    fi
    return 0
}

# ---------- 3. /etc/profile ----------

clean_profile() {
    [ -f /etc/profile ] || return 0
    grep -qE "^${HFISH_PROFILE_MARKER}$" /etc/profile 2>/dev/null || { hfish_log "/etc/profile 无追加行"; return 0; }
    if [ -f "${TRIM_PKGVAR}/.etc_profile.bak" ] \
        && ! grep -qE "^${HFISH_PROFILE_MARKER}$" "${TRIM_PKGVAR}/.etc_profile.bak" 2>/dev/null; then
        if grep -vE "^${HFISH_PROFILE_MARKER}$" /etc/profile > "${TRIM_PKGVAR}/.etc_profile.new" 2>/dev/null \
            && cp -f "${TRIM_PKGVAR}/.etc_profile.new" /etc/profile 2>/dev/null; then
            hfish_log "reverted ${HFISH_PROFILE_MARKER} in /etc/profile"
        else
            warn "撤销 /etc/profile 追加行失败，请手动检查"
        fi
        rm -f "${TRIM_PKGVAR}/.etc_profile.new" 2>/dev/null || true
    else
        hfish_log "未找到安装前的 /etc/profile 备份，保留该行以免影响其它程序"
    fi
    return 0
}

# ---------- 4. 软链 ----------

clean_link() {
    if mountpoint -q "${HFISH_LINK_DIR}" 2>/dev/null; then
        if umount "${HFISH_LINK_DIR}" 2>/dev/null; then
            hfish_log "unmounted ${HFISH_LINK_DIR}"
        else
            warn "无法卸载挂载点 ${HFISH_LINK_DIR}，请手动处理"
        fi
        return 0
    fi
    if [ -L "${HFISH_LINK_DIR}" ]; then
        local target
        target="$(readlink -f "${HFISH_LINK_DIR}" 2>/dev/null)"
        if [ "${target}" = "$(readlink -f "${HFISH_DATA_DIR}" 2>/dev/null)" ]; then
            rm -f "${HFISH_LINK_DIR}" 2>/dev/null \
                && hfish_log "removed link ${HFISH_LINK_DIR}" \
                || warn "移除软链 ${HFISH_LINK_DIR} 失败"
        else
            hfish_log "软链 ${HFISH_LINK_DIR} 指向 ${target}，非本应用创建，保留"
        fi
        return 0
    fi
    if [ -d "${HFISH_LINK_DIR}" ] && [ -z "$(ls -A "${HFISH_LINK_DIR}" 2>/dev/null)" ]; then
        rmdir "${HFISH_LINK_DIR}" 2>/dev/null || true
        hfish_log "removed empty dir ${HFISH_LINK_DIR}"
    elif [ -d "${HFISH_LINK_DIR}" ]; then
        # 系统路径下仍有实体目录（历史官方安装或旧版本遗留）：整体改名隔离而非保留原地，
        # 否则下次启动会隐式使用其中残留的 hfish 程序与 3.3.x 版本目录（1.0.4 实测故障根因）。
        local qrc=0
        hfish_quarantine_system_residue "uninstall" || qrc=$?
        case "${qrc}" in
            0) : ;;
            2) warn "${HFISH_LINK_DIR} 为挂载点，未做处理，请手动确认是否已有其它 HFish 安装" ;;
            *) warn "隔离 ${HFISH_LINK_DIR} 实体残留失败（需要 root 权限），请手动移走该目录" ;;
        esac
    fi
    return 0
}

# ---------- 5. 数据 ----------

clean_data() {
    local purge="${wizard_purge_data:-false}"
    # 1.1.8 起卸载确认改用 checkbox，提交值可能是数组序列化或多选项串，先归一为 true/false
    if hfish_wizard_flag_true "${purge}"; then
        purge="true"
    fi
    case "${purge}" in
        true|True|TRUE|1|yes|on)
            if [ -n "${HFISH_DATA_DIR}" ] && [ "${HFISH_DATA_DIR}" != "/" ]; then
                rm -rf "${HFISH_DATA_DIR}" 2>/dev/null \
                    && hfish_log "purged data dir ${HFISH_DATA_DIR}" \
                    || warn "删除数据目录失败：${HFISH_DATA_DIR}"
            fi
            rm -rf "${HFISH_CACHE_DIR}" 2>/dev/null || true
            ;;
        *)
            hfish_log "keep data dir ${HFISH_DATA_DIR}（向导未选择删除）"
            rm -rf "${HFISH_CACHE_DIR}" 2>/dev/null || true
            # 保留数据目录时对齐版本状态：清掉「版本目录不存在」的升级包残留与过期 version 标记，
            # 否则重新安装后仍可能按不存在的版本目录启动（1.0.4 实测故障）。
            local keep_ver=""
            keep_ver="$(hfish_max_version_dir 2>/dev/null)"
            if [ -n "${keep_ver}" ] && hfish_dir_has_version "${keep_ver}"; then
                hfish_align_version_state "${keep_ver}" "uninstall-keep" >/dev/null 2>&1 \
                    || hfish_log "warn: 卸载时版本状态对齐未完成"
            else
                hfish_log "warn: 数据目录中没有可用的版本目录，跳过版本状态对齐"
            fi
            ;;
    esac
    rm -f "${HFISH_STATE_FILE}" 2>/dev/null || true
    # 低端口蜜罐策略标记与历史文件能力记录一并清除，避免残留状态影响再次安装
    rm -f "${HFISH_LOWPORT_MARKER}" 2>/dev/null || true
    # 安装阶段若被 SIGKILL，中性运行目录（脚副本）无法自行清理，这里兜底删除
    hfish_cleanup_neutral_dir
    rm -rf "${TRIM_PKGVAR}/.extract."* 2>/dev/null || true
    rm -rf "${TRIM_PKGVAR}/.fpkrun" 2>/dev/null || true
    rm -f "${TRIM_PKGVAR}/.etc_profile.new" 2>/dev/null || true
    return 0
}

stop_processes
clean_crontab
clean_profile
clean_link
clean_data

hfish_log "uninstall finished: warnings=${WARNINGS}"
printf 'HFish 卸载命令已完成，告警数：%s\n' "${WARNINGS}"
exit 0
