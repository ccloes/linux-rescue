# 🛟 Linux Rescue

**Goal:** by the end of this session you can take a Linux server that **someone else broke**, find out why, fix it, and write down the cause so it doesn't happen twice.

You'll get your own small server in AWS. It runs a real (if tiny) website. Then you break it, six times, on purpose.

> **The story.** Lantern Ferries runs three little boats and one little website. Passengers check it before they walk down to the harbour, so when it breaks, people stand in the rain. The person who looked after the server has left. Congratulations: it's yours now, and the phone is already ringing.

| Quest | Badge | You'll learn |
|---|---|---|
| [1. Take its pulse](quests/1-pulse.md) | 🩺 Pulse Taker | what a *healthy* server looks like: `systemctl`, `journalctl`, `df`, `free`, `ss` |
| [2. The site is down](quests/2-site.md) | 📖 Log Reader | reading logs, testing settings *before* restarting |
| [3. No space left](quests/3-disk.md) | 👻 Ghost Hunter | `df` against `du`, deleted files that still take up space, fixing causes instead of symptoms |
| [4. Works here, not there](quests/4-reach.md) | 🚪 Door Opener | listening addresses, security groups, testing from both sides |
| [5. Forbidden](quests/5-forbidden.md) | 🔑 Key Holder | users, ownership, permissions, and why `chmod 777` is not a fix |
| [6. The night call](quests/6-nightcall.md) | 🌙 Night Shift | two faults at once, symptom only, then a five-line incident note |
| [7. Sabotage](quests/7-sabotage.md) *(optional)* | 😈 Saboteur's Match | break a partner's server, and fix what they broke |

The help fades as you go: Quest 1 gives you every command, Quests 2 to 5 give you hints you can open, and Quest 6 gives you a complaint and nothing else. **Already comfortable on Linux?** Skim Quest 1 and start at Quest 3.

```mermaid
flowchart LR
    you["💻 Your laptop<br/>browser, curl, ssh"]
    subgraph aws["AWS"]
        sg{{"Security group (firewall)<br/>ports 22 and 80, from YOUR address only"}}
        subgraph server["Your server (Amazon Linux 2023)"]
            nginx["nginx<br/>listens on port 80"]
            www["/srv/lantern/www<br/>the web page"]
            data["/srv/lantern/data<br/>board.json, on its own 100 MB disk"]
            board["lantern-board<br/>small Python program,<br/>updates the times every 5 s"]
        end
    end
    you --> sg --> nginx
    nginx -- reads --> www
    nginx -- reads --> data
    board -- writes --> data
```

**The one habit to take home:** *look, guess, test, change one thing, look again.* More in [`docs/CONCEPTS.md`](docs/CONCEPTS.md), and every command is on one page in [`docs/CHEATSHEET.md`](docs/CHEATSHEET.md).

---

## Step 0: Get ready (from a bare machine)

### The easy way: the dev container

The repo describes its own ready-made workspace: a small Linux container with every tool the lab needs, and a normal user called `student`. It's the same on every computer.

