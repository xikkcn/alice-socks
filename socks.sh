#!/bin/bash

# ==========================================
# 🇹🇼 系统级全局代理管理脚本 (mihomo TUN 模式)
# ==========================================

PROXY_IP="2a14:67c0:116::1"
PROXY_USER="alice"
PROXY_PASS="alicefofo123..OVO"
VALID_PORTS=(10001 10002 10003 10004 10005 10006 10007 10008)
CONFIG_FILE="/etc/mihomo/config.yaml"
SERVICE_FILE="/etc/systemd/system/mihomo.service"

R='\033[0;31m'; G='\033[0;32m'; Y='\033[1;33m'; B='\033[0;34m'; C='\033[0m'

check_root() {
    if [ "$EUID" -ne 0 ]; then
        echo -e "${R}错误: 此脚本需要 root 权限运行。请使用 sudo 执行。${C}"
        exit 1
    fi
}

# 修复 hostname 警告
fix_hostname() {
    local hostname=$(hostname)
    if ! grep -q "$hostname" /etc/hosts 2>/dev/null; then
        echo "127.0.1.1 $hostname" >> /etc/hosts
        echo -e "${Y}已修复 hostname 解析${C}"
    fi
}

cleanup_old() {
    systemctl stop mihomo 2>/dev/null
    systemctl disable mihomo 2>/dev/null
    rm -f "$SERVICE_FILE"
    systemctl daemon-reload
}

generate_config() {
    local mode=$1
    local selected_port=$2
    
    cat <<EOF > "$CONFIG_FILE"
mixed-port: 7890
allow-lan: false
mode: rule
log-level: info
unified-delay: true
global-client-fingerprint: chrome
find-process-mode: strict

profile:
  store-selected: true
  store-fake-ip: true

tun:
  enable: true
  stack: system
  auto-route: true
  auto-detect-interface: true
  dns-hijack:
    - "any:53"

dns:
  enable: true
  listen: "0.0.0.0:1053"
  ipv6: true
  enhanced-mode: fake-ip
  fake-ip-range: 198.18.0.1/16
  nameserver:
    - https://dns.alidns.com/dns-query
    - https://doh.pub/dns-query
  fallback:
    - https://dns.cloudflare.com/dns-query
    - https://dns.google/dns-query
  fallback-filter:
    geoip: true
    geoip-code: CN
    ipcidr:
      - 240.0.0.0/4

proxies:
EOF

    if [ "$mode" = "single" ]; then
        cat <<EOF >> "$CONFIG_FILE"
  - name: "TW-Proxy"
    type: socks5
    server: "${PROXY_IP}"
    port: ${selected_port}
    username: "${PROXY_USER}"
    password: "${PROXY_PASS}"

proxy-groups:
  - name: "🇹🇼 台湾家宽"
    type: select
    proxies:
      - TW-Proxy

rules:
  - MATCH,🇹🇼 台湾家宽
EOF
        echo -e "${G}配置模式: 单端口 (${selected_port})${C}"
    else
        for port in "${VALID_PORTS[@]}"; do
            cat <<EOF >> "$CONFIG_FILE"
  - name: "TW-${port}"
    type: socks5
    server: "${PROXY_IP}"
    port: ${port}
    username: "${PROXY_USER}"
    password: "${PROXY_PASS}"
EOF
        done

        cat <<EOF >> "$CONFIG_FILE"

proxy-groups:
  - name: "🇹🇼 台湾家宽-负载均衡"
    type: load-balance
    url: "http://www.gstatic.com/generate_204"
    interval: 300
    proxies:
EOF
        for port in "${VALID_PORTS[@]}"; do
            echo "      - TW-${port}" >> "$CONFIG_FILE"
        done

        cat <<EOF >> "$CONFIG_FILE"

rules:
  - MATCH,🇹🇼 台湾家宽-负载均衡
EOF
        echo -e "${G}配置模式: 负载均衡 (10001-10008)${C}"
    fi
}

generate_service() {
    cat <<EOF > "$SERVICE_FILE"
[Unit]
Description=mihomo Daemon, Another Clash Kernel.
After=network.target NetworkManager.service systemd-networkd.service

[Service]
Type=simple
LimitNPROC=500
LimitNOFILE=1000000
CapabilityBoundingSet=CAP_NET_ADMIN CAP_NET_RAW CAP_NET_BIND_SERVICE CAP_SYS_TIME CAP_SYS_PTRACE CAP_DAC_READ_SEARCH CAP_DAC_OVERRIDE
AmbientCapabilities=CAP_NET_ADMIN CAP_NET_RAW CAP_NET_BIND_SERVICE CAP_SYS_TIME CAP_SYS_PTRACE CAP_DAC_READ_SEARCH CAP_DAC_OVERRIDE
Restart=always
ExecStartPre=/usr/bin/sleep 1s
ExecStart=/usr/local/bin/mihomo -d /etc/mihomo
ExecReload=/bin/kill -HUP \$MAINPID

[Install]
WantedBy=multi-user.target
EOF
}

