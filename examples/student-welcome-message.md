# Example welcome message to send each student

Copy, fill in the `<...>` parts, and send it **privately** (DM or email), with that student's
`<name>.env` file attached. Never post the attachment in a shared channel.

---

**Subject: Linux Rescue: the phone is ringing (mentoring session, `<date>`)**

Hi `<name>`,

On `<date>` you take over the server of Lantern Ferries: three little boats, one little website, and a lot of
things that can go wrong. You'll break it six times, find out why each time, and fix it yourself.

**Before the session (10 minutes)**

1. Get the code: `git clone https://github.com/ccloes/linux-rescue` (or download the ZIP), then `cd linux-rescue`.
2. Install the tools: `make prereqs`. If you did *EC2 from Scratch* on this laptop, you have them already.
   (Windows: set up WSL2 first; the steps are in the README.)
3. Save the attached file outside the repo, then run `make setup FROM=~/Downloads/<name>.env` and `make check`.
   You should see "Tools OK, credentials OK".

Please **don't** build the server yet. We'll do that together. And no peeking at `server/faults.sh`!

**About the attached file:** treat it like a password. Don't forward it or paste it in chat. The keys only work in
`<region>` and stop working at `<expiry date/time>`.

**Bring:** your laptop, and a pen. We start by drawing.

Never used a Linux command line? That's fine: you only need `cd`, `ls`, `cat` and a text editor such as `nano`.

Questions? `<your Slack channel / email>`

`<your name>`
