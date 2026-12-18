# To do

- [ ] Upload the package to the AUR for the first time: push `aur/PKGBUILD` and `aur/.SRCINFO` to
      `ssh://aur@aur.archlinux.org/iana.git`. The name `iana` was free on 18 December 2026. It needs an AUR
      account with your SSH key added, and the key loaded in your terminal.
- [ ] Then let the daily Action publish updates: make a key with no passphrase, used only for this
      (`ssh-keygen -t ed25519 -N '' -f ~/.ssh/aur_iana`). Add its public half to the AUR account and
      store the private half with `gh secret set AUR_SSH_KEY -R liam-e/iana < ~/.ssh/aur_iana`.
