#!/bin/bash
# step 3: pack it back into a bootable iso. the boot partition offsets are
# copied from the original iso (xorriso -report_el_torito as_mkisofs)
set -e
xorriso -as mkisofs \
  -r \
  -V 'Ubuntu-Server 26.04.1 LTS amd64' \
  --modification-date='2026082605031200' \
  --grub2-mbr --interval:local_fs:0s-15s:zero_mbrpt,zero_gpt:'/media/psf/isowork/ubuntu-26.04.1-live-server-amd64.iso' \
  --protective-msdos-label \
  -partition_cyl_align off \
  -partition_offset 16 \
  --mbr-force-bootable \
  -append_partition 2 28732ac11ff8d211ba4b00a0c93ec93b --interval:local_fs:5707520d-5717815d::'/media/psf/isowork/ubuntu-26.04.1-live-server-amd64.iso' \
  -appended_part_as_gpt \
  -iso_mbr_part_type a2a0d0ebe5b9334487c068b6b72699c7 \
  -c '/boot.catalog' \
  -b '/boot/grub/i386-pc/eltorito.img' \
  -no-emul-boot \
  -boot-load-size 4 \
  -boot-info-table \
  --grub2-boot-info \
  -eltorito-alt-boot \
  -e '--interval:appended_partition_2_start_1426880s_size_10296d:all::' \
  -no-emul-boot \
  -boot-load-size 10296 \
  -o /media/psf/isowork/frankenwii-autoinstall.iso \
  /root/iso-build
echo "REBUILD DONE"
