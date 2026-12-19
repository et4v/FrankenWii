# Autoinstall

Cloud-init autoinstall config for Ubuntu Server so the NUC can install with
little or no keyboard: hostname, admin account, key-only SSH, and the disk
all get answered ahead of time.

## Using it

1. Copy `user-data.example` to `user-data` and fill in the password hash
   (`openssl passwd -6`) and your SSH public key. `user-data` is gitignored.
2. Format a second USB stick as FAT32, labeled exactly `CIDATA`, and put
   `user-data` and `meta-data` (empty, but it has to exist) on it.
3. Plug in the Ubuntu installer USB and the `CIDATA` USB, then power on.

The installer still stops at a "this will wipe the disk" confirmation. Either
SSH into the live installer (it shows the login on screen) and type `confirm`,
or use [`../iso-build/`](../iso-build/) to bake `autoinstall` into the
installer's kernel line so that screen never shows up.

When it's done:

```
ssh frankenwii-admin@<nuc-ip>
```
