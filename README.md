# 外出记录 · iOS 侧载 App

每天定时提醒填写上午/下午去向，月初一键导出与 `2026年11月工作统计(周).xlsx` 同格式的 Excel。
数据全部存在手机本地，不上传任何服务器。

## 功能

- 上午、下午分开记录：公司 / 外出客户；每条独立选择销售名称、售前/售后。
- 可选"晚上"记录。
- 销售名称可增删改（预置：侯彦廷、韩坦、郑晶宇、刘川、邢剑舞）。
- 客户名称自动记忆，输入时可从历史挑选。
- 自定义每日提醒时间（可加多条），另有每月 1 号 9:00 导出提醒。
- 一键导出 `.xlsx`：无表头、A 列日期、B 列内容、C 列销售、D 列售前/售后。
  - 不在公司的记录自动红色字体。
  - 半天公司半天外出 → 一行 `上午：公司  下午：客户`。
  - 上午下午不同客户 → 两行，日期列合并。
  - 晚上外出 → 追加一行，日期列合并。
- 数据备份 JSON 导出。

## 出 IPA（最快：Codemagic，免费 500 分钟/月）

> ⚠️ 不要点 "Sign in with GitLab"：Codemagic 的 GitLab OAuth 跳的是国际版 gitlab.com，
> 连不上极狐 jihulab.com（会报"无效登录信息"）。账号本身没问题，是接口跳错了。
> 正确做法是用**邮箱注册 Codemagic** + **HTTPS/SSH 填仓库 URL**，全程不需要 GitLab 授权。

1. 打开 https://codemagic.io ，用**邮箱注册/登录**（邮箱验证码）。
2. **Add application** → 选 **HTTPS/SSH**（不是 GitLab）。
3. Repository URL 填：
   ```
   https://jihulab.com/zhouyiming0713/worklog-ios.git
   ```
   选 **Public repository**，项目类型选 iOS / 其他。
4. 分支 `main`，配置文件 `codemagic.yaml`（仓库根目录已有）。
5. 点 **Start new build**，等约 5 分钟。
6. 构建完成后下载 **WorkLog-unsigned.ipa**（如需要，SHA256SUMS.txt 校验）。
7. 用全能签签名安装。

> 极狐 GitLab 自身没有 macOS Runner，`.gitlab-ci.yml` 保留备用，但当前账号跑不起来。

## 出 IPA（极狐 GitLab 云端编译，需 macOS Runner）

1. 进入项目 → 构建 → 流水线，等待 `build_unsigned_ipa` 成功。
2. 在该作业页面右侧"作业工件"下载 `WorkLog-unsigned-IPA` 压缩包。
3. 解压得到 `WorkLog-unsigned.ipa` 和校验文件。

本地 Mac 编译（可选）：

```bash
sh scripts/build_local.sh
```

## 签名与安装（全能签）

1. 把 IPA 传到全能签签名（用自有 Apple ID）。
2. 手机装完后：设置 → 通用 → VPN 与设备管理 → 信任证书。
3. iOS 16+：设置 → 隐私与安全性 → 开发者模式 → 开启并重启。
4. 首次打开会请求通知权限，点"允许"。

> 免费 Apple ID 签名有效期通常 7 天，到期后重新签名并覆盖安装，数据不会丢。

## 工程说明

- `project.yml`：XcodeGen 描述，避免手写 xcodeproj。
- `XLSXWriter.swift`：纯 Swift 生成 OOXML（含 ZIP/CRC32），无第三方依赖。
- `Store.swift`：数据持久化到 Documents/worklog.json。
- `NotificationManager.swift`：本地通知调度。
- `tools/check_ios.py`：无 Mac 环境下的静态校验。

Bundle ID：`com.yanxu.worklog`，最低 iOS 16.0。
