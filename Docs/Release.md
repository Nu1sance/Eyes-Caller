# 正式发布

默认 `Scripts/build-app.sh release` 产生 ad-hoc 开发包。正式分发使用独立发布脚本，不覆盖正在运行的开发 App。

## 准备

- 有效的 Developer ID Application 证书及配套私钥，存于本机钥匙串。
- 已配置且有效的 `notarytool` 钥匙串 profile；可复用同团队其他 App 的公证认证。
- `swift`、`codesign`、`notarytool`、`stapler`、`hdiutil` 和 GitHub CLI。
- 在 `Support/Info.plist` 更新版本号和递增构建号，不覆盖已有 Release 或产物。
- 执行 `swift build`、`swift build -c release`。视觉验收由用户完成，脚本验证不代替实际 UI 验收。

## 构建、公证和打包

```bash
CODE_SIGN_IDENTITY='Developer ID Application: Your Name (TEAMID)' \
NOTARY_PROFILE='existing-profile-name' \
./Scripts/release-app.sh
```

脚本仅构建本机架构。v0.1.1 的分发架构为 arm64（Apple Silicon），最低 macOS 13；未声明 Intel 或所有系统版本上的实际验收通过。

产物位于 `dist/releases/<version>-<build>-<arch>/`。脚本拒绝覆盖现有目录，并执行：

1. Release 编译、Developer ID 签名，启用 Hardened Runtime 和安全时间戳。
2. 提交 App ZIP，确认公证结果为 Accepted，将票据附加到 App。
3. 验证 App 签名、票据及 Gatekeeper，再生成最终 ZIP。
4. 创建含 Applications 快捷方式的 DMG，签名、公证、附加票据并验证。
5. 生成最终 ZIP / DMG 的 SHA256SUMS.txt。

认证失败或公证拒绝时停止；查看目录内 submission JSON，使用 `xcrun notarytool log <id> --keychain-profile <profile>` 获取原因。中断后的提交可用 `notarytool info` / `wait` 查询，不应盲目重复提交。

## 发布与验证

提交源代码并将版本 tag 指向该提交；创建 GitHub Release，上传最终 ZIP、DMG 和 SHA256SUMS.txt。不要上传 submission.zip、凭据、私钥或本机日志。签名、公证后不得修改 App 内文件。

发布后从公开下载地址重新下载，对比 SHA-256，解压 ZIP 验证 `codesign --verify --deep --strict`、`xcrun stapler validate` 和 `spctl --assess --type execute`。DMG 内 App 应同样验证。

通知权限、后台提醒、昼夜主题和真实下载安装体验仍需运行验收。保持用户统计和偏好不变。当前不包含自动更新，升级时退出旧版并替换应用。
