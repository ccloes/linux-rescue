# Cheat sheet

On the server unless it says 💻 (your laptop).

## The five questions

| Question | Command |
|---|---|
| What is running? | `systemctl status <service>` · `systemctl --failed` · `ps aux` |
| What is it saying? | `sudo journalctl -u <service> -n 20` (add `-f` to follow) · `sudo tail /var/log/nginx/error.log` |
| Does it have room? | `df -h` · `free -h` · `uptime` |
| Who is listening? | `sudo ss -ltnp` |
| Does it actually work? | `curl -I http://localhost` · 💻 `curl -I http://$SERVER` |

## What the error means

| You see | Think |
|---|---|
| `timed out` | Firewall or security group, wrong address, or the machine is off |
| `Connection refused` | You reached the machine; nothing listens on that port *on that address* |
| `403 Forbidden` | The web server works but may not read the file: permissions |
| `404 Not Found` | The web server works but the file isn't where it looks |
| `502` / `504` | The web server works; the program *behind* it doesn't |
| `Address already in use` | Another program has that port: `sudo ss -ltnp` |
| `No space left on device` | `df -h`, then `du` |
| `Permission denied` | Which user? Which file? `namei -l <path>` |

## Services

```bash
sudo systemctl restart nginx             # stop, then start
sudo systemctl reload nginx              # read new settings without stopping
sudo systemctl enable --now <service>    # start now AND at boot
sudo systemctl disable --now <service>   # stop now AND don't start at boot
systemctl cat <service>                  # how it's started, with every drop-in file
sudo systemctl daemon-reload             # after changing a unit file
sudo nginx -t                            # test nginx's settings before restarting
```

## Disk

```bash
df -h                                    # what the disk says
sudo du -xh /srv | sort -h | tail        # which folders are biggest
sudo lsof +L1                            # deleted files that a program still holds open
```

## Permissions

```bash
namei -l /srv/lantern/www/index.html     # permissions of every step of a path
sudo -u nginx cat <file>                 # try it as that user
sudo chown user:group <file>             # change who owns it
sudo chmod o+r <file>                    # let everyone else read a file
sudo chmod o+rx <folder>                 # let everyone else enter and list a folder
```

## 💻 Firewall (AWS security group)

```bash
source .env && source <(make -s info)
aws ec2 describe-security-groups --group-ids $SG_ID --query 'SecurityGroups[0].IpPermissions'
aws ec2 authorize-security-group-ingress --group-id $SG_ID --protocol tcp --port 80 --cidr <your-ip>/32
aws ec2 revoke-security-group-ingress    --group-id $SG_ID --protocol tcp --port 80 --cidr <some-cidr>
```
