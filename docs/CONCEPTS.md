# Concepts

## Look, guess, test, change one thing, look again

1. **Look.** See the problem yourself, the way the user does. Write down the exact error.
2. **Guess.** Say one possible cause out loud. "I think nginx isn't running."
3. **Test the guess** with a command that changes nothing.
4. **Change one thing.** If you change three and it works, you've learned nothing. If you change three and it gets worse, good luck.
5. **Look again**, the way the user does. Did it change? Is it *all* fixed?

Restarting first is tempting, because it often works. It can also wipe out the evidence, and the fault comes back on a worse day.

## Split the path in half

A request goes through a chain, and every link can break:

```
browser → internet → security group → port 80 → nginx → permissions → file on disk ← lantern-board
```

Test in the middle. If `curl http://localhost` works on the server, everything to the right of "port 80" is fine and you've skipped half the chain in one command.

## Running, enabled, working

Three different things. A service can be **running** but not **enabled** (it's gone after the next reboot). It can be running and enabled but not **working** (Quest 3: `lantern-board` was `active (running)` the whole time). Only a test from the user's side tells you it works.

## Addresses that programs listen on

* `0.0.0.0:80`: any address this machine has. Others can connect, if the firewall lets them.
* `127.0.0.1:80`: this machine only. Good for things that nobody else should reach.
* `[::]:80`: the same as `0.0.0.0`, for IPv6.

## Names and files

A folder is a list of names that point to files. `rm` removes a name. The file itself goes away when it has no names left **and** no program has it open. That's why a deleted log can fill a disk, and why `df` (asks the disk) and `du` (adds up named files) can disagree.

## Symptom, cause, root cause

| | Quest 3 |
|---|---|
| **Symptom** | The ferry times are stuck |
| **Cause** | The disk is full |
| **Deeper cause** | A deleted log is still held open |
| **Root cause** | Debug logging was switched on "temporarily" and never switched off |

Keep asking "and why was that?" until you reach something you can change so that it won't happen again.

## Why least privilege

`chmod 777` means every user and every program on the machine may change that file. If any one of them is broken into, your website now says whatever the attacker likes. Give the user who needs it the one permission that's missing.

## Where to read more

* `man systemctl`, `man journalctl`, `man ss`: on every server, even without internet
* [nginx: beginner's guide](https://nginx.org/en/docs/beginners_guide.html)
* [AWS: security groups](https://docs.aws.amazon.com/vpc/latest/userguide/vpc-security-groups.html)
* [Google SRE book: effective troubleshooting](https://sre.google/sre-book/effective-troubleshooting/) and [postmortem culture](https://sre.google/sre-book/postmortem-culture/)