download_mihomo() {
    local arch=$1
    local download_url=""
    local max_attempts=3
    
    # 已知的最新下载链接（从用户提供的信息）
    local known_url="https://github.com/MetaCubeX/mihomo/releases/download/Prerelease-Alpha/mihomo-linux-${arch}-alpha-59ffb63.gz"
    
    echo -e "${Y}尝试下载 mihomo...${C}"
    
    # 尝试 1: 使用已知链接
    echo "尝试 1: 使用已知链接"
    download_url="$known_url"
    
    for attempt in $(seq 1 $max_attempts); do
        echo -e "${Y}下载尝试 $attempt/$max_attempts...${C}"
        
        # 使用 curl 下载，添加 User-Agent 和清理 URL
        curl -L \
            -H "User-Agent: Mozilla/5.0" \
            -H "Accept: application/octet-stream" \
            --retry 2 \
            --connect-timeout 10 \
            --max-time 60 \
            "$download_url" \
            -o /tmp/mihomo.gz 2>/dev/null
        
        # 检查文件大小
        local file_size=$(stat -c%s "/tmp/mihomo.gz" 2>/dev/null || echo 0)
        
        if [ "$file_size" -gt 5000000 ]; then
            echo -e "${G}下载成功！(大小: $(($file_size / 1024 / 1024)) MB)${C}"
            return 0
        else
            echo -e "${R}下载失败或文件损坏 (大小: $file_size 字节)${C}"
            rm -f /tmp/mihomo.gz
        fi
        
        sleep 2
    done
    
    # 如果自动下载都失败，询问用户
    echo ""
    echo -e "${Y}========================================${C}"
    echo -e "${Y}自动下载失败，请协助提供下载链接${C}"
    echo -e "${Y}========================================${C}"
    echo ""
    echo "请访问: https://github.com/MetaCubeX/mihomo/releases"
    echo "找到最新的 linux-${arch} .gz 文件，右键复制链接地址"
    echo ""
    read -p "或者，直接粘贴最新的下载链接: " user_url
    
    if [ -n "$user_url" ]; then
        # 清理 URL（去除可能的空格和换行）
        user_url=$(echo "$user_url" | tr -d '[:space:]')
        
        echo -e "${Y}使用您提供的链接下载...${C}"
        curl -L \
            -H "User-Agent: Mozilla/5.0" \
            --connect-timeout 10 \
            --max-time 120 \
            "$user_url" \
            -o /tmp/mihomo.gz
        
        local file_size=$(stat -c%s "/tmp/mihomo.gz" 2>/dev/null || echo 0)
        
        if [ "$file_size" -gt 5000000 ]; then
            echo -e "${G}下载成功！(大小: $(($file_size / 1024 / 1024)) MB)${C}"
            return 0
        else
            echo -e "${R}下载仍然失败。请检查链接或网络连接。${C}"
            rm -f /tmp/mihomo.gz
            return 1
        fi
    else
        echo -e "${R}未提供链接，安装取消${C}"
        return 1
    fi
}

