# Instructor guide

Each student gets one small Linux server in your shared AWS account. The lab uses **the EC2 lab's student keys, unchanged**, so there is no new AWS setup.

## Before class

### 1. Student keys (10 minutes)

In your clone of [ec2-from-scratch](https://github.com/ccloes/ec2-from-scratch), with your own admin login:

```bash
cd admin
make quota N=12                              # this lab needs 1 network (VPC) and 2 vCPUs per student
make policy EXPIRES_HOURS=24
make student STUDENTS="alice bob carol"      # → admin/out/<name>.env, one each
```

Ask for a VPC increase a day early if you have more than four students: the default is 5 per region and the default VPC counts. Send each file **privately**, with [`examples/student-welcome-message.md`](../examples/student-welcome-message.md).

Why the same keys work: everything here is tagged `Lab=ec2-lab` and `Student=<name>`, and the stack is called `ec2lab-<name>-rescue`, which is what that policy checks. `make audit` and `make teardown` in the EC2 lab's admin folder find these servers too.

### 2. Dry run (20 minutes, do not skip)

> ⚠️ Every quest has been played automatically on Amazon Linux 2023 in a container, and the AWS commands have been run against a simulator ([moto](https://github.com/getmoto/moto)). **Nothing has been run against a real AWS account yet**, and the simulator doesn't check permissions.

Create a student called `test`, clone this repo, and run:

```bash
make setup FROM=<test.env> && make check && make server-up
make break-reach          # changes the security group with the student's keys: the step most worth testing
make verify-reach         # should say "timed out"
make reset                # should open the port again
make server-down          # should end with "All clean"
```

If a call is denied, the error names the action. Add it to the EC2 lab's `admin/student-policy.json` and run `make policy` again.

### 3. Rehearse without AWS (optional, Linux or WSL with Docker)

```bash
cd admin
make test                    # plays every quest and its solution, about a minute after the first build
make practice-server         # a local server to rehearse on; put the lines it prints in .env, then: make server-up
make practice-server-down
```

The practice server is a *privileged* container. Use it on your own machine only. It skips the security group half of Quest 4.

These run on your own computer, not in the dev container, because they need Docker themselves.

### 4. The dev container

`.devcontainer/devcontainer.json` starts the `lab` service from `compose.yaml` as the user `student`, with the repo at `/workspace`, and then runs `scripts/verify-env.sh`. Ask students to open it **before** class: the first build downloads a few hundred megabytes, which is slow for a whole room on one Wi-Fi.

Student keys stay in the git-ignored `.env` (and `.keys/`) in the student's own copy of the repo. They survive a rebuild of the container and are never part of the image. Without VS Code: `docker compose up -d --build && docker compose exec lab bash`.

## Running the session (2 hours)

| Time | What |
|---|---|
| 0:00 | **Warm-up, no notes:** draw the path from the internet to your EC2 server. Compare with a neighbour. Everyone runs `make server-up` meanwhile |
| 0:10 | **Quest 1 together.** You type, they predict the output first. Keep the warm-up drawings: Quest 4 needs them |
| 0:30 | **Quests 2 and 3** in pairs. One types, one asks why; swap roles between quests |
| 1:00 | **Break.** Really |
| 1:10 | **Quests 4 and 5** in pairs. Ask people to say their guess before they open a hint |
| 1:40 | **Quest 6.** Symptom only. Alone, or in pairs in a mixed group |
| 1:55 | **Exit card:** one thing I learned, one thing that's still unclear. Then `make server-down`, together |

* **Mixed group:** experienced people skim Quest 1, start at Quest 3, and get Quest 7 while others finish.
* **Running late:** drop Quest 5, not Quest 6. The night call uses permissions too.
* **Quick check every 10 to 15 minutes:** "What was the *exact* error? Which computer were you typing on?"

### What to watch for

| Quest | People often | Ask |
|---|---|---|
| 2 | restart nginx five times | "What did it say the first time?" |
| 3 | stop after the restart | "Look at `df` again. Now wait. And again." |
| 4 | open port 80 to `0.0.0.0/0` | "Who can reach it now?" |
| 4 | forget which computer they're on | "What does your prompt say?" |
| 5 | reach for `chmod 777` | "Which user needs what?" |
| 6 | stop when the page loads | "Is everything on the page right?" |

**Nudges for Quest 6**, one at a time: (1) "Is that *our* page?" (2) "Which program is answering on port 80?" (3) "Would it survive a reboot?" (4) "How old are those times?"

Full answers: [`SOLUTIONS.md`](SOLUTIONS.md).

## After class

```bash
cd ec2-from-scratch/admin && make audit          # should show nothing
make teardown-all                                # deletes the students and anything left (asks first)
```

### Follow-up challenges

Both are meant to be done from memory, in 10 minutes. Swap in topics from the exit cards.

* **One week later:** "A service shows `active (running)` but isn't doing its job. Write down the first five commands you'd run, in order, and what each would tell you."
* **One month later:** "`df` says a disk is full and `du` can't find the files. Explain why to someone who has never used Linux, then say how you'd fix it and stop it from coming back."

## Common issues

* **Everyone's address is the same** (one office network): fine. Each security group still only lets that address in.
* **Someone's address changes** (VPN, phone hotspot): `make reset` lets the new one in.
* **`Could not detect your public IP`:** `make reset MY_CIDR=x.x.x.x/32`.
* **A student broke something the lab didn't:** `make reset` repairs the site, its settings and its services. If SSH itself is gone, `make server-down && make server-up`.
* **Changing or adding a fault:** add a function to `server/faults.sh`, undo it in `server/setup.sh`, then run `cd admin && make test`.
