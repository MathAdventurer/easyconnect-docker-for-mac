# Publishing this repository on GitHub

The source archive intentionally contains no `.git` directory, GitHub remote,
credentials, VPN configuration, or generated user state.

## 1. Review before publishing

```bash
make test
grep -RniIE --exclude-dir=.git --exclude-dir=dist \
  'password|token|cookie|private[._ -]?key' . || true
```

The second command is only a review aid; words such as “password” legitimately
appear in security documentation. Inspect every match rather than deleting the
security guidance.

You may update the copyright holder in `LICENSE` before the first commit.

## 2. Create the local Git history

```bash
git init -b main
git add .
git status
git commit -m "Initial release: easyconnect-docker-for-mac v0.1.0"
```

## 3. Create and push with GitHub CLI

Authenticate once:

```bash
gh auth login
```

Create a public repository from the current directory and push it:

```bash
gh repo create easyconnect-docker-for-mac \
  --public \
  --source=. \
  --remote=origin \
  --push \
  --description "Run EasyConnect in Docker on macOS with loopback proxies and selective Clash Party routing"
```

## 4. Alternative: create the repository in the browser

Create an empty repository without initializing a README, license, or
`.gitignore`, then run:

```bash
git remote add origin git@github.com:<OWNER>/easyconnect-docker-for-mac.git
git push -u origin main
```

## 5. Tag the first release

```bash
git tag -a v0.1.0 -m "easyconnect-docker-for-mac v0.1.0"
git push origin v0.1.0
```

With GitHub CLI, create a release and attach source packages:

```bash
make package
gh release create v0.1.0 \
  dist/easyconnect-docker-for-mac-v0.1.0.zip \
  dist/easyconnect-docker-for-mac-v0.1.0.tar.gz \
  --title "v0.1.0" \
  --notes-file CHANGELOG.md
```

Before publishing, confirm that the tree contains no `.easyconnect-docker-for-mac`
state directory, organization route file, logs, screenshots, or credentials.