install_proxy() {
    check_root
    fix_hostname
    cleanup_old
    
    echo -e "${G}========================================${C}"
    echo -e "${G}      🇹🇼 系统级全局代理安装向导       ${C}"
    echo -e "${G}========================================${C}"
    echo ""
    
    echo -e "${Y}请选择代理模式:${C}"
    echo "  1) 单端口模式 (选择一个端口使用)"
    echo "  2) 负载均衡模式 (同时使用 10001-10008)"
    read -p "请选择 [1-2]: " mode_choice
    
    local mode="load-balance"
    local selected_port=10001
    
    case $mode_choice in
        1)
            echo -e "${Y}可用端口: ${VALID_PORTS[*]}${C}"
            while true; do
                read -p "请选择端口 (10001-10008): " selected_port
                if [[ " ${VALID_PORTS[*]} " =~ " ${selected_port} " ]]; then
                    mode="single"
                    break
                else
                    echo -e "${R}无效端口，请重新输入${C}"
                fi
            done
            ;;
        2)
            mode="load-balance"
            ;;
        *)
            echo -e "${Y}无效选择，默认使用负载均衡模式${C}"
            ;;
    esac
    
    echo ""
    echo -e "${Y}正在安装系统级全局代理 (mihomo)...${C}"
    
    ARCH=$(uname -m)
    case $ARCH in
        x86_64) ARCH="amd64" ;;
        aarch64) ARCH="arm64" ;;
        *) echo -e "${R}不支持的架构: $ARCH${C}"; exit 1 ;;
    esac
    
    if ! download_mihomo "$ARCH"; then
        echo -e "${R}安装失败：无法下载 mihomo${C}"
        exit 1
    fi
    
    echo "解压并安装..."
    gunzip -f /tmp/mihomo.gz
    chmod +x /tmp/mihomo
    mv /tmp/mihomo /usr/local/bin/mihomo

    mkdir -p /etc/mihomo
    generate_config "$mode" "$selected_port"
    generate_service
    systemctl daemon-reload
    
    echo -e "${Y}启用开机自启动...${C}"
    systemctl enable mihomo
    
    echo -e "${Y}启动服务...${C}"
    systemctl start mihomo

    sysctl -w net.ipv4.ip_forward=1 > /dev/null
    grep -q "net.ipv4.ip_forward=1" /etc/sysctl.conf || echo "net.ipv4.ip_forward=1" >> /etc/sysctl.conf

    echo ""
    echo -e "${G}========================================${C}"
    echo -e "${G}✔ 安装完成！${C}"
    echo -e "${G}========================================${C}"
    echo -e "代理模式: ${B}${mode}${C}"
    if [ "$mode" = "single" ]; then
        echo -e "使用端口: ${B}${selected_port}${C}"
    else
        echo -e "使用端口: ${B}10001-10008 (负载均衡)${C}"
    fi
    echo -e "开机自启: ${G}已启用${C}"
    echo -e "服务状态: 运行中"
    echo ""
    echo -e "${Y}使用 ${B}sudo ./socks.sh menu${C} 管理代理${C}"
}

show_status() {
    echo -e "${G}========================================${C}"
    echo -e "${G}         代理服务状态信息              ${C}"
    echo -e "${G}========================================${C}"
    
    if systemctl is-active --quiet mihomo; then
        echo -e "服务状态: ${G}● 运行中${C}"
    else
        echo -e "服务状态: ${R}○ 已停止${C}"
    fi
    
    if systemctl is-enabled --quiet mihomo 2>/dev/null; then
        echo -e "开机自启: ${G}已启用${C}"
    else
        echo -e "开机自启: ${Y}未启用${C}"
    fi
    
    if [ -f "$CONFIG_FILE" ]; then
        echo ""
        echo -e "${Y}当前配置:${C}"
        if grep -q "load-balance" "$CONFIG_FILE"; then
            echo -e "  模式: 负载均衡"
            echo -e "  端口: 10001-10008"
        else
            local port=$(grep "port:" "$CONFIG_FILE" | head -n 1 | awk '{print $2}')
            echo -e "  模式: 单端口"
            echo -e "  端口: $port"
        fi
    fi
    
    echo ""
    systemctl status mihomo --no-pager -l
}

