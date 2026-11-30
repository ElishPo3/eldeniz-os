# 01 - Windows side: dual-boot preparation

Target: ASUS ROG Zephyrus G16 (Core Ultra 9 285H, RTX 5070 Laptop), Windows 11.
Do every step on Windows, in order, before you boot the eldeniz-os installer (`eldeniz-os.iso`,
built by GitHub Actions, see [03-bluebuild-iso-guide.md](03-bluebuild-iso-guide.md)).
For the Zephyrus, use the **eldeniz-os-zephyrus** ISO (NVIDIA + asusctl). The plain **eldeniz-os** ISO is for a VM or a test laptop.
Nothing here deletes Windows. The only disk change is shrinking `C:` with Windows' own tool.

> Rule of this repo: no script ever resizes, formats, or writes to a Windows partition.
> Disk shrinking happens here, by you, in Disk Management. Nowhere else.

---

## 1. Back up your data

- [ ] Copy everything you cannot lose (Documents, Desktop, Pictures, project folders, browser bookmarks, license keys) to an external drive or cloud storage.
- [ ] Open a few backed-up files from the backup location to confirm the copy works.
- [ ] Optional but recommended: create a Windows recovery drive (Start, type `Create a recovery drive`). Use a separate USB stick from the eldeniz-os one.

---

## 2. BitLocker / Device Encryption

Changing boot settings (new boot entry, Secure Boot keys, BIOS changes) can make Windows ask for the
BitLocker recovery key on the next boot. Without the key, the data on `C:` is unreadable. Get the key first.

- [ ] Open **Terminal (Admin)** and check the status:

  ```powershell
  manage-bde -status
  ```

  Look at `Conversion Status` and `Protection Status` for `C:`.
  `Protection On` or `Fully Encrypted` means BitLocker / Device Encryption is active.

- [ ] Save the recovery key **off this laptop**. Use at least one of these:
  - Microsoft account: sign in at <https://aka.ms/myrecoverykey> on another device and confirm the key for this PC is listed (match the Key ID).
  - Show it and write it down / photograph it with your phone:

    ```powershell
    manage-bde -protectors -get C:
    ```

    The 48-digit `Numerical Password` is the recovery key.
  - Settings > Privacy & security > Device encryption (or Control Panel > BitLocker Drive Encryption) > **Back up your recovery key** > save to a file on a USB drive or print it.
- [ ] Confirm the saved Key ID matches the one shown by `manage-bde -protectors -get C:`.

### Optional: suspend BitLocker for the install window

Suspending keeps the disk encrypted but lets the next boots pass without the key prompt.

- [ ] Suspend until you resume it manually (`-RebootCount 0` = no automatic resume):

  ```powershell
  manage-bde -protectors -disable C: -RebootCount 0
  ```

- [ ] After eldeniz-os is installed and Windows boots fine from GRUB, **resume** protection (Terminal Admin, in Windows):

  ```powershell
  manage-bde -protectors -enable C:
  ```

  Check with `manage-bde -status` that `Protection Status` is `Protection On` again.

Do not decrypt the drive. Suspend is enough, and only if you want it.

---

## 3. Disable Fast Startup

Fast Startup does not fully shut Windows down. It leaves the NTFS partition in a hibernated state.
Linux then sees the disk as "in use", mounts it read-only or refuses it, and writing to it risks corruption.
Disabling hibernation also frees disk space for the shrink step.

- [ ] Terminal (Admin):

  ```powershell
  powercfg /h off
  ```

  This turns off hibernation and Fast Startup together.

  Alternative (keeps hibernation, only stops Fast Startup): Control Panel > Hardware and Sound >
  Power Options > **Choose what the power buttons do** > **Change settings that are currently unavailable** >
  untick **Turn on fast startup** > Save changes.
- [ ] From now on, use **Shut down** or **Restart**, never **Hibernate**, before switching to eldeniz-os.

---

## 4. Shrink C: by 100 GB

