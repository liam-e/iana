# To do

- [ ] Upload the package to the AUR for the first time. Blocked: AUR account registration was paused on
      18 December 2026 (watch aur-general or the Arch news feed). Then:
      1. Register, and add `~/.ssh/id_ed25519.pub` under My Account → SSH Public Key.
      2. ~~Add a `Host aur.archlinux.org` entry to `~/.ssh/config` with `User aur`,
         `IdentityFile ~/.ssh/id_ed25519` and `IdentitiesOnly yes`.~~ Done 18 December 2026.
      3. Push the *current* `aur/PKGBUILD` and `aur/.SRCINFO` (the Action will have tagged newer releases
         since `20261217-1`) to `ssh://aur@aur.archlinux.org/iana.git`. The name `iana` was free on
         18 December 2026; check again first.
      4. Change the README's install section to `yay -S iana`.
- [ ] Then let the daily Action publish updates: make a key with no passphrase, used only for this
      (`ssh-keygen -t ed25519 -N '' -f ~/.ssh/aur_iana`). Add its public half to the AUR account and
      store the private half with `gh secret set AUR_SSH_KEY -R liam-e/iana < ~/.ssh/aur_iana`.
