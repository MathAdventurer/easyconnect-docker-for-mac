# 发布到 GitHub

源码包特意不包含 `.git` 目录、GitHub 远端地址、凭据、VPN 配置和用户运行状态。

## 1. 发布前检查

```bash
make test
grep -RniIE --exclude-dir=.git --exclude-dir=dist \
  'password|token|cookie|private[._ -]?key' . || true
```

第二条命令只是辅助检查。安全文档中本来就会出现“password”等词，请人工审阅，
不要为了消除匹配而删除安全提示。

首次提交前，可以按需要修改 `LICENSE` 中的版权人。

## 2. 初始化本地 Git 历史

```bash
git init -b main
git add .
git status
git commit -m "Initial release: easyconnect-docker-for-mac v0.1.0"
```

## 3. 使用 GitHub CLI 创建并推送

首次使用时先认证：

```bash
gh auth login
```

在当前目录直接创建公开仓库并推送：

```bash
gh repo create easyconnect-docker-for-mac \
  --public \
  --source=. \
  --remote=origin \
  --push \
  --description "Run EasyConnect in Docker on macOS with loopback proxies and selective Clash Party routing"
```

## 4. 网页创建仓库的替代方式

在 GitHub 网页新建一个空仓库，不要额外初始化 README、License 或 `.gitignore`，
然后执行：

```bash
git remote add origin git@github.com:<OWNER>/easyconnect-docker-for-mac.git
git push -u origin main
```

## 5. 创建首个版本标签和 Release

```bash
git tag -a v0.1.0 -m "easyconnect-docker-for-mac v0.1.0"
git push origin v0.1.0
```

使用 GitHub CLI 附带压缩包发布：

```bash
make package
gh release create v0.1.0 \
  dist/easyconnect-docker-for-mac-v0.1.0.zip \
  dist/easyconnect-docker-for-mac-v0.1.0.tar.gz \
  --title "v0.1.0" \
  --notes-file CHANGELOG.md
```

发布前再次确认仓库中没有 `.easyconnect-docker-for-mac` 运行目录、真实组织路由、
日志、截图、密码、Cookie、Token 或 SSH 私钥。