- [ ] Press `Win + X` > **Disk Management**.
- [ ] Right-click the `C:` partition > **Shrink Volume...**
- [ ] In "Enter the amount of space to shrink in MB" type: `102400`
- [ ] Click **Shrink**.
- [ ] Result: a 100 GB block labelled **Unallocated** next to `C:`.
- [ ] **Leave it unallocated.** Do not create a new volume. Do not format it. The eldeniz-os installer uses it.
- [ ] Do not touch the other partitions (EFI System, Recovery, OEM/ASUS partitions, MSR).

### If Windows cannot shrink by 100 GB

Windows can only shrink up to the first unmovable file. Safe fixes, try in order, re-try the shrink after each:

- [ ] Hibernation off (step 3, `powercfg /h off`) removes `hiberfil.sys`.
- [ ] Temporarily disable the page file: System > About > Advanced system settings > Performance Settings >
      Advanced > Virtual memory > Change > untick automatic > **No paging file** > Set > reboot. Shrink.
      Then set it back to **Automatically manage paging file size** and reboot.
- [ ] Temporarily turn off System Restore: System Properties > System Protection > `C:` > Configure >
      **Disable system protection** (deletes restore points). Shrink. Then turn it back on.
- [ ] Run Disk Cleanup (`cleanmgr`) > **Clean up system files**.

Do **not** use third-party partition tools. If 100 GB is still not possible, shrink as much as Windows allows
(at least ~50 GB is workable) and note the size.

---

## 5. Check the EFI System Partition

- [ ] In Disk Management, find **EFI System Partition** (usually 100-260 MB at the start of the disk). Note its size.
- [ ] ASUS often ships 260 MB. That is fine to reuse: Fedora adds its own `EFI\fedora` folder next to `EFI\Microsoft`.
- [ ] **Never format the EFI partition**, in Windows or in the eldeniz-os installer. Formatting it deletes the Windows boot loader.

---

## 6. Create the eldeniz-os USB

USB stick of 16 GB or more (the ISO holds the whole image). **It will be completely erased.**

- [ ] Download the ISO artifact from your GitHub Actions run (`eldeniz-os-zephyrus-iso.zip` for the laptop),
      as described in [03-bluebuild-iso-guide.md](03-bluebuild-iso-guide.md).
- [ ] Check the download: the run's Artifacts list shows a SHA256 digest for each zip. Compare it in PowerShell:

  ```powershell
  Get-FileHash .\eldeniz-os-zephyrus-iso.zip -Algorithm SHA256
  ```

  They must match exactly. If not, download again.
- [ ] Unzip it. Inside, `bootiso\install.iso` is the installer. Rename it to `eldeniz-os.iso`.
- [ ] Write the USB, choose one:
  - **Fedora Media Writer** (recommended): "Select .iso file", pick `eldeniz-os.iso`, select the USB stick, Write.
  - **Rufus**: select the ISO; when asked, choose **Write in DD Image mode** (not ISO mode).

---

## 7. Armoury Crate: GPU mode

- [ ] Open Armoury Crate > GPU mode (or "MUX switch").
- [ ] Set **Standard / Optimus (Hybrid)**. Do not leave it on "Ultimate" (dGPU-only / MUX) for the install.
      Hybrid uses the Intel iGPU for the panel, which works out of the box before the NVIDIA driver is installed.
- [ ] Reboot once so the setting applies.

---

## 8. BIOS / UEFI settings

Key names are typical for ASUS ROG; **verify on your model**:
`F2` (hold while powering on) = BIOS setup, `ESC` or `F8` = one-time boot menu.

- [ ] Boot mode stays **UEFI** (do not enable CSM / Legacy).
- [ ] **Secure Boot can stay ON.** Fedora's boot chain is signed. The NVIDIA kernel module in the image is
      signed with the Universal Blue key; you enroll that key once after install (step 9).
- [ ] Do not change anything else (boot order, SATA/VMD mode, TPM, etc.).
      Changing storage mode (VMD/RAID vs AHCI) can make Windows unbootable.