interactive_menu() {
    while true; do
        clear
        echo -e "${G}========================================${C}"
        echo -e "${G}      🇹 SOCKS5 全局代理管理工具       ${C}"
        echo -e "${G}========================================${C}"
        echo ""
        
        if systemctl is-active --quiet mihomo 2>/dev/null; then
            echo -e "当前状态: ${G}● 运行中${C}"
        else
            echo -e "当前状态: ${R}○ 已停止${C}"
        fi
        
        if systemctl is-enabled --quiet mihomo 2>/dev/null; then
            echo -e "开机自启: ${G}已启用${C}"
        else
            echo -e "开机自启: ${Y}未启用${C}"
        fi
        
        echo ""
        echo -e "${B}操作菜单:${C}"
        echo "  1) 启动代理"
        echo "  2) 停止代理"
        echo "  3) 重启代理"
        echo "  4) 查看详细状态"
        echo "  5) 启用开机自启"
        echo "  6) 禁用开机自启"
        echo "  7) 重新配置 (更改端口/模式)"
        echo "  8) 测试代理 (curl ip.sb)"
        echo "  ---"
        echo "  9) 卸载代理"
        echo "  0) 退出"
        echo ""
        read -p "请选择操作 [0-9]: " choice
        
        case $choice in
            1) check_root; systemctl start mihomo; echo -e "${G}✔ 代理已启动${C}"; read -p "按回车继续..." ;;
            2) check_root; systemctl stop mihomo; echo -e "${Y}✔ 代理已停止${C}"; read -p "按回车继续..." ;;
            3) check_root; systemctl restart mihomo; echo -e "${G}✔ 代理已重启${C}"; read -p "按回车继续..." ;;
            4) show_status; read -p "按回车继续..." ;;
            5) check_root; systemctl enable mihomo; echo -e "${G}✔ 已启用开机自启${C}"; read -p "按回车继续..." ;;
            6) check_root; systemctl disable mihomo; echo -e "${Y}✔ 已禁用开机自启${C}"; read -p "按回车继续..." ;;
            7)
                check_root
                echo -e "${Y}重新配置将重启服务...${C}"
                read -p "继续? [y/N]: " confirm
                if [ "$confirm" = "y" ] || [ "$confirm" = "Y" ]; then
                    echo -e "${Y}请选择代理模式:${C}"
                    echo "  1) 单端口模式"
                    echo "  2) 负载均衡模式"
                    read -p "请选择 [1-2]: " mode_choice
                    local mode="load-balance"
                    local selected_port=10001
                    case $mode_choice in
                        1)
                            echo -e "${Y}可用端口: ${VALID_PORTS[*]}${C}"
                            while true; do
                                read -p "请选择端口 (10001-10008): " selected_port
                                if [[ " ${VALID_PORTS[*]} " =~ " ${selected_port} " ]]; then
                                    mode="single"
                                    break
                                else
                                    echo -e "${R}无效端口${C}"
                                fi
                            done
                            ;;
                    esac
                    generate_config "$mode" "$selected_port"
                    systemctl restart mihomo
                    echo -e "${G}✔ 配置已更新并重启${C}"
                fi
                read -p "按回车继续..."
                ;;
            8) echo -e "${Y}测试代理连接...${C}"; curl -s --connect-timeout 5 ip.sb; echo ""; read -p "按回车继续..." ;;
            9)
                check_root
                echo -e "${R}警告: 这将完全卸载代理服务！${C}"
                read -p "确定要卸载吗? [y/N]: " confirm
                if [ "$confirm" = "y" ] || [ "$confirm" = "Y" ]; then
                    systemctl stop mihomo 2>/dev/null
                    systemctl disable mihomo 2>/dev/null
                    rm -f "$SERVICE_FILE"
                    systemctl daemon-reload
                    rm -rf /etc/mihomo
                    rm -f /usr/local/bin/mihomo
                    echo -e "${G}✔ 卸载完成${C}"
                    exit 0
                fi
                ;;
            0) echo "退出。"; exit 0 ;;
            *) echo -e "${R}无效选择${C}"; sleep 1 ;;
        esac
    done
}

case "$1" in
    install) install_proxy ;;
    menu) check_root; interactive_menu ;;
    start) check_root; systemctl start mihomo; echo -e "${G}✔ 代理已启动${C}" ;;
    stop) check_root; systemctl stop mihomo; echo -e "${Y}✔ 代理已停止${C}" ;;
    restart) check_root; systemctl restart mihomo; echo -e "${G}✔ 代理已重启${C}" ;;
    status) show_status ;;
    enable-auto) check_root; systemctl enable mihomo; echo -e "${G}✔ 已启用开机自启${C}" ;;
    disable-auto) check_root; systemctl disable mihomo; echo -e "${Y}✔ 已禁用开机自启${C}" ;;
    uninstall)
        check_root
        echo -e "${R}卸载中...${C}"
        systemctl stop mihomo 2>/dev/null
        systemctl disable mihomo 2>/dev/null
        rm -f "$SERVICE_FILE"
        systemctl daemon-reload
        rm -rf /etc/mihomo
        rm -f /usr/local/bin/mihomo
        echo -e "${G}✔ 卸载完成${C}"
        ;;
    *)
        echo "用法: sudo $0 {install|menu|start|stop|restart|status|enable-auto|disable-auto|uninstall}"
        echo ""
        echo "  install      - 安装向导 (首次使用)"
        echo "  menu         - 交互式管理菜单 (推荐)"
        echo "  start        - 启动代理"
        echo "  stop         - 停止代理"
        echo "  restart      - 重启代理"
        echo "  status       - 查看状态"
        echo "  enable-auto  - 启用开机自启"
        echo "  disable-auto - 禁用开机自启"
        echo "  uninstall    - 卸载代理"
        ;;
esac
