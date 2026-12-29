# Example welcome message to send each student

Copy, fill in the `<...>` parts, and send it **privately** (DM or email), with that student's
`<name>.env` file attached. Never post the attachment in a shared channel.

---

**Subject: Linux Rescue: the phone is ringing (mentoring session, `<date>`)**

Hi `<name>`,

On `<date>` you take over the server of Lantern Ferries: three little boats, one little website, and a lot of
things that can go wrong. You'll break it six times, find out why each time, and fix it yourself.

**Before the session (20 minutes)**

1. Install Docker Desktop, VS Code and its Dev Containers extension. Links are in the README, Step 0, along with
   a way that doesn't need Docker.
2. Get the code: `git clone https://github.com/ccloes/linux-rescue` (on Windows, inside WSL). Open the folder in VS Code
   and choose **Reopen in Container**. Wait for "Ready". The first time downloads a lot, so please don't leave it for the day.
3. Put the attached file in the `linux-rescue` folder. In VS Code's terminal, run `make setup FROM=<name>.env` and `make check`.
   You should see "Tools OK, credentials OK".

Please **don't** build the server yet. We'll do that together. And no peeking at `server/faults.sh`!

**About the attached file:** treat it like a password. Don't forward it or paste it in chat. The keys only work in
`<region>` and stop working at `<expiry date/time>`.

**Bring:** your laptop, and a pen. We start by drawing.

Never used a Linux command line? That's fine: you only need `cd`, `ls`, `cat` and a text editor such as `nano`.

Questions? `<your Slack channel / email>`

`<your name>`
