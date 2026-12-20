set -eu

# Populate this with your board's MAC (which can be obtained by running 'b' in sboot).
MVME_MAC=''
if [ -z "$MVME_MAC" ]; then
    echo 'Please edit this script to set the MVME_MAC variable to the MAC address of your 147, which can be obtained by running the "b" command in sboot.'
    exit 1
fi

MVME_IP='10.0.0.4'           # Arbitrary
SERVER_IP='10.0.0.1'         # Arbitrary
NETMASK='255.255.255.0'
SETS='base etc kern-VME147'

# Fetch the NetBSD 2nd stage bootloader, netboot.
# Then set up a tftp server to serve that file.
mkdir /tftpboot
cd /tftpboot
ftp -4 https://nycdn.netbsd.org/pub/NetBSD-daily/HEAD/latest/mvme68k/installation/netboot/netboot
mv netboot "$(for num in $(echo "$MVME_IP" | sed 's/\./ /g'); do printf '%02X' "$num"; done)".147
sed -i.orig s/^#tftp/tftp/ /etc/inetd.conf

# Download and extract the mvme68k sets, ready to be served with NFS
mkdir -p /export/mvme68k/root
cd /export/mvme68k
for s in $SETS; do
    ftp -4 "https://nycdn.netbsd.org/pub/NetBSD-daily/HEAD/latest/mvme68k/binary/sets/$s.tgz"
done
cd root
for tarball in ../*.tgz; do
    tar -xzpf "$tarball"
done
cd ..

# Grab a miniroot, in case we want to do a sysinst to disk or something
ftp -4 https://nycdn.netbsd.org/pub/NetBSD-daily/HEAD/latest/mvme68k/installation/miniroot/miniroot.fs.gz

# Set up the following network servers:
# 1. rarpd, which the 147 will use to obtain an IP
# 2. NFS, which will host the 147's rootfs
# 3. bootparamd, which informs the 147 of where to find its rootfs
echo "mvme147 root=$SERVER_IP:/export/mvme68k/root gateway=$SERVER_IP:$NETMASK" >> /etc/bootparams
echo '/export/mvme68k/root -maproot=root mvme147' >> /etc/exports
echo "$MVME_MAC mvme147" >> /etc/ethers
echo "$MVME_IP mvme147" >> /etc/hosts
echo "inet $SERVER_IP netmask $NETMASK" > /etc/ifconfig.vioif0

echo 'rpcbind=YES' >> /etc/rc.conf
echo 'mountd=YES' >> /etc/rc.conf
echo 'nfs_server=YES' >> /etc/rc.conf
echo 'rarpd=YES' >> /etc/rc.conf
echo 'bootparamd=YES' >> /etc/rc.conf

# Populate the NFS rootfs's /dev
cd /export/mvme68k/root/dev && sh ./MAKEDEV all
