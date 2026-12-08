# CTF: Account Discovery (MITRE ATT&CK T1087.001)

- **Category:** Linux Enumeration
- **ATT&CK:** T1087.001 – Account Discovery: Local Account (Discovery tactic)
- **Estimated time:** about 5 minutes
- **Flag format:** `CYBER266{A_B}`

Read the [tutorial](../Tutorial/README.md) first. Everything you need to solve this challenge is covered there.

## The scenario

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

## Setup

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

## Check your answer

The lab includes a checker. Keep the single quotes around the flag:

```
checkflag 'CYBER266{tagA_tagB}'
```

## Hints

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

## Clean up

When you're finished, type `exit` to leave the lab, then remove it:

```
docker compose down --rmi local
```