1. Install [Docker Desktop](https://www.docker.com/products/docker-desktop/) (on Linux, [Docker Engine](https://docs.docker.com/engine/install/) with Compose) and start it. Then install [VS Code](https://code.visualstudio.com/) with the [Dev Containers](https://marketplace.visualstudio.com/items?itemName=ms-vscode-remote.remote-containers) extension.
2. Clone the repo. **On Windows, do this inside WSL** (`wsl --install -d Ubuntu` in PowerShell, then use the Ubuntu terminal). In a Windows folder, file permissions don't work and ssh will refuse your key.
   ```bash
   git clone https://github.com/ccloes/linux-rescue && cd linux-rescue && code .
   ```
3. In VS Code, press `F1` and choose **Dev Containers: Reopen in Container**. The first time takes a few minutes. It ends with `🛟 Ready`.

From now on, "your laptop" in the quests means **a terminal in that VS Code window**. Use your normal browser to look at the site.

> **Work laptop?** Docker Desktop needs a paid plan at larger companies. Docker Engine inside WSL or Linux doesn't, and neither does installing the tools yourself, below.
>
> **GitHub Codespaces** also reads these files, but your browser then has a different address from your terminal, and the server only lets the terminal in. Look at the site with `curl` instead.

### Or install the tools yourself

You need **git** and **make**; `make prereqs` installs the rest (the AWS CLI and ssh). If you did *EC2 from Scratch* on this computer, you already have everything.

<details><summary><b>🍎 macOS</b></summary>

```bash
xcode-select --install              # gives you git + make
# Install Homebrew from https://brew.sh, then:
git clone https://github.com/ccloes/linux-rescue && cd linux-rescue
make prereqs
```
</details>

<details><summary><b>🪟 Windows</b></summary>

Use WSL2 (a real Ubuntu inside Windows). In PowerShell **as Administrator**:
```powershell
wsl --install -d Ubuntu     # reboot when asked, then open "Ubuntu" from the Start menu
```
Then inside Ubuntu:
```bash
sudo apt-get update && sudo apt-get install -y git make
git clone https://github.com/ccloes/linux-rescue && cd linux-rescue
make prereqs
```
</details>

<details><summary><b>🐧 Linux (Ubuntu/Debian/Fedora)</b></summary>

```bash
sudo apt-get install -y git make     # or: sudo dnf install -y git make
git clone https://github.com/ccloes/linux-rescue && cd linux-rescue
make prereqs
```
</details>

Check either way at any time with `make verify-env`. No `git clone` access? On the repo page choose **Code → Download ZIP**.

## Step 1: Your keys and your server

Your instructor sends you a file, `yourname.env`, with AWS keys and your **STUDENT** name. Put it in this folder (in VS Code, drag it onto the file list). Git ignores every `.env` file, so it can't be committed.

```bash
make setup FROM=yourname.env               # creates your private, git-ignored .env
make check                                 # ✅ tools OK, credentials OK
make server-up                             # builds your server and installs the ferry site (a few minutes)
```

Once `make check` passes, delete `yourname.env`. Your keys now live only in `.env` on your own computer. The dev container can read them there, but they are never copied into its image.

Open the address it prints. You should see three ferries and "Updated 2 s ago". **Remember what this looks like.**

`make server-up` prints every AWS command it runs. It builds the same network you built in *EC2 from Scratch*, minus Windows, from [`cloudformation/rescue-server.yaml`](cloudformation/rescue-server.yaml).

## Step 2: The quests

Do them in order. Each one works like this:

```bash
make break-site       # 🔧 breaks your server and shows you the ticket
make ssh              # a shell on the server: find out why, fix it by hand
make verify-site      # run this on your LAPTOP: checks the fix, awards the badge
```

**You type the real commands yourself.** The `verify` checks only look. They never fix anything, and they tell you what is still wrong, not why.

Keep **two terminals** open: one on your laptop (in this folder), one on the server (`make ssh`). Half of troubleshooting is knowing which computer you are typing on.

```bash
make quest            # your badges so far
make reset            # 🩹 I made it worse: put my server back to healthy
make help             # every command
```

> 🙈 **Spoilers:** `server/faults.sh`, `scripts/break.sh` and `docs/SOLUTIONS.md` give the answers away. Read them afterwards; they're worth it.

## Step 3: 🧹 Delete your server (do not skip!)

```bash
make server-down
```

## Cost

One `t3.micro` with an 8 GB disk and a public address: roughly 2¢ an hour, or covered by free-tier credits if the account has them. The danger is forgetting it for a month, so run `make server-down`.

## Troubleshooting (the real kind)

| Symptom | Fix |
|---|---|
| `AWS credentials are not working` | `.env` is missing (run `make setup`), or the keys have expired (ask your instructor) |
| `make ssh` hangs, or everything times out | Your address changed (VPN, Wi-Fi). `make reset` lets your new one in. If detection gets it wrong: `make reset MY_CIDR=x.x.x.x/32` |
| `This quest isn't running` | Start it with `make break-<quest>`. You only get a badge for a server that was broken first |
| You're lost, or fixed too much | `make reset`, then `make break-<quest>` again |
| `make server-up` failed halfway | `make server-down`, then `make server-up` |
| `VpcLimitExceeded` | Too many networks in the shared account. Did you leave one from the EC2 lab? Otherwise tell your instructor |

## Instructors

See [`docs/INSTRUCTOR.md`](docs/INSTRUCTOR.md): student keys, the dry run, the two-hour plan and the follow-up challenges.

## Layout

```
.devcontainer/        the ready-made workspace (with compose.yaml)
.env.sample           safe template for your private .env (make setup)
Makefile              student commands (make help)
quests/               the quests, one page each
notes/                your incident note (Quest 6)
server/               what gets installed on the server, and 🙈 the faults
scripts/              setup, checks, badges, ssh helpers
cloudformation/       the server and its network
docs/                 concepts, cheat sheet, 🙈 solutions, instructor guide
admin/                instructor extras: automatic test, local practice server
```
