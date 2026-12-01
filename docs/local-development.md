# 本地开发与验收

本项目在 WSL2 Ubuntu 24.04 中运行。需要 Bash、Docker Compose v2+、Python 3.12+、flock、GNU tar、OpenSSL 和 curl。可使用 WSL 内的 Docker Engine，或启用该发行版 WSL 集成的 Docker Desktop Linux 容器引擎。先运行 `docker version` 和 `docker compose version` 检查连接。

仓库可以放在 E 盘，数据库和密码推荐放在 WSL 的 Linux 文件系统，使用当前 Linux 用户运行脚本。仓库路径可以包含空格。`.env` 使用 Shell 变量赋值语法，由本机管理员管理。

```bash
bash scripts/start.sh
bash tests/run.sh
bash scripts/stop.sh
```

验收脚本启动独立 Compose 项目，创建临时数据和账号，验证匿名读取、登录、多层目录、Unicode 文件名、PDF 下载、权限拒绝、上传大小限制、16 MiB 上传和四路并发下载。重建后验证文件与分享地址，再生成备份，恢复到空目录并测试删除操作。HTTPS 测试使用临时证书和本机空闲端口。结束时移除测试容器和数据。TLS 测试使用 Linux Docker Engine 的 host 网络；Docker Desktop 需开启 host networking 才能运行此项。

浏览器验收可在无痕窗口打开主页，进入多层目录、打开文本或 PDF 预览并复制地址，再用独立窗口从 `/admin` 登录。管理员可在目标目录多选上传。在公开窗口刷新应可见新增文件，删除后旧链接不再提供文件。

启停脚本在当前账户下自动设置容器 UID/GID。启动失败时用 `docker logs piesfiles-init-1` 或 `docker logs piesfiles-quantum-1` 查看原因。端口冲突可在 `.env` 修改 `PIES_PORT`。如曾更改管理员密码，请参照运行手册同步本地密码文件。

## v1.0 本机验收记录

在 Windows 访问 WSL2 Ubuntu 24.04 的 Docker Engine 29.10.1、Compose 5.8.0 实例，已运行上述自动化验收。在 Windows Chrome 的独立管理员和匿名浏览器会话中，还验证了多文件上传后立即可见、多层目录导航、中文文本预览及 PDF 查看器。PDF 预览接口返回的字节与仓库中的单页 PDF 样本一致。TLS 验证使用本机临时证书。
