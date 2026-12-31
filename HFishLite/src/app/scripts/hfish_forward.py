#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""HFishLite 管理台前置转发器（仅 IPv4）。

形态：
    外部 0.0.0.0:<web_port>（纯 IPv4 通配）
        → 本脚本
        → 127.0.0.1:<inner_port>（HFish 自身监听的回环地址）

为什么需要这一层：
    1. HFish 会把通配 host（"0.0.0.0"）归一成空 host，Go 随即用 ":端口" 建立
       AF_INET6 双栈 socket，4433 就会对外暴露 IPv6（ss 显示 *:4433）；
    2. 只绑某块网卡的 IPv4 虽然只剩 IPv4，但换 IP、多网卡、容器网桥、
       平台从其它地址探测时都会不可达。

    因此让 HFish 只绑回环，对外可达性交给本脚本：ss 上只出现
    "0.0.0.0:4433"（IPv4）与 "127.0.0.1:14433"（IPv4），不含任何 IPv6 监听，
    同时任意 IPv4 地址（含 127.0.0.1）都能访问管理台。

依赖：仅标准库，fnOS 自带 python3（设备实证 1.2.1202/x86 常驻 python3 与 python3.12）。
"""

import argparse
import errno
import os
import signal
import socket
import sys
import threading
import time

BUF_SIZE = 65536
_stop = threading.Event()


def parse_addr(text):
    host, sep, port = text.rpartition(":")
    if not sep or not host or not port.isdigit():
        raise argparse.ArgumentTypeError("地址必须写成 host:port，收到：%r" % text)
    return host, int(port)


def log(msg):
    sys.stderr.write("[forward] %s\n" % msg)
    sys.stderr.flush()


def write_pid_file(path):
    if not path:
        return
    tmp = "%s.tmp.%d" % (path, os.getpid())
    with open(tmp, "w") as fp:
        fp.write("%d\n" % os.getpid())
    os.replace(tmp, path)


def clear_pid_file(path):
    if not path:
        return
    try:
        with open(path, "r") as fp:
            current = fp.read().strip()
        if current == str(os.getpid()):
            os.unlink(path)
    except OSError:
        pass


def pump(src, dst):
    """单向搬运；结束时只半关闭写方向，读方向仍由对向线程使用。"""
    try:
        while True:
            data = src.recv(BUF_SIZE)
            if not data:
                break
            dst.sendall(data)
    except (OSError, ValueError):
        pass
    finally:
        try:
            dst.shutdown(socket.SHUT_WR)
        except OSError:
            pass


def handle(client, target, peer):
    upstream = None
    try:
        upstream = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        upstream.settimeout(10)
        upstream.connect(target)
        upstream.settimeout(None)
        for sock in (client, upstream):
            try:
                sock.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
            except OSError:
                pass
        back = threading.Thread(target=pump, args=(client, upstream), daemon=True)
        back.start()
        pump(upstream, client)
        back.join(timeout=30)
    except OSError as exc:
        log("connect %s:%d failed (peer %s): %s" % (target[0], target[1], peer, exc))
    finally:
        for sock in (client, upstream):
            if sock is not None:
                try:
                    sock.close()
                except OSError:
                    pass


def install_signals():
    def handler(signum, _frame):
        log("signal %d received, shutting down" % signum)
        _stop.set()

    for sig in (signal.SIGTERM, signal.SIGINT):
        try:
            signal.signal(sig, handler)
        except (ValueError, OSError):
            pass


def main(argv=None):
    parser = argparse.ArgumentParser(description="HFishLite IPv4-only front proxy")
    parser.add_argument("--listen", required=True, type=parse_addr,
                        help="对外监听地址，例如 0.0.0.0:4433")
    parser.add_argument("--target", required=True, type=parse_addr,
                        help="转发目标地址，例如 127.0.0.1:14433")
    parser.add_argument("--pid-file", default="", help="运行时的 pid 文件路径")
    args = parser.parse_args(argv)

    install_signals()

    server = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    try:
        server.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    except OSError:
        pass

    try:
        server.bind(args.listen)
    except OSError as exc:
        if exc.errno == errno.EADDRINUSE:
            log("bind %s:%d failed: 端口已被占用" % args.listen)
        else:
            log("bind %s:%d failed: %s" % (args.listen[0], args.listen[1], exc))
        try:
            server.close()
        except OSError:
            pass
        return 1

    server.listen(128)
    server.settimeout(1.0)
    write_pid_file(args.pid_file)
    log("listening on %s:%d (IPv4) -> %s:%d pid=%d"
        % (args.listen[0], args.listen[1], args.target[0], args.target[1], os.getpid()))

    try:
        while not _stop.is_set():
            try:
                client, peer = server.accept()
            except socket.timeout:
                continue
            except OSError as exc:
                if _stop.is_set():
                    break
                log("accept failed: %s" % exc)
                time.sleep(0.2)
                continue
            client.settimeout(None)
            threading.Thread(target=handle,
                             args=(client, args.target, peer),
                             daemon=True).start()
    finally:
        try:
            server.close()
        except OSError:
            pass
        clear_pid_file(args.pid_file)
        log("stopped")
    return 0


if __name__ == "__main__":
    sys.exit(main())