- [ ] Do not delete any boot entries.

---

## 9. Install eldeniz-os

- [ ] Shut down Windows (Shut down, not Hibernate).
- [ ] Plug in the USB, power on, press `ESC` / `F8` (verify on your model) and pick the **UEFI: <USB name>** entry.
- [ ] Choose the install entry in the boot menu. The installer (Anaconda) starts directly; there is no live desktop.
- [ ] At **Installation Destination**, choose the option that uses **free space only**, or custom/manual
      partitioning that only uses the 100 GB **Unallocated** space.
      The eldeniz-os ISO never partitions on its own: it always stops at this screen.
- [ ] **Never** choose "Reclaim space", "Erase disk", "Use entire disk", or "Replace Windows".
- [ ] If using custom partitioning: reuse the existing EFI partition mounted at `/boot/efi` **without formatting**
      (the "reformat" box must be unticked). Create new partitions only inside the free space.
- [ ] Before you click the final install button, read the summary: no Windows partition may be listed as
      deleted, resized, or formatted. If one is, go back.

### After the first eldeniz-os boot

- [ ] GNOME first-boot setup creates your user account.
- [ ] Boot Windows once to confirm it starts: from the GRUB menu if it lists **Windows Boot Manager**, otherwise
      from the firmware boot menu (`ESC` / `F8`). (If GRUB hides its menu, hold `Shift` or press `Esc` during boot.)
- [ ] If you suspended BitLocker, resume it now from Windows (`manage-bde -protectors -enable C:`).
- [ ] Zephyrus ISO only: the installer puts the plain eldeniz-os image on disk (still on the Intel GPU).
      Connect to the internet, then switch to the Zephyrus image (NVIDIA, asusctl) once:
      `sudo bootc upgrade` and reboot. `bootc status` must then show `eldeniz-os-zephyrus`.
- [ ] Zephyrus image, Secure Boot on: enroll the Universal Blue signing key so the NVIDIA module loads.
      In a terminal run `ujust enroll-secure-boot-key`, reboot, and in the blue MOK screen choose Enroll MOK.
      The password is `universalblue` (Universal Blue's documented default; verify in the command's output).
- [ ] Check: `nvidia-smi` shows the RTX 5070, `supergfxctl -g` shows the GPU mode, `asusctl --help` works.

---

## 10. Rollback / if something goes wrong

### Windows asks for the BitLocker recovery key

- Enter the 48-digit key you saved in step 2 (look it up at <https://aka.ms/myrecoverykey> from your phone).
- Windows boots normally afterwards. Run `manage-bde -status` and make sure protection is on.
- If it asks on every boot: in Windows, suspend and resume once
  (`manage-bde -protectors -disable C:` then reboot, then `manage-bde -protectors -enable C:`).
  This re-seals the key to the new boot configuration.

### GRUB menu missing, laptop boots straight into Windows

- Press `ESC` / `F8` at power-on and pick **Fedora** from the boot menu. If it is listed, eldeniz-os is fine;
  only the default order changed (Windows updates sometimes do this).
- To make Fedora the default: BIOS (`F2`) > Boot > Boot Option Priorities > move **Fedora** first.
  Do not delete the Windows Boot Manager entry.

### GRUB shows but Windows entry is missing

- Boot Windows from the firmware boot menu (`ESC` / `F8` > **Windows Boot Manager**). This always works and is
  the supported way on eldeniz-os.
- Do **not** run `grub2-mkconfig` on eldeniz-os: it is an atomic (bootc/ostree) system and manages its own
  boot entries. A GRUB entry for Windows is a later, separate task.

### Installer failed or you want to undo

- Windows is untouched as long as you only used the free space. Boot Windows from the firmware boot menu.
- In Disk Management you can delete only the new Linux partitions (they show no drive letter, inside the former
  100 GB) and extend `C:` back. Never delete the EFI, Recovery, or OEM partitions.
- The `EFI\fedora` folder left on the EFI partition is harmless.
