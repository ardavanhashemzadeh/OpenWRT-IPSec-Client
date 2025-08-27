#!/bin/env ash
#/ardy/hash
#/usr/bin/vpn

function rdinit {
    rdvpn=/tmp/rdvpn
    mkdir -p $rdvpn
    for f in $rdvpn/*; do
        [ -f "$f" ] || continue
        export $(basename $f)="$(cat $f)"
    done
}

function up {
    rdinit
    original_routes=$(ip route | tee $rdvpn/original_routes)
    original_default_route=$(cat $rdvpn/original_routes | grep default | cut -d' ' -f2- | tee $rdvpn/original_default_route)
    lan_subnet=$(cat $rdvpn/original_routes | grep br-lan | cut -d ' ' -f1 | tee $rdvpn/lan_subnet)

    # start tunnel
    ipsec up meraki
    sleep 5
    /etc/init.d/xl2tpd restart
    sleep 10
    echo "c meraki" > /var/run/xl2tpd/l2tp-control
    sleep 5

    ppp_info=$(ip address | grep ppp | grep inet | tail -n1 | tee $rdvpn/ppp_info)
    ppp_ip=$(cat $rdvpn/ppp_info | awk '{print $2}' | tee $rdvpn/ppp_ip)
    ppp_iface=$(cat $rdvpn/ppp_info | awk '{print $7}' | tee $rdvpn/ppp_iface)
    tunnel_info=$(ipsec statusall | grep l2f | tail -n1 | tee $rdvpn/tunnel_info)
    l2_server=$(echo "$tunnel_info" | awk '{print $4}' | cut -d'/' -f1 | tee $rdvpn/l2_server)

    ip route add $l2_server $original_default_route
    ip route del default
    ip route add default dev $ppp_iface
}

function down {
    rdinit
    if [ -n "$original_default_route" ]; then
        ip route del default
        ip route add default $original_default_route
    fi
}

$@
