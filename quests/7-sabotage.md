# 😈 Quest 7: Sabotage (optional)

**You'll learn:** that breaking things well takes as much understanding as fixing them.

Your server only accepts connections from your own network, so **swap seats, not servers**.

1. Swap laptops with your partner.
2. On **their** laptop, break **their** server in one of two ways:
   * **Let the lab choose:** `make sabotage` picks two faults at random. It doesn't say which, so nobody has an advantage.
   * **Choose yourself:** `make sabotage PICK="config owner"`. The choices are `config`, `disk`, `listen`, `permissions`, `port` and `owner` (`disk` and `owner` don't go together). Then run `clear`, so they can't scroll up.
3. Swap back. Fix yours. First to finish wins:
   ```bash
   make verify-sabotage
   ```

🏅 **Saboteur's Match**

Feeling creative? Start with `make sabotage`, then add a fault of your own by hand. Three house rules: it must be something you know how to undo, leave SSH alone, and leave a clue in a log. If it all goes wrong, `make reset` repairs the site, and `make server-down` followed by `make server-up` repairs anything.

Afterwards, tell each other: *what did you look at first, and why?*

**All done?** `make server-down`. 🧹
