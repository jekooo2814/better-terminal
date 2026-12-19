# Publishing Better Terminal to npm (maintainers)

Users install with `npx better-terminal-cli`, so releases are published to npm as `better-terminal-cli`.

## 1. First publish (already done manually)

The first version (`1.2.1`) was published manually with `npm login`, `npm publish --access public` and one-time password/browser approval. npm only allows Trusted Publishing configuration for packages that already exist.

## 2. Enable automatic publishing (Trusted Publishing, one-time)

1. Open [npmjs.com/package/better-terminal-cli](https://www.npmjs.com/package/better-terminal-cli) → **Settings** → **Trusted Publisher** → **GitHub Actions**.
2. Fill in:
   - Organization or user: `jekooo2814`
   - Repository: `better-terminal`
   - Workflow filename: `release.yml`
   - Environment: (empty)
3. Optional: under **Publishing access**, choose *Require two-factor authentication and disallow tokens*.

No `NPM_TOKEN` GitHub secret is needed; `.github/workflows/release.yml` uses OIDC (`id-token: write`).

## 3. Release a new version

```powershell
cd C:\Users\Jeko\Documents\Proyectos\lain-terminal
npm version patch   # or minor / major; updates package.json and creates commit + vX.Y.Z tag
git push --follow-tags
```

Pushing the `vX.Y.Z` tag runs `.github/workflows/release.yml`:

- checks the tag matches `package.json` version
- runs `npm test`, CLI help smoke check and `npm pack --dry-run`
- publishes with `npm publish --provenance --access public`

You can also trigger the workflow manually from the GitHub **Actions** tab (`Release to npm` → *Run workflow*); the tag check is skipped for manual runs, so bump `package.json` first.

## 4. Staged releases

npm may hold a new version as a **staged release** (temporary `0.0.0-stage` placeholder) until it is approved from the maintainer account with the second factor. While staged, `npx` still installs the previous version. Check with:

```powershell
npm view better-terminal-cli dist-tags versions
```

After processing finishes, verify from a folder outside the repository:

```powershell
cd $env:USERPROFILE
npx better-terminal-cli@latest --version
```

## 5. Rename note

The npm name `better-terminal` was rejected (403, too similar to the existing `better_terminal` package), so the registry package is `better-terminal-cli`. The installed shell command remains `better-terminal`.
