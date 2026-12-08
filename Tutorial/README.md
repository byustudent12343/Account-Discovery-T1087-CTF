# Account Discovery (MITRE ATT&CK T1087): Tutorial

## Table of Contents

1. [What Is Account Discovery?](#what-is-account-discovery)
2. [How to use this tutorial](#how-to-use-this-tutorial)
3. [Tutorial](#tutorial)
   - [Step 1: Figure out who you are first](#step-1-figure-out-who-you-are-first)
   - [Step 2: Read the master list of accounts](#step-2-read-the-master-list-of-accounts)
   - [Step 3: Ignore useless information](#step-3-ignore-useless-information)
   - [Step 4: Don't miss the hidden service account](#step-4-dont-miss-the-hidden-service-account)
   - [Step 5: Find out who the admins are](#step-5-find-out-who-the-admins-are)
   - [Step 6: A few more quick looks](#step-6-a-few-more-quick-looks)
   - [Step 7: What you can't see](#step-7-what-you-cant-see)
4. [Ready for the challenge?](#ready-for-the-challenge)
   - [The challenge](#the-challenge)
   - [Setup](#setup)
   - [Check your answer](#check-your-answer)
   - [Hints](#hints)
   - [Clean up](#clean-up)
5. [Resources](#resources)

---

## What Is Account Discovery?

Think of an attacker who has just gotten into a building. Before doing anything else, they check the employee directory on the wall: *Who works here? Who's the manager? Who has keys to the server room?* **Account Discovery** is the computer version of reading that directory.

After an attacker lands on a machine (say, by stealing one employee's password), one of the first things they do is ask the computer, *"What other accounts exist here?"* The answer tells them:

- **Who to target next.** An administrator account is far more valuable than a regular user's.
- **Which usernames to guess passwords for.** You can't guess a password if you don't know the username.
- **Where the forgotten accounts are.** Old or automated accounts often have weak passwords and nobody watching them.

MITRE ATT&CK is a free, public encyclopedia of attacker behavior used by security teams worldwide. It files this behavior as technique **[T1087 – Account Discovery](https://attack.mitre.org/techniques/T1087/)**, under the **Discovery** tactic (the "looking around" stage of an attack). It has four sub-techniques, but we will only be focusing on one: T1087.001 Local Account 

Two important things about this technique:

- **It needs no exploit.** Every command in this tutorial is a normal, built-in command that any user is allowed to run. The attacker isn't breaking anything — they're just *reading* information the system hands out freely. That is exactly why it's sneaky and hard to detect.
- **It happens *after* the break-in.** Account discovery assumes the attacker is already on the machine. It's a step that comes after getting in, not the way in.

---

## How to use this tutorial

This tutorial is a reading guide: there's nothing to install. The examples below were run on a pretend Linux web server, `acme-web01`, belonging to a fake company, **Acme Corp**, so you can see what each command does and what its output means.

When you're done, put it into practice in the CTF at the end of this tutorial, which gives you your own Acme server to explore.

---

## Tutorial

### The scenario

You are playing the attacker. You've just stolen the password for a low-level Acme Corp employee account called `student`, and you've logged in to their web server, `acme-web01`. You have a foothold — but `student` is a nobody. Your goal now is to **discover what other accounts exist** so you can find a better one to take over.

> In the examples, `student@acme-web01:~$` is the prompt: the command after it is what was typed, and the lines below it are the output. On a different server, the commands are the same but the accounts in the output will be different.

### Step 1: Figure out who you are first

Before mapping everyone else, an attacker checks their own account. `whoami` prints your username. `id` shows your user ID and the groups you belong to.

```
student@acme-web01:~$ whoami
student

student@acme-web01:~$ id
uid=1003(student) gid=1005(student) groups=1005(student)
```

**What's going on:** You're `student`, and you belong to no special groups — no `sudo`, no `admin`. In plain terms, you're a nobody on this machine. That matters, because your whole mission is to find a *more powerful* account to take over.

### Step 2: Read the master list of accounts

On Linux, every account is listed in a plain text file called `/etc/passwd`, and any user is allowed to read it. Use the `cat` command to print the contents of a file to the screen. Example output:

```
student@acme-web01:~$ cat /etc/passwd
root:x:0:0:root:/root:/bin/bash
daemon:x:1:1:daemon:/usr/sbin:/usr/sbin/nologin
bin:x:2:2:bin:/bin:/usr/sbin/nologin
...
www-data:x:33:33:www-data:/var/www:/usr/sbin/nologin
nobody:x:65534:65534:nobody:/nonexistent:/usr/sbin/nologin
alice:x:1000:1002:Alice Nguyen,,,Developer:/home/alice:/bin/bash
bob:x:1001:1003:Bob Martinez,,,Accountant:/home/bob:/bin/bash
carol:x:1002:1004:Carol Smith,,,IT Administrator:/home/carol:/bin/bash
svc_backup:x:999:999:Nightly backup job:/var/lib/backup:/bin/bash
student:x:1003:1005:Student (you!):/home/student:/bin/bash
```

Each line is one account, with fields separated by colons (`:`). Reading left to right:

```
alice : x : 1000 : 1002 : Alice Nguyen,,,Developer : /home/alice : /bin/bash
  |     |    |      |              |                      |            |
username |  user   group        full name / comment   home folder   login
     password  ID    ID                                             shell
  (x = stored elsewhere)
```

**What's going on:** You just got the entire employee roster in one command — usernames, real names, job titles (people often type these into the comment field), and home folders. You can already see that `carol` is an "IT Administrator," which makes her an obvious high-value target.

### Step 3: Ignore useless information

Most of those lines are **system accounts** (`daemon`, `www-data`, `nobody`, and so on) — they run background programs, not people. Attackers usually want the *human* accounts. Two common tricks:

**Just the usernames**, using `cut` to grab the first field (`-d:` means "split on colons," `-f1` means "field 1"):

```
student@acme-web01:~$ cut -d: -f1 /etc/passwd
root
daemon
...
alice
bob
carol
svc_backup
student
```

**Filter to the likely human accounts.** By convention, regular user accounts have an ID of 1000 or higher. `awk` is a tool for picking out lines and fields by rule:

```
student@acme-web01:~$ awk -F: '$3 >= 1000 && $3 < 65534 {print $1}' /etc/passwd
alice
bob
carol
student
```

That reads as: split each line on `:` (`-F:`), and if the third field (the user ID) is between 1000 and 65533, print the first field (the username).

**What's going on:** You've narrowed dozens of lines down to a short list of real people — a ready-made target list.

### Step 4: Don't miss the hidden service account

Look carefully: the filter in Step 3 **missed `svc_backup`**. Its ID is 999, just under the 1000 cutoff. That's not a bug — it's intentional. **Service accounts** (used by programs, not people) often sit just below 1000, so a lazy filter skips right over them. Attackers prize these accounts because they frequently have weak passwords and nobody monitoring them.

A smarter approach is to list accounts that have a real **login shell** (a value ending in `sh`, like `/bin/bash`). Accounts meant only for programs are usually set to `nologin` instead:

```
student@acme-web01:~$ awk -F: '$7 ~ /sh$/ {print $1, $7}' /etc/passwd
root /bin/bash
alice /bin/bash
bob /bin/bash
carol /bin/bash
svc_backup /bin/bash
student /bin/bash
```

**What's going on:** `svc_backup` *can* log in interactively — which is unusual for a backup job and exactly the kind of overlooked account an attacker would pounce on.

### Step 5: Find out who the admins are

Knowing the accounts isn't enough; you want the ones with **administrator** access. On Linux, administrative power usually comes from membership in the `sudo` group. The `getent group sudo` command shows who's in it:

```
student@acme-web01:~$ getent group sudo
sudo:x:27:carol
```

The output follows the pattern `group name : x : group ID : members`. **Everyone listed after the last colon is in the group**, separated by commas if there's more than one. Here, that's just carol.

You can also inspect a specific user. `id carol` lists all of carol's groups:

```
student@acme-web01:~$ id carol
uid=1002(carol) gid=1004(carol) groups=1004(carol),27(sudo)
```

**What's going on:** `carol` is an administrator. If you can steal carol's password or hijack her session, you effectively own the machine. Your enumeration has paid off: out of five accounts, you now know exactly which one to go after.

### Step 6: A few more quick looks

```
student@acme-web01:~$ ls -l /home          # who has a home folder
drwxr-x--- 2 alice   alice   ... alice
drwxr-x--- 2 bob     bob     ... bob
drwxr-x--- 2 carol   carol   ... carol
drwxr-x--- 2 student student ... student

student@acme-web01:~$ who                   # who is logged in right now
                                            # (empty = nobody else online)

student@acme-web01:~$ getent passwd carol   # look up one account directly
carol:x:1002:1004:Carol Smith,,,IT Administrator:/home/carol:/bin/bash
```

**What's going on:** `ls /home` confirms the human accounts (each person gets a folder there). `who` shows who's currently online — useful for an attacker who wants to avoid tipping off an active user, or who wants to piggyback on an admin's live session.

### Step 7: What you can't see

Account discovery only reveals what the system hands out to any user. It does **not** hand over passwords:

```
student@acme-web01:~$ cat /etc/shadow
cat: /etc/shadow: Permission denied
```

The actual scrambled passwords live in `/etc/shadow`, which only the `root` superuser can read.

**What's going on:** Discovery gives the attacker a *target list*, not the keys. Actually stealing carol's password is a separate, later step (a different ATT&CK tactic called **Credential Access**). This is the key takeaway: account discovery is reconnaissance, not the break-in itself.

---

## Ready for the challenge?

Now it's your turn. The CTF gives you your own Acme server with different people on it, so you'll need to run the discovery yourself. The techniques from Steps 2–5 are what you need, but look closely at what the output tells you: not everything on a server is what it claims to be.

- **Category:** Linux Enumeration
- **ATT&CK:** T1087.001 – Account Discovery: Local Account (Discovery tactic)
- **Estimated time:** about 5 minutes
- **Flag format:** `CYBER266{A_B}`

### The challenge

You've stolen the password for a low-level account, `student`, on Acme Corp's database server, `acme-db02`. This isn't the server from the tutorial: different people work here, so you'll have to do the discovery yourself.

Find two accounts:

| Piece | Find the account that... |
|-------|--------------------------|
| **A** | has administrator (`sudo`) rights |
| **B** | is a hidden service account that can log in interactively |

Every account's comment field in `/etc/passwd` contains a `tag=` word. Most are decoys. Put the tags of accounts **A** and **B** together, in that order, separated by an underscore:

```
CYBER266{tagA_tagB}
```

Everything you need can be read by an ordinary user. You don't need to guess passwords or become root.

### Setup

You need Docker installed and running.

**1. Download the files.** On this repository's GitHub page, click the green **Code** button → **Download ZIP**. Unzip it and open the `CTF` folder inside. (Or, with Git: `git clone https://github.com/byustudent12343/Account-Discovery-T1087-CTF.git`)

**2. Open a terminal in the CTF folder.** Type `cd ` (with a space after it), then drag the `CTF` folder from your file explorer into the terminal window and press Enter. On Windows, you can also open the `CTF` folder in File Explorer, click the address bar, type `cmd`, and press Enter.

**3. Build and start the lab:**

```
docker compose up -d --build
```

The first time takes a minute or two while Docker downloads Ubuntu Linux. When it's done, you'll see a line ending in `Started`.

- *"no configuration file provided"?* Your terminal isn't in the `CTF` folder. Redo step 2.
- *`docker compose` not recognized?* On older installs, try `docker-compose up -d --build` (with a dash).

**4. Log in:**

```
docker exec -it t1087-ctf bash
```

Your prompt changes to `student@acme-db02:~$`. You're in. Good luck!

### Check your answer

The lab includes a checker. Keep the single quotes around the flag:

```
checkflag 'CYBER266{tagA_tagB}'
```

### Hints

Stuck? Click a hint to open it. Try them in order.

<details>
<summary>Hint 1: Start with the master list</summary>

Every account on the machine is listed in one file that any user can read. Print the whole thing and look at the comment field: that's where the tags are. Then narrow it down to the two accounts you need.
</details>

<details>
<summary>Hint 2: Job titles can lie</summary>

Someone's job title says what they *claim* to be. On Linux, admin rights actually come from membership in one specific group. Look that group up and see who's really in it.
</details>

<details>
<summary>Hint 3: Filtering by user ID isn't enough</summary>

Service accounts usually sit below user ID 1000, and most of them can't log in at all. The last field of each line tells you which accounts have a real login shell. Which one of those isn't a person?
</details>

### Clean up

When you're finished, type `exit` to leave the lab, then remove it:

```
docker compose down --rmi local
```

---

## Resources

- [MITRE ATT&CK: T1087 Account Discovery](https://attack.mitre.org/techniques/T1087/) — the parent technique
- [MITRE ATT&CK: T1087.001 Local Account](https://attack.mitre.org/techniques/T1087/001/) — commands, real-world examples, mitigations, detection
- [MITRE ATT&CK: Discovery tactic (TA0007)](https://attack.mitre.org/tactics/TA0007/) — where this step fits in the bigger picture of an attack
