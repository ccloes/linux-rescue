# 📖 Quest 2: The site is down

```bash
make break-site
```

> 📟 *"The website is down. My browser says it can't connect."*

**You'll learn:** to let the logs tell you what's wrong, and to test settings *before* you restart.

Work with your partner. One types, the other asks "why that command?" Swap at the next quest.

## Your job

1. **See it yourself first**, from your laptop: `curl -I http://$SERVER`. What *exactly* does it say? "Can't connect" is a different clue from "timed out" or "403".
2. **Get in** (`make ssh`) and go through Quest 1's questions in order. Stop at the first strange answer.
3. **Read the whole error message.** It names a file and a line number.
4. **Fix it, test it, then restart.**

No restarting until you know why it stopped!

<details><summary>💡 Hint 1: where to look</summary>

Is the web server running? `systemctl status nginx`. The last lines it shows are from its log. For more: `sudo journalctl -u nginx -n 20`.
</details>

<details><summary>💡 Hint 2: what it's telling you</summary>

The log says something about a `directive` in `/etc/nginx/conf.d/lantern.conf:6`. The number after the colon is a line number. Show the file with line numbers:

```bash
cat -n /etc/nginx/conf.d/lantern.conf
```

Line 6 looks fine! The number is where nginx got *confused*, which is often just after the real mistake. Look at the line above it, too. How does every other setting end?
</details>

<details><summary>💡 Hint 3: how to change it safely</summary>

```bash
sudo nano /etc/nginx/conf.d/lantern.conf     # Ctrl-O, Enter to save; Ctrl-X to leave
sudo nginx -t                                # tests the settings WITHOUT touching the running server
sudo systemctl restart nginx                 # only after the test says "successful"
```
(No `nano`? `sudo dnf install -y nano`, or use `vi`.)
</details>

## 🏁 Check

```bash
make verify-site
```

🏅 **Log Reader**

<details><summary>🤔 Think about it</summary>

* The bad edit might have been made weeks ago. Why did the site only go down today?
* `systemctl reload nginx` keeps the old settings running if the new ones are broken. `restart` stops the server first. Which would have saved the day?
* What one-line habit would stop this from ever happening again?
</details>

➡️ [Quest 3: No space left](3-disk.md)
