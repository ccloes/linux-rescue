# 🔑 Quest 5: Forbidden

```bash
make break-forbidden
```

> 📟 *"The site just says 403 Forbidden. It worked before somebody tidied up."*

**You'll learn:** to see the server through another user's eyes, and to give back *exactly enough* permission.

## Your job

1. A `403` came from *somebody*. Who? So is that program running, reachable, and reading its settings? Cross those off.
2. Find the reason in that program's own error log.
3. Find out **which user** needs to read **which file**, and what's stopping them.
4. Give back what's missing and nothing more. `chmod 777` will make the page load, and it won't get you the badge.

How to read permissions:

```
drwxr-x---  lantern  lantern  www        d = folder, then three groups of three:
 └┬┘└┬┘└┬┘                               r = read, w = write, x = run (for a folder: "may go through it")
owner │ everyone else
    group
```

To open a file, a user needs `x` on **every folder on the way** and `r` on the file itself.

<details><summary>💡 Hint 1: see the whole path at once</summary>

```bash
namei -l /srv/lantern/www/index.html
```
nginx's workers run as the user you found in Quest 1. Is that user the owner? In the group? Or "everyone else"?
</details>

<details><summary>💡 Hint 2: become that user</summary>

```bash
sudo -u nginx cat /srv/lantern/www/index.html
```
This is the quickest test there is for a permission problem. If you fix one thing and it still fails, look at the *next* step of the path.
</details>

## 🏁 Check

```bash
make verify-forbidden
```

🏅 **Key Holder**

<details><summary>🤔 Think about it</summary>

* What could someone do with a website folder that *any* user or program on the server may write to?
* `chmod -R 755 /srv/lantern/www` would also work. What small thing would it get wrong about the file?
* Why doesn't nginx simply run as `root`, so this could never happen?
</details>

➡️ [Quest 6: The night call](6-nightcall.md)
