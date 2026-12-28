# 🙈 Solutions

Spoilers for every quest. The automatic test (`admin/test.sh`) applies these same fixes. All commands run **on the server** unless marked 💻.

## Quest 2: The site is down

**Fault:** the `root` line (line 5) of `/etc/nginx/conf.d/lantern.conf` lost its semicolon, so nginx refused to start.

```bash
systemctl status nginx                          # failed
sudo nginx -t                                   # invalid number of arguments in "root" directive in …/lantern.conf:6
sudo sed -i 's|root /srv/lantern/www$|root /srv/lantern/www;|' /etc/nginx/conf.d/lantern.conf   # or use an editor
sudo nginx -t && sudo systemctl restart nginx
```

**Why the error points at line 6:** without the `;`, nginx keeps reading into the next line and gives `root` too many words. It only notices at the end of line 6.

## Quest 3: No space left

**Fault:** a drop-in file switched on debug logging. The log filled the 100 MB data disk, and somebody deleted it while `lantern-board` still had it open.

```bash
sudo journalctl -u lantern-board -n 5           # No space left on device
df -h /srv/lantern/data                         # 100%
sudo du -sh /srv/lantern/data                   # almost nothing
sudo lsof +L1                                   # python3 … debug.log (deleted), about 90 MB
systemctl cat lantern-board                     # …/lantern-board.service.d/debug.conf: BOARD_DEBUG=1

sudo rm /etc/systemd/system/lantern-board.service.d/debug.conf
sudo systemctl daemon-reload
sudo systemctl restart lantern-board            # lets go of the deleted file
sudo rm -f /srv/lantern/data/debug.log          # only there if you restarted earlier. Delete it AFTER the restart
```

**Common half-fix:** restarting only. The space comes back, and is gone again in about 90 seconds. `make verify-disk` says so.

## Quest 4: Works here, not there

**Faults:** (1) the security group rule for port 80 was removed; (2) nginx listens on `127.0.0.1:80` only. The first hides the second: `timed out` becomes `Connection refused`.

```bash
# 💻 on your laptop
source .env && source <(make -s info)
aws ec2 authorize-security-group-ingress --group-id $SG_ID --protocol tcp --port 80 --cidr $(curl -s https://checkip.amazonaws.com)/32

# on the server
sudo ss -ltnp                                   # nginx on 127.0.0.1:80
sudo sed -i 's|listen 127.0.0.1:80|listen 80|' /etc/nginx/conf.d/lantern.conf
sudo nginx -t && sudo systemctl restart nginx
```

`make verify-reach` fails if port 80 is open to `0.0.0.0/0`.

## Quest 5: Forbidden

**Fault:** somebody ran `chown -R root:root` and `chmod -R go-rwx` on `/srv/lantern/www`, so the `nginx` user can't enter the folder or read the file.

```bash
sudo tail -2 /var/log/nginx/error.log           # (13: Permission denied)
namei -l /srv/lantern/www/index.html            # www: drwx------ root, index.html: -rw------- root
sudo chmod 755 /srv/lantern/www
sudo chmod 644 /srv/lantern/www/index.html
sudo -u nginx cat /srv/lantern/www/index.html   # works
```

Fixing only the folder still gives a 403, because the file is closed too. Handing ownership back to `lantern` is tidy but optional.

## Quest 6: The night call

**Fault A:** an old preview site (`lantern-preview.service`) took port 80 and starts at boot, so nginx can't start.
**Fault B:** `/srv/lantern/data` belongs to `root`, as if restored from a backup, so `lantern-board` can't save the times.

```bash
systemctl --failed                              # nginx
sudo journalctl -u nginx -n 5                   # Address already in use
sudo ss -ltnp                                   # python3 has port 80. Which python3?
systemctl status <pid>                          # lantern-preview.service
sudo systemctl disable --now lantern-preview
sudo systemctl start nginx
# the page is back, but the times are old
sudo journalctl -u lantern-board -n 5           # Permission denied: '/srv/lantern/data/board.json.tmp'
ls -ld /srv/lantern/data                        # root root
sudo chown -R lantern:lantern /srv/lantern/data
```

**Common misses:** `stop` without `disable` (the preview wins again after a reboot), and declaring victory when the page loads.

**Example note**

```
What people saw: Visitors got an old "coming soon" page, and then ferry times that were 47 minutes old.
When: 03:10 to 03:35 UTC. A customer told us.
Cause: An old preview service took port 80 at startup, and a restore left the data folder owned by root.
Fix: Disabled the preview service, started nginx, gave the data folder back to the lantern user.
Next time: Check from outside that the page is the right one and the times are fresh. Restore as the lantern user.
```

## Quest 7: Sabotage

The six faults are the ones above: `config` (Quest 2), `disk` (3), `listen` (the server half of 4), `permissions` (5), `port` and `owner` (6).
