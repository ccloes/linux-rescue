# 🌙 Quest 6: The night call

```bash
make break-nightcall
```

> 📟 *"Customers say the website is wrong. Please fix it."*
>
> That's the whole message. It's 3 a.m. Nobody else is awake.

**You'll learn:** to stay calm and work in order when you *don't* know what kind of problem it is.

There are **two separate faults**, and no hints. You've already used every command you need.

## Your job

1. **Fix it.** Work in order: see it yourself, then ask Quest 1's five questions. Change one thing at a time, and check after each change.
2. **Make sure it stays fixed.** Would it survive a reboot?
3. **Write it down**, in `notes/incident.md` (it's waiting for you on your laptop). Five lines, one each:

| Line | Good | Not much use |
|---|---|---|
| **What people saw** | Visitors got error 403 on every page | The site was broken |
| **When** | 03:10 to 03:35 UTC, found by a customer | Last night |
| **Cause** | A clean-up script removed read access from the web folder | Permissions |
| **Fix** | Gave "everyone" read access again, tested as the nginx user | Fixed it |
| **Next time** | Check the site from outside after every clean-up | Be more careful |

Write about what happened, not about who did it. The next person will be more honest if you are kind.

*(Stuck for 15 minutes? Tell your partner everything you know so far, out loud. It works surprisingly often. Your instructor has nudges, too.)*

## 🏁 Check

```bash
make verify-nightcall
```

🏅 **Night Shift**

Read your note to your partner. Could *they* have fixed it from your five lines?

<details><summary>🤔 Think about it</summary>

* Which fault did you find first? Would you have noticed the second one without checking again?
* What would have told you about this *before* a customer did?
* Where did you lose the most time? That's what to practise.
</details>

➡️ Optional: [Quest 7: Sabotage](7-sabotage.md). Otherwise, run `make server-down`, and see `make quest`.
