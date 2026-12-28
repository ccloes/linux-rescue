# 🩺 Quest 1: Take its pulse

> *Before the phone rings, spend ten minutes with the server while it's well. You can't spot "wrong" until you know "normal".*

**You'll learn:** the five questions to ask any Linux server, and the command that answers each. We do this one together.

Start with a healthy server, and get in:

```bash
make reset
make ssh
```

Everything below is typed **on the server**. Before you run each command, say out loud what you think it will print. Being wrong is the useful part.

## 1.1 What is running?

On a modern Linux server, `systemd` starts and watches the programs that should always be running. It calls them **services**.

```bash
systemctl status nginx              # the web server
systemctl status lantern-board      # the program that updates the ferry times
```

Look for two words: `active (running)` means it's running *now*. `enabled` means it will start again after a *reboot*. They are separate, and either can be wrong. (`q` closes the page.)

```bash
systemctl --failed                  # anything that tried to start and couldn't? (healthy = 0 listed)
ps aux | grep nginx                 # who runs it? One root "master", several "workers" as another user
```

## 1.2 What is it saying?

Services write to a log called the **journal**.

```bash
sudo journalctl -u lantern-board               # everything this service ever said (-u = unit)
sudo journalctl -u lantern-board -n 5          # only the last 5 lines
sudo journalctl -u lantern-board -f            # follow it live (Ctrl-C to stop)
```

When it started, `lantern-board` logged a **watchword**. Write it down. nginx also keeps its own files:

```bash
sudo tail -3 /var/log/nginx/access.log         # every visit
sudo tail -3 /var/log/nginx/error.log          # every complaint
```

## 1.3 Does it have room?

```bash
df -h                    # disks: how full is each one?
free -h                  # memory: look at "available", not "free"
uptime                   # how long it's been up, and how busy it is
```

One folder has its own small disk. Which one?

## 1.4 Who is listening?

A program that accepts connections **listens** on an address and a port.

```bash
sudo ss -ltnp            # l = listening, t = TCP, n = numbers, p = which program
```

```
LISTEN   0.0.0.0:80       nginx      ← 0.0.0.0 means "from anywhere"
LISTEN   127.0.0.1:8081   python3    ← 127.0.0.1 means "only from this same machine"
```

Remember that difference. It comes back.

## 1.5 Does it actually work?

Ask the server the way a visitor would:

```bash
curl -I http://localhost               # from the server itself: expect "200 OK"
curl http://localhost/board.json       # the ferry times
curl http://localhost:8081             # lantern-board's own health check
```

Now ask from **your laptop** (your other terminal):

```bash
source <(make -s info)                 # sets $SERVER, $KEY and $SG_ID in this terminal
curl -I http://$SERVER
```

(On a Mac's built-in bash, if `$SERVER` stays empty, run `make info` and paste its lines instead.)

## 1.6 Where are its settings?

```bash
ls /etc/nginx/conf.d/
cat /etc/nginx/conf.d/lantern.conf     # small enough to read all of it. Do!
systemctl cat lantern-board            # how the service is started, and as which user
```

## 🏁 Check

On your laptop:

```bash
make verify-pulse        # five questions, answers from above
```

🏅 **Pulse Taker**

<details><summary>🤔 Think about it</summary>

* A service is `active` but `disabled`. When will you find out?
* `curl http://localhost:8081` works on the server. What will `curl http://$SERVER:8081` do from your laptop, and why? (Two reasons!)
* Which of these five questions would you ask first if someone said "the site is slow"?
</details>

➡️ [Quest 2: The site is down](2-site.md)
