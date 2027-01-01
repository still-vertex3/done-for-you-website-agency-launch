# Delivery playbook

## Your standard setup

Use the same tools every time.

| Job | Use | Why |
|---|---|---|
| Build | Claude Code, or any AI coding tool that edits files in a folder | It can change and test real files |
| Site type | Plain HTML, CSS and a little JavaScript | Fast, cheap to host, little to break or patch |
| Hosting | Cloudflare Pages or Netlify | Upload a folder and it's live. Check the plan allows client work |
| Forms | Formspree or similar | No server to run |
| Domain | Registered **by the client, in their name** | Avoids ownership fights. Ask for delegated access, never their password |
| Photos | Client's own, then licensed stock | Real photos win trust |

**Turn down or quote separately:** online stores, logins, payments on the site, custom booking, and anything holding medical or financial details.

## Ten-day schedule

| Day | Work | Done when |
|---|---|---|
| 0 | Deposit in, questions sent | Answers and photos received. The clock starts now |
| 1 | Prompts 1 and 2: brief and copy | Every fact comes from the client |
| 2 to 3 | Prompts 3 and 4: build and review | Works on your own phone |
| 4 | Your own read-through and fixes | You'd put your name on it |
| 5 | Send preview link | Client has it, with a feedback deadline |
| 6 to 7 | Round one (prompt 5) | Every note done or answered |
| 8 | Round two, written approval, final payment | "Approved" in writing |
| 9 | Prompt 6 and the launch checklist | All boxes ticked |
| 10 | Launch, prompt 7, handover | Client has tested it |

## Client questions

Send these as a form or ask them by phone in 20 minutes.

1. Exact business name, address, phone, email and hours
2. Which towns do you serve?
3. What are your top three services, and which makes you the most money?
4. What should visitors do: call, book, request a quote or visit?
5. Why do customers pick you over others?
6. What do people always ask before buying?
7. Licenses, insurance, guarantees, years in business? Only what you can prove
8. Three reviews we may quote, and where they were posted
9. Logo, brand colors, and 5 to 10 photos of real work, the team and the premises
10. Two websites you like, and why
11. Who registered your domain, and who can log in? Does your email use it?
12. Who gives final approval?

Question 11 causes the most launch delays. Ask it first.

## The prompt chain

Make a folder for each client:

    client-name/
      input/    answers.md, photos, logo, old-site.md
      brief.md  copy.md
      site/     what you upload

Open your AI tool in that folder and run these in order. Read each result before moving on. **Keep passwords and payment details out of prompts.**

### 1. Brief

    Read everything in input/. Write brief.md for a local business website with:
    - who the customer is and what they need in the first five seconds
    - the one main action visitors should take
    - page list: [ONE LONG PAGE / UP TO SIX PAGES], with the sections on each
    - facts we can state, each with the file it came from
    - MISSING: facts we still need from the client
    - look: colors from the logo, one or two fonts, and the mood in one sentence
    Don't invent anything: no prices, years, licenses, reviews or statistics.
    If something isn't in input/, put it under MISSING. Don't build yet.

**Check:** Get the MISSING items from the client now.

### 2. Copy

    Using brief.md, write all page text in copy.md.
    - Plain words, short sentences, written to one customer
    - The headline says what they do and where
    - Every section earns its place. Cut filler like "welcome to our website"
    - Each service: what it is, who it's for, what happens next
    - Five FAQs based on the real questions in input/answers.md
    - Quote reviews word for word, with the source
    - A page title and description for each page, naming the service and city
    Mark anything unconfirmed as [CONFIRM: ...].

**Check:** Read it aloud. Resolve every [CONFIRM].

### 3. Build

    Build the site in site/ from brief.md and copy.md. Use the copy exactly.
    - Plain HTML, CSS and minimal JavaScript. No frameworks or build step
    - Design for a 390px phone first, then tablet and desktop
    - Main action visible without scrolling on a phone. Phone numbers use tel: links
    - Use the client's photos. Resize them, convert to WebP, set width and height,
      and lazy-load those below the first screen
    - Give it a look drawn from this trade and this business, not a generic template
    - Accessible: real headings, labels, alt text, visible focus, strong contrast
    - Contact form posts to [FORM URL], with a hidden spam field, and clear success
      and error messages. Never show success if sending failed
    - LocalBusiness structured data using only facts from brief.md
    - Include favicon, social sharing image, 404 page, sitemap.xml, robots.txt
      and a short privacy page that matches what the form really collects
    Then run it locally and tell me how to open it.

