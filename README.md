# Flip the Sign: start here

| File | Use it for |
|---|---|
| `site/index.html` | Landing page |
| `server.py` | Runs the page locally and saves form requests to `data/requests.csv` |
| `leads/leads.csv` | Blank prospect tracker. Copy it to `leads/my-leads.csv` and fill in the copy |
| `docs/1-brand.md` | Names, positioning, offer |
| `docs/2-lead-research.md` | Searches, directories, how to fill the tracker |
| `docs/3-outreach.md` | Three emails and the call script |
| `docs/4-sales-flow.md` | CTA, calendar setup, walkthrough, pricing, close |
| `docs/5-delivery-playbook.md` | Build checklist and prompt chain |
| `campaigns/plumbers-sunbury-ohio.md` | **Your first campaign:** searches and emails ready to use |

**This repository is public.** Git ignores `data/` and everything in `leads/` except the blank template, so customer and prospect details stay on your computer. Don't put real names, emails or phone numbers in `leads/leads.csv`.

## Run the page

    python3 server.py

Open http://localhost:8000, send a test request, then open `data/requests.csv`. Opening `index.html` by double-clicking shows the page, but the form needs the server.

## Put it online

`server.py` is for your own computer, not the public internet. To go live:

1. Create a form at a form service such as Formspree. Turn on email notifications and its spam filter.
2. In `site/index.html`, find `CONFIG` near the bottom. Paste the form URL into `formEndpoint`, and fill in `bookingUrl`, `email` and `phone`.
3. Upload the `site` folder to a static host such as Cloudflare Pages or Netlify, and connect your domain.
4. Send a real request from your phone. Check that it reaches your inbox.

Live requests then arrive in the form service, which can export them as CSV. They don't go to `data/requests.csv`.

## First week

1. **Day 1:** Check the name and buy the domain (`docs/1-brand.md`). Set up email on it, and the calendar.
2. **Day 2:** Put the landing page online.
3. **Day 3:** Build one practice site with the delivery playbook, for a friend's business or a made-up one. Time yourself. If 10 business days looks tight, change the promise before you sell it.
4. **Day 4:** Add 25 leads in one trade and one city.
5. **Day 5:** Send the first 10 emails by hand and visit the shops that list no email. Read the Ohio phone note in the campaign file before cold calling.
