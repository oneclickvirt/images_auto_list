---
name: oneclickvirt-images-auto-list
description: "生成和校验 OneClickVirt 公开镜像种子目录。"
metadata:
  repository: oneclickvirt/images_auto_list
  integration-version: "1.0.0"
---

# images_auto_list

## 使用范围

生成和校验 OneClickVirt 公开镜像种子目录。

- 修改 images.txt 前核对 auto.sh 及其 Release 过滤逻辑，保留系统标签和架构区分，并运行现有过滤测试。
- Release 替换期间沿用该仓库上次发布的清单。禁止收录带 .ci-stage- 或 .ci-backup- 的临时链接。架构缺失时先检查公开下载地址和上游构建任务，再重新生成 images.txt。
- 生成目录会汇总 Linux 镜像 release、Android-x86 与 BlissOS 安装器 feed、ReDroid 与 docker-android runtime tag、iDroid GHCR tag，以及 macOS 安装器和 runtime 引用。动态来源失败时保留固定回退项；列出 URL 不代表宿主机具备运行条件。
- iDroid 需要兼容的原生 ARM64 Linux 宿主机、5.13 或更新内核、`seccomp=unconfined`、至少 8 GB 内存和 40 GB 磁盘，并需按上游流程初始化固件。部署前先核对这些条件。
- ReDroid 需要 binderfs。缺少 AArch32 EL0 的 ARM64 宿主请选择 _64only 版本。两个 16.0.0 标签还需要 /dev/ashmem 或支持 ASHMEM_GET_SIZE 的 memfd。Android Emulator 需要 KVM、8 个虚拟 CPU、12 GiB 内存和 16 GiB 磁盘。iDroid 标签若提示 idroid_display_unavailable，建议选择 v0.8 或更高版本。

## 安装和更新

```bash
curl -fL --retry 3 https://raw.githubusercontent.com/oneclickvirt/images_auto_list/main/scripts/install_agent.py -o install_agent.py
python3 install_agent.py --client codex
```

可将下载地址改为 `https://cnb.cool/oneclickvirt/images_auto_list/-/git/raw/main/scripts/install_agent.py`，并使用 `--source cnb` 从 CNB 的固定提交安装；此模式另需 Git。

用 `--client claude` 或 `--client openclaw` 选择其他客户端。重新下载并执行可更新；`--ref` 固定源码标签或提交。安装前校验全部 SHA-256，保留额外本地文件及已有客户端设置，`install.json` 记录来源提交。

此仓库发布 Skill，不安装 MCP 服务端；按原有脚本或开发接口操作。

## 对应源码与说明

- [`auto.sh`](https://github.com/oneclickvirt/images_auto_list/blob/main/auto.sh)

- [集成安装说明 / Integration guide](https://www.spiritlhl.net/guide/agent_integrations.html)

给出操作命令前核对这些源码文件及当前文档，保留现有版本固定、数据路径和宿主机标识。报告测试时区分真实程序执行、隔离测试及未验证的环境。
