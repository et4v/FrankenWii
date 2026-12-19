#!/bin/bash
# run on the NUC from a usb stick: sudo bash /mnt/fix-net.sh
#
# the NUC gets online through my mac's internet sharing over a usb ethernet
# adapter. since the autoinstall never ran, netplan had no config for eno1 and
# it never asked for an address, so no ssh and no apt. this turns on DHCP for
# it. it runs off a usb stick because with no network yet that was the only
# way to get it onto the box.
set -e
printf 'network:\n  version: 2\n  ethernets:\n    eno1:\n      dhcp4: true\n' > /etc/netplan/99-net.yaml
# netplan complains if its config is readable by everyone
chmod 600 /etc/netplan/99-net.yaml
netplan apply
# give DHCP a few seconds before checking
sleep 6
ip -4 -br a show eno1
ping -c2 archive.ubuntu.com || echo "no internet yet"
