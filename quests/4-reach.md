# 🚪 Quest 4: Works here, not there

```bash
make break-reach
```

> 📟 *"I'm logged in to the server and the site works there. From my laptop, nothing."*

**You'll learn:** to follow a connection step by step, and to hear the difference between two kinds of "no".

From here on there are fewer hints. You know where things live now.

## Your job

1. Test from **both sides**, and write down the exact words each time:
   ```bash
   curl -I --max-time 8 http://$SERVER       # on your laptop
   curl -I http://localhost                  # on the server
   ```
2. Draw the path from your laptop to nginx (the warm-up drawing!). Which steps does the second test skip?
3. Find what's in the way. **After each fix, run the first test again.** If the error *changes*, that's progress, even if it still fails.

Two kinds of "no":

| `curl` says | It means |
|---|---|
| `timed out` | Nobody answered at all. Usually a **firewall** silently dropped it |
| `Connection refused` | You reached the machine, and it said "nobody is **listening** on that port here" |

<details><summary>💡 Hint 1: the firewall isn't on the server</summary>

The security group lives in AWS, so you check it from your **laptop**. Load your keys, then look:

```bash
source .env && source <(make -s info)
aws ec2 describe-security-groups --group-ids $SG_ID \
  --query 'SecurityGroups[0].IpPermissions[].[FromPort,ToPort,IpRanges[0].CidrIp]' --output table
```
What did it allow before? (The answer's in `cloudformation/rescue-server.yaml`.) The command that adds a rule is `aws ec2 authorize-security-group-ingress`. Try it with `help` at the end. Allow **only your own address**: `$(curl -s https://checkip.amazonaws.com)/32`.
</details>

<details><summary>💡 Hint 2: the error changed. Now what?</summary>

From "timed out" to "refused": you're through the firewall. Ask the server who is listening, and *on which address*. Quest 1.4 has the command, and what the two kinds of address mean.
</details>

## 🏁 Check

```bash
make verify-reach
```

🏅 **Door Opener**

<details><summary>🤔 Think about it</summary>

* Why was `curl http://localhost` on the server not enough to prove that the site works?
* It's tempting to allow `0.0.0.0/0` "just to test". What happens to rules like that?
* When is listening only on `127.0.0.1` exactly what you *want*? (You've met one on this server.)
</details>

➡️ [Quest 5: Forbidden](5-forbidden.md)
