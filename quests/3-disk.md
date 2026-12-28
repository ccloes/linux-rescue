# 👻 Quest 3: No space left

```bash
make break-disk
```

> 📟 *"The page opens, but the ferry times have been stuck for ages."*

**You'll learn:** why two commands can disagree about a full disk, and the difference between fixing a symptom and fixing a cause.

## Your job

1. Open the site. What works, and what doesn't? That already tells you which program to suspect (look at the drawing in the [README](../README.md)).
2. Ask that program's log.
3. You'll find a full disk. **Find what's filling it.** Before you run `du`, predict: what will it say?
4. Fix it. Then **watch it for a full minute** before you celebrate.

<details><summary>💡 Hint 1: which program?</summary>

nginx is fine: the page loads. The times come from `lantern-board`.

```bash
sudo journalctl -u lantern-board -n 10
df -h
```
</details>

<details><summary>💡 Hint 2: the files don't add up</summary>

```bash
df -h /srv/lantern/data            # asks the DISK: how much is used?
sudo du -sh /srv/lantern/data      # adds up the FILES it can see
```

They disagree by almost 90 MB. Something is using space without having a name in any folder.

On Linux, deleting a file only removes its *name*. If a program still has the file open, the space isn't given back until the program closes it. List open files that have no name left:

```bash
sudo lsof +L1                      # +L1 = files with fewer than 1 name
```
Look at the `SIZE/OFF` and `COMMAND` columns.
</details>

<details><summary>💡 Hint 3: getting the space back</summary>

The program has to let go of the file. Restarting it does that:

```bash
sudo systemctl restart lantern-board
df -h /srv/lantern/data
```

Fixed? Watch: `watch -n 5 df -h /srv/lantern/data` (Ctrl-C to stop).
</details>

<details><summary>💡 Hint 4: it's coming back!</summary>

Something is writing about 1 MB every second. What's the new file called, and why is the program writing it? How a service is started is in its unit file, plus any "drop-in" files that change it:

```bash
systemctl cat lantern-board        # read it all, including the comments people leave
```

After you change or remove a unit file, `sudo systemctl daemon-reload` makes systemd read it again. Then restart the service, and clean up the file that's left. In what order should you do those last two, given what you now know about deleted files?
</details>

## 🏁 Check

```bash
make verify-disk
```

🏅 **Ghost Hunter**

<details><summary>🤔 Think about it</summary>

* Someone before you saw a huge log and deleted it. Why did that make things *worse* for the next person?
* Restarting "fixed" it, for about a minute and a half. On a bigger disk it might have been a month. How would you have known it wasn't really fixed?
* The data has its own small disk. What would have happened if it had shared the main one?
</details>

➡️ [Quest 4: Works here, not there](4-reach.md)
