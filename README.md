# 🇹🇼 SOCKS5 全局代理管理工具

<div align="center">

![License](https://img.shields.io/badge/license-MIT-blue.svg)
![Platform](https://img.shields.io/badge/platform-Linux-orange.svg)
![Shell](https://img.shields.io/badge/shell-Bash-green.svg)

**基于 mihomo (Clash Meta) 内核的系统级全局代理解决方案**

*一键安装 · 开机自启 · 真全局 TUN 模式 · 负载均衡*

</div>

---

## ✨ 功能特性

- 🚀 **真正的 100% 全局代理**：基于 TUN 虚拟网卡，接管所有流量（包括 ping、游戏、Docker 等）
- ⚡ **开机自动启动**：通过 systemd 注册为系统服务，开机即运行
- 🔄 **负载均衡**：支持同时使用多个端口，自动分配流量
- 🎯 **单端口模式**：可选择单个端口使用
- 🛡️ **防 DNS 泄露**：内置 fake-ip 和 dns-hijack
- 📊 **交互式菜单**：友好的终端菜单，轻松管理
- 🌐 **IPv6 支持**：完美支持 IPv6 代理服务器
- 🔧 **智能下载**：自动获取最新 mihomo 版本，失败时交互式询问

## 📋 系统要求

- Linux 系统 (Ubuntu/Debian/CentOS/Arch 等)
- root 权限
- Bash 4.0+
- curl, gzip, systemd

## 🚀 快速开始

### 1. 下载脚本

```bash
# 方式一：直接下载
wget https://raw.githubusercontent.com/xikkcn/socks5-global-proxy/main/socks.sh

# 方式二：克隆仓库
git clone https://github.com/xikkcn/socks5-global-proxy.git
cd socks5-global-proxy
```

### 2. 赋予执行权限

```bash
chmod +x socks.sh
```

### 3. 运行安装向导

```bash
sudo ./socks.sh install
```

安装过程中会提示你选择：
- **代理模式**：单端口 / 负载均衡
- **端口选择**：10001-10008 中选择一个（单端口模式）

### 4. 日常管理 ⭐

**推荐使用交互式菜单进行管理：**

```bash
sudo ./socks.sh menu
```

菜单功能：
```
========================================
      🇹🇼 SOCKS5 全局代理管理工具       
========================================

当前状态: ● 运行中
开机自启: 已启用

操作菜单:
  1) 启动代理
  2) 停止代理
  3) 重启代理
  4) 查看详细状态
  5) 启用开机自启
  6) 禁用开机自启
  7) 重新配置 (更改端口/模式)
  8) 测试代理 (curl ip.sb)
  ---
  9) 卸载代理
  0) 退出
```

## 📖 完整命令列表

| 命令 | 说明 |
|------|------|
| `sudo ./socks.sh install` | 运行安装向导（首次使用） |
| `sudo ./socks.sh menu` | **进入交互式管理菜单（推荐）** ⭐ |
| `sudo ./socks.sh start` | 启动代理服务 |
| `sudo ./socks.sh stop` | 停止代理服务（恢复直连） |
| `sudo ./socks.sh restart` | 重启代理服务 |
| `sudo ./socks.sh status` | 查看服务状态 |
| `sudo ./socks.sh enable-auto` | 启用开机自启 |
| `sudo ./socks.sh disable-auto` | 禁用开机自启 |
| `sudo ./socks.sh uninstall` | 彻底卸载代理 |

## ⚙️ 配置说明

### 修改代理服务器信息

编辑 `socks.sh` 文件顶部的变量：

```bash
PROXY_IP="你的代理服务器IP"
PROXY_USER="你的用户名"
PROXY_PASS="你的密码"
VALID_PORTS=(10001 10002 10003 10004 10005 10006 10007 10008)
```

### 配置文件位置

安装后，mihomo 配置文件位于：
```
/etc/mihomo/config.yaml
```

## 🔍 验证代理是否工作

```bash
# 测试 IP
curl ip.sb

# 测试 DNS
nslookup google.com

# 测试速度
curl -o /dev/null -s -w "下载速度: %{speed_download} bytes/s\n" http://speedtest.tele2.net/10MB.zip
```

## 🐛 常见问题

### Q: 安装时提示下载失败？
A: 脚本会自动尝试多个下载源。如果都失败，会提示你手动粘贴最新的 mihomo 下载链接。请访问 https://github.com/MetaCubeX/mihomo/releases 获取。

### Q: 如何切换端口？
A: 运行 `sudo ./socks.sh menu`，选择 `7) 重新配置`，即可切换端口或模式。

### Q: 如何临时恢复直连？
A: 运行 `sudo ./socks.sh stop`，需要时再 `sudo ./socks.sh start`。

### Q: 开机自启没有生效？
A: 运行 `sudo ./socks.sh enable-auto` 手动启用。

### Q: 如何查看日志？
A: 运行 `sudo journalctl -u mihomo -f` 查看实时日志。

## 📝 更新日志

### v1.0.0 (2026-06-26)
- ✨ 初始版本发布
- 🎉 支持单端口和负载均衡模式
- 🚀 基于 mihomo TUN 模式实现真全局代理
- 📊 交互式管理菜单

## 📄 许可证

MIT License

## 🤝 贡献

欢迎提交 Issue 和 Pull Request！

## ⭐ Star 历史

如果这个项目对你有帮助，请给一个 Star 支持一下！

---

<div align="center">

**Made with ❤️ for SOCKS5 Users**

[Report Bug](https://github.com/你的用户名/socks5-global-proxy/issues) · [Request Feature](https://github.com/你的用户名/socks5-global-proxy/issues)

</div>
