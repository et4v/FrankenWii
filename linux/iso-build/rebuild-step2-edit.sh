#!/bin/bash
# step 2: add "autoinstall" to the installer kernel line so it skips the
# "are you sure" screen and runs with no keyboard
set -e
chmod -R u+w /root/iso-build
sed -i 's#linux  /casper/vmlinuz  --- #linux  /casper/vmlinuz  autoinstall --- #' /root/iso-build/boot/grub/grub.cfg
cat /root/iso-build/boot/grub/grub.cfg