### 4. Critical review

Start a **new conversation** so it looks with fresh eyes.

    You didn't build this site. Review site/ as a skeptical customer on a phone,
    then as a strict web developer. Open it in a browser at 360, 768 and 1280px wide.
    Check: main action clear in five seconds, sideways scrolling, tiny text,
    contrast, every link, every button, form success and failure, slow images,
    and every fact against input/answers.md.
    List problems from worst to least, with the file and the fix.
    Fix the serious ones, test again, and tell me what you couldn't test.

### 5. Revisions (repeat for each round)

    Here is the client's feedback:
    """
    [PASTE FEEDBACK]
    """
    First list each request as: clear change, unclear, or outside brief.md.
    Write a question for each unclear one, and stop if there are any.
    Otherwise make only these changes and leave everything else alone.
    Check phone and desktop again. Then draft a short, friendly reply
    listing what changed.

Save a copy of `site/` before each round, named `site-v1`, `site-v2`. Vague feedback such as "make it pop" gets one question back: "Which part, and can you show me a site that does it well?"

### 6. Pre-launch check

    Get site/ ready to launch at [DOMAIN].
    - Search for leftovers: lorem ipsum, CONFIRM, TODO, example.com, 555 numbers
    - Check titles, descriptions, canonical links, sitemap and sharing tags use [DOMAIN]
    - Compare every old address in input/old-site.md with the new site, and write
      301 redirects in [HOST]'s format
    - Confirm there are no secret keys in the files
    Report pass or fail for each. Don't report a pass for anything you didn't check.

### 7. Handover

    Write handover.md for a busy owner who isn't technical, one page long:
    the live address, where the domain, hosting and form are managed,
    where form messages go, how to ask for a change, and what to do if
    the site is down. Use [PLACEHOLDERS] for account emails. No passwords.

**To change a live site on the care plan:** "Change [X] to [Y] on [page]. Change nothing else. Show me the difference, and check the page on a phone."

## Launch checklist

**Content**
- [ ] Client approved in writing and final payment received
- [ ] Name, address, phone and hours match their Google listing
- [ ] Every claim, license and review is real
- [ ] You have the right to use every photo and font

**On a real phone, off wifi**
- [ ] Main action visible without scrolling, and tapping the number dials it
- [ ] No sideways scrolling, nothing too small to read
- [ ] Test form message reaches the **client's** inbox, not spam
- [ ] PageSpeed mobile score of 90 or more, or you know why not
- [ ] Opens in both Safari and Chrome

**Going live**
- [ ] Old site backed up, and its page addresses listed
- [ ] Screenshot of all current DNS records
- [ ] **Change only the website records. Leave MX and email TXT records alone, or their email stops**
- [ ] Padlock shows, with and without www
- [ ] Old links land on the right new pages
- [ ] Client sent and received a test email after the switch
- [ ] Nothing is blocking search engines (no `noindex`)

**After**
- [ ] Sitemap submitted in Google Search Console
- [ ] Website link added to their Google Business Profile
- [ ] Handover sent, monthly care offered
- [ ] Uptime monitor on, if they took the care plan
- [ ] Review and permission to show the work requested one week later
- [ ] Status set to `won`

Launch Monday to Wednesday morning, never on a Friday. If something breaks, put the old DNS records back from your screenshot, then fix it calmly.

## Monthly care (20 minutes per client)

- [ ] Send a test form message and check that it arrives
- [ ] Open every page on a phone and click the links
- [ ] Check hours, prices and seasonal offers are current
- [ ] Check when the domain expires
- [ ] Send a two-line note: what you checked, what you changed

## When you're stuck

1. Paste the exact error, or a screenshot, and say what you expected.
2. Ask: "Find the cause before changing anything. Explain it in plain words, then make the smallest fix."
3. After two failed tries, go back to your last saved copy and start a new conversation.
4. Keep a freelance developer's number for DNS and email problems. An hour of their time costs less than a client without email.

## After each project

Save the best sections into a `starter/` folder for that trade. Write down hours spent and what slowed you down. If a starter site takes more than about 10 hours, raise the price or cut the scope.
