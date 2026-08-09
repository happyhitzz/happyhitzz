#!/bin/bash

# OVH VPS Kernel Hardening Script for Maximum DDoS Protection
# This script applies aggressive sysctl network tuning designed to work 
# alongside OVH's VAC (Anti-DDoS) infrastructure.

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
NC='\033[0m' # No Color

echo -e "${BLUE}======================================================${NC}"
echo -e "${BLUE}  OVH VPS Kernel Hardening for DDoS Protection        ${NC}"
echo -e "${BLUE}======================================================${NC}"

# Check for root
if [[ "$(id -u)" -ne 0 ]]; then
    echo -e "${RED}This script must be run as root.${NC}" >&2
    exit 1
fi

SYSCTL_CONF="/etc/sysctl.d/99-ovh-anti-ddos.conf"

echo -e "${YELLOW}Applying anti-DDoS kernel parameters to ${SYSCTL_CONF}...${NC}"

cat <<EOF > $SYSCTL_CONF
# =================================================================
# OVH Anti-DDoS Kernel Settings
# Designed for high-traffic environments and DDoS mitigation
# =================================================================

# --- SYN Flood Protection ---
# Enable SYN cookies to protect against SYN floods
net.ipv4.tcp_syncookies = 1
# Increase the maximum queue length of pending connections (SYN backlog)
net.ipv4.tcp_max_syn_backlog = 65535
# How many times to retry SYN-ACKs (lower is better for DDoS)
net.ipv4.tcp_synack_retries = 2
net.ipv4.tcp_syn_retries = 2

# --- TCP Connection Management ---
# Reduce time to hold sockets in TIME_WAIT state (default is 60s)
net.ipv4.tcp_fin_timeout = 10
# Allow reuse of TIME_WAIT sockets for new connections
net.ipv4.tcp_tw_reuse = 1
# Maximum number of sockets in TIME_WAIT state
net.ipv4.tcp_max_tw_buckets = 2000000
# Reduce Keepalive time to drop dead connections faster
net.ipv4.tcp_keepalive_time = 300
net.ipv4.tcp_keepalive_probes = 5
net.ipv4.tcp_keepalive_intvl = 15

# --- Spoofing & Source Routing Protection ---
# Enable strict Reverse Path Filtering (protects against IP spoofing)
net.ipv4.conf.all.rp_filter = 1
net.ipv4.conf.default.rp_filter = 1
# Ignore ICMP redirects (prevents routing table manipulation)
net.ipv4.conf.all.accept_redirects = 0
net.ipv4.conf.default.accept_redirects = 0
net.ipv4.conf.all.secure_redirects = 0
net.ipv4.conf.default.secure_redirects = 0
# Do not send ICMP redirects
net.ipv4.conf.all.send_redirects = 0
net.ipv4.conf.default.send_redirects = 0
# Disable Source Routing
net.ipv4.conf.all.accept_source_route = 0
net.ipv4.conf.default.accept_source_route = 0

# --- ICMP (Ping) Restrictions ---
# Ignore ICMP echo requests to broadcast/multicast addresses (Smurf attacks)
net.ipv4.icmp_echo_ignore_broadcasts = 1
# Ignore bogus ICMP error responses
net.ipv4.icmp_ignore_bogus_error_responses = 1

# --- Network Stack & Buffer Optimization ---
# Increase the maximum receive socket buffer size
net.core.rmem_max = 67108864
# Increase the maximum send socket buffer size
net.core.wmem_max = 67108864
# Increase the default receive socket buffer size
net.core.rmem_default = 31457280
# Increase the default send socket buffer size
net.core.wmem_default = 31457280
# Increase the maximum number of incoming packets in the queue
net.core.netdev_max_backlog = 262144
# Increase maximum amount of option memory buffers
net.core.optmem_max = 25165824
# Maximum number of open sockets
net.core.somaxconn = 65535

# --- TCP BBR Congestion Control (Performance during high load) ---
net.core.default_qdisc = fq
net.ipv4.tcp_congestion_control = bbr

# --- Conntrack (State Tracking) Tuning ---
# Increase maximum connections tracking limit (prevents dropping legitimate traffic during large attacks)
net.netfilter.nf_conntrack_max = 2000000
# Reduce timeout for established connections
net.netfilter.nf_conntrack_tcp_timeout_established = 600
# Reduce timeout for TIME_WAIT in conntrack
net.netfilter.nf_conntrack_tcp_timeout_time_wait = 10
# Drop packets that are out of window (often seen in DDoS)
net.netfilter.nf_conntrack_tcp_loose = 0
EOF

echo -e "${GREEN}Kernel parameters written to $SYSCTL_CONF${NC}"

echo -e "${YELLOW}Loading new sysctl parameters...${NC}"
sysctl -p $SYSCTL_CONF

echo -e "${GREEN}======================================================${NC}"
echo -e "${GREEN}  Kernel hardening applied successfully!              ${NC}"
echo -e "${GREEN}  Your OVH VPS is now optimized for DDoS mitigation.  ${NC}"
echo -e "${GREEN}======================================================${NC}"
