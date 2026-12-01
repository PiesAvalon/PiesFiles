# 生产运行手册

以下为将来在 Ubuntu ECS 上运行的步骤。使用独立的 Compose 项目、域名和 Nginx 虚拟主机。准备好 Docker、Compose v2+、Python 3.12+ 与 DNS A/AAAA 记录，确认域名指向该主机，并通过现有证书管理流程申请及自动续期证书。

1. 克隆仓库并检出已测试的提交。将 `.env.example` 复制为 `.env`，设置 `PIES_ROOT=/srv/piesfiles` 和本地端口。以运行服务的账户创建该目录，权限设为 0700。如已有独立文件盘，可挂载至 `/srv/piesfiles/files`；现有 `/srv/files` 可用 bind mount 映射至此目录，并配置开机挂载。
2. 执行 `bash scripts/deploy.sh`。在主机浏览器或 SSH 隧道中确认本地公开目录和管理登录正常。
3. 为该站点单独复制 `nginx/files.conf.example`，替换域名、证书路径和后端端口。将文件放到主机 Nginx 的 http 配置包含目录。运行 `sudo nginx -t` 成功后 reload。生产入口使用 HTTPS；安全组仅开放所需的 80/443，SSH 限制到管理来源。
4. 在外部浏览器用真实域名检查证书、HTTPS 跳转、匿名下载和管理员上传。按机器容量评估磁盘余量、带宽、索引内存和多人并发。个人网站需要入口时，在导航栏添加指向文件服务域名的 Files 链接。

## 一致性备份与恢复

备份前确保本机没有其他程序写共享目录。备份脚本短暂停止 Quantum，归档 files、state 和 admin-password，然后恢复原来的运行状态。备份包含密钥与文件内容，应限制权限、加密后保存到异机。仅使用来自受信任来源的本项目归档。

```bash
mkdir -p /path/to/private-backups
bash scripts/backup.sh /path/to/private-backups/pies-2026-12-02.tar.gz
```

恢复到空的 Linux 数据目录，避免覆盖旧数据。若仓库存在 `.env`，请在其中指定新的 `PIES_ROOT`，或按下列方式显式跳过本地覆盖。先停止原实例，保留旧数据以便回退。恢复后验证分享地址、文件校验和与管理登录，再切换流量。

```bash
bash scripts/stop.sh
export PIES_SKIP_ENV=1 PIES_ROOT=/srv/piesfiles-restored
bash scripts/restore.sh /path/to/private-backups/pies-2026-12-02.tar.gz
bash scripts/start.sh
```

## 密码和更新

`admin-password` 是管理员密码的配置来源。轮换时，先停止项目，将权限 0600 的该文件改为新的单行随机强密码，再启动项目。Quantum 会在启动时从密钥文件重设管理员密码。在本地终端或密码管理器中操作。

更新前备份；在测试分支修改 Compose 中的版本与摘要，运行 `bash tests/run.sh`。如需回退，选用原提交并将升级前的备份恢复到空目录。不要对已迁移的数据库直接运行旧版本。
