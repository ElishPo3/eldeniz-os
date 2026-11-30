# 03 - Build eldeniz-os on GitHub and download the ISO

GitHub Actions builds two images and, when you ask, two installer ISOs:

| Image | ISO artifact | For |
|-------|--------------|-----|
| `ghcr.io/<you>/eldeniz-os` | `eldeniz-os-iso` | VM / spare laptop |
| `ghcr.io/<you>/eldeniz-os-zephyrus` | `eldeniz-os-zephyrus-iso` | ROG Zephyrus G16 |

## 1. One-time setup

1. Create an empty **public** GitHub repository, e.g. `eldeniz-os`. (Public: free Actions minutes and
   free storage for the large ISO artifacts.)
2. Create the image signing key. On any machine with `cosign` installed (or in a Linux VM / WSL):

   ```bash
   COSIGN_PASSWORD="" cosign generate-key-pair
   ```

   This writes `cosign.key` (private) and `cosign.pub` (public). Leave the password empty: BlueBuild
   signs without a prompt.
3. Put the **private** key in GitHub: repo > Settings > Secrets and variables > Actions > New repository
   secret. Name `SIGNING_SECRET`, value = the full contents of `cosign.key`.
4. Copy `cosign.pub` into the repo root. **Never commit `cosign.key`.** Delete it after step 3, or keep it
   only in a password manager.

## 2. Push

From this folder:

```powershell
git init -b main
```
```powershell
git add .
```
```powershell
git commit -m "eldeniz-os: BlueBuild images and ISO workflow"
```
```powershell
git remote add origin https://github.com/<you>/eldeniz-os.git
```
```powershell
git push -u origin main
```

The push starts the **bluebuild** workflow (Actions tab). It builds both images and pushes them to GHCR.
It also runs every day at 06:00 UTC to pick up base-image updates. First build: about 20-40 minutes.

## 3. Make the images public

bootc-image-builder pulls the image without logging in, so the packages must be public:
your GitHub profile > Packages > `eldeniz-os` > Package settings > Change visibility > Public.
Repeat for `eldeniz-os-zephyrus`. (Needed once, after the first successful build.)

## 4. Build the ISO

1. Actions > **bluebuild** > **Run workflow** > branch `main`, keep **Also build the installer ISOs** ticked > Run.
2. The run rebuilds both images, then the two **ISO** jobs start. They take about 30-60 minutes.
3. Open the finished run. Under **Artifacts**, download `eldeniz-os-iso` (VM) or `eldeniz-os-zephyrus-iso`
   (laptop). Artifacts are kept 7 days; run the workflow again for a fresh one.
4. Unzip. The installer is `bootiso/install.iso`. Rename it to `eldeniz-os.iso`.
   Check the zip's SHA256 against the digest GitHub shows next to the artifact (docs/01, step 6).

## 5. Test in a VM first

- VirtualBox / VMware / Hyper-V / GNOME Boxes: new VM, UEFI firmware on, 4+ CPUs, 8 GB RAM, 64 GB disk,
  boot `eldeniz-os.iso`. Use the plain **eldeniz-os** ISO: a VM has no NVIDIA GPU.
- Install to the empty virtual disk. Check: a clean macOS-style desktop with the everyday dock (Files, Brave,
  Telegram, Spotify, ONLYOFFICE, VLC, Resources, Terminal) and nothing else running. Flatpaks appear after
  the first login (they install in the background; a notification says when). TradingView, Discord and
  Andra Markets are in the app grid; Andra Markets opens in its own window.
- Then the real laptop: follow [01-windows-dualboot-prep.md](01-windows-dualboot-prep.md) with the
  **eldeniz-os-zephyrus** ISO.

## Updating an installed system

Installed systems follow `ghcr.io/<you>/eldeniz-os-zephyrus:latest`. Push a change, wait for the build,
then on the laptop:

```bash
sudo bootc upgrade && systemctl reboot
```

Bad update? Pick the previous entry in the boot menu, or run `sudo bootc rollback`.

## If a build fails

- **signing / cosign error:** `SIGNING_SECRET` missing or `cosign.pub` not in the repo root.
- **install-whitesur.sh: expected ... after install:** WhiteSur changed its output names. The log lists the
  installed theme folders; update the names in the script and in `zz1-eldeniz.gschema.override`.
- **gschema-overrides error:** a key in the override does not exist in the installed schema version.
- **ISO job cannot pull the image:** the GHCR package is still private (step 3).
