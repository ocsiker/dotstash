#!/bin/sh
interface=$1
action=$2
if [ "$interface" = "eth0" ] && [ "$action" = "up" ]; then
    /usr/sbin/ethtool -s eth0 wol g
fi
