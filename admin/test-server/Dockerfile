# A stand-in for the EC2 server: Amazon Linux 2023 with systemd and sshd. For rehearsing and testing only.
FROM amazonlinux:2023
RUN dnf install -y -q systemd openssh-server sudo tar python3 nginx lsof iproute e2fsprogs procps-ng findutils util-linux hostname >/dev/null \
 && useradd -m ec2-user \
 && echo 'ec2-user ALL=(ALL) NOPASSWD:ALL' >/etc/sudoers.d/ec2-user \
 && systemctl enable sshd && systemctl mask systemd-networkd-wait-online systemd-firstboot
CMD ["/usr/sbin/init"]
