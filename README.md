# Pies File Sharing

一个面向论文、PDF 和其他公开资料的文件共享服务。访客打开首页即可进入只读文件夹，浏览多级目录、预览或下载文件。管理员通过 `/admin` 登录，在浏览器中创建文件夹、批量上传、移动和删除文件。

## WSL 快速开始

在 Ubuntu 的 WSL 终端中运行，使用当前用户可访问的 Docker Engine、Compose v2+ 和 Python 3.12+。

```bash
cd /mnt/e/2026-2027/PiesFiles
bash scripts/start.sh
```

在 Windows 浏览器打开 [公开目录](http://127.0.0.1:8787/) 或 [管理入口](http://127.0.0.1:8787/admin)。管理员账号为 `admin`。首次启动会生成随机密码，终端会显示密码文件路径。默认使用以下命令在本机查看。

```bash
cat "${XDG_DATA_HOME:-$HOME/.local/share}/piesfiles/admin-password"
```

公开目录初始为空。登录后进入 Files，在目标目录选择上传或将多个文件拖入列表。回到无痕窗口打开首页即可查看，复制文件预览页地址即可分享。**放入 Files 的内容会公开**。

## 数据和日常操作

| 位置或命令 | 用途 |
| --- | --- |
| `$PIES_ROOT/files/` | 对外分享的文件 |
| `$PIES_ROOT/state/` | SQLite 数据库、账号和分享记录 |
| `$PIES_ROOT/admin-password` | 本机管理密钥 |
| `bash scripts/stop.sh` | 关闭本项目的本地容器 |
| `bash tests/run.sh` | 在独立数据目录和临时端口执行验收 |

`PIES_ROOT` 默认在 WSL 的 Linux 家目录下。可复制 `.env.example` 为 `.env`，调整目录或端口后启动。项目自带 HTTPS 代理模板、备份和恢复脚本。

[本地开发与测试](docs/local-development.md) · [架构与权限](docs/architecture.md) · [生产运行手册](docs/deployment.md) · [第三方声明](THIRD_PARTY_NOTICES.md)
