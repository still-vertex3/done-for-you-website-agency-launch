# Booking and sales flow

    Landing page or cold email → free check or reply → 10-minute walkthrough → fixed quote same day → 50% deposit → build

## The CTA

Use one main ask everywhere, so people always know what comes next.

| Place | Exact words |
|---|---|
| Landing page button | **Get my free website check** |
| After the form is sent | **Pick a 10-minute walkthrough** |
| Cold email 1 | "Would Tuesday or Thursday morning work?" |
| Cold email 2 | "Pick a time here" plus the link |
| Phone | "Would tomorrow at 9 or Thursday at 4 be better?" |
| Email signature | Free website check: {{site address}} |

## Calendar handoff

**Set up once** in Cal.com, Calendly or Google Calendar appointment schedules:

- **Name:** 10-minute site walkthrough
- **Length:** 10 minutes, with a 15-minute buffer after it
- **Times:** two blocks a day, such as 8 to 10am and 3:30 to 5pm
- **Notice:** at least 4 hours ahead, no more than 10 days out
- **Questions:** business name, website (or "none"), best phone number
- **Location:** video link, with phone as the backup
- **Reminders:** email the day before and one hour before

Paste the link into `bookingUrl` in `site/index.html`. The button then appears after someone asks for a free check.

**When a request arrives**

1. Copy it into `leads/my-leads.csv`. Set the status to `replied`, or `booked` if they picked a time.
2. Run the two-minute check from `2-lead-research.md`.
3. Within two business days, send the check:

> Subject: Your website check
>
> Hi {{first_name}}, thanks for asking. Here are the three things I'd fix first:
>
> 1. {{problem}}, because {{effect on customers}}
> 2. {{problem}}, because {{effect on customers}}
> 3. {{problem}}, because {{effect on customers}}
>
> I can show you each one in 10 minutes: {{booking_link}}

**No-shows:** Call after 3 minutes. If there's no answer, send: "Sorry we missed each other. Here's the link to pick another time." Try twice, then set `not_now`.

## The 10-minute walkthrough

Prepare for 10 minutes: their phone screenshot, three fixes, and ideally a rough homepage draft (prompts 1 to 3 in the playbook).

| Minute | Do this |
|---|---|
| 0 to 1 | "I'll show you what customers see, then three fixes, then a price if you want one. OK?" |
| 1 to 3 | Show their site or search results on a phone screen. Ask, "If you were a customer, what would you do here?" |
| 3 to 6 | Show the three fixes, or the draft. Tie each to what they told you |
| 6 to 8 | Recommend **one** option: "For you, I'd do the {{starter / redesign}}. It's {{price}}, fixed, live in 10 business days once I have your photos and answers." Then stop talking |
| 8 to 10 | "Shall I send the agreement and deposit link now? We can start {{day}}." |

**If they hesitate:** "What would you need to see to feel comfortable?" Then book the next conversation before hanging up.

## Pricing

| | Starter site | Redesign | Monthly care |
|---|---|---|---|
| **Price** | $950 once | $1,950 once | $99 a month |
| **For** | No website | Old, slow or broken site | Anyone you've built for |
| **Includes** | One long page, call button, contact form, copywriting, local search basics | Up to six pages, content moved, old links redirected, same basics | Hosting, security, one hour of edits, monthly check |
| **Changes** | Two rounds | Two rounds | Done within two business days |
| **Payment** | 50% to start, 50% before launch | 50% to start, 50% before launch | Card on file, cancel any time |

**Why these numbers:** Published 2026 guides put freelance small business sites at roughly $1,500 to $5,000, and care plans at about $35 to $400 a month. You're priced below that to win the first few. After three happy clients, try $1,450 and $2,900. Those guides come from companies that sell websites, so trust your own win rate more.

**Extras:** extra page $200, extra round of changes $150, booking tool setup $250, rush (5 business days) $400. Quote online stores separately, or refer them out.

**Don't discount. Remove something instead:** "I can do $750 if you write the text."

**The monthly plan is the business.** Twenty clients on it is $1,980 a month before costs. Offer it at launch: "Want me to look after it, or would you like the files?"

## Closing

Send within an hour of the walkthrough:

> Subject: {{business_name}} website: next steps
>
> Hi {{first_name}}, good to talk. Here's what we agreed:
>
> - **What you get:** {{plan and page list}}
> - **Price:** {{price}}, fixed. {{half}} to start, {{half}} before launch
> - **Timing:** live within 10 business days of getting your deposit, answers and photos
> - **Changes:** two rounds
> - **If you don't like the first draft:** tell me before we start changes and I'll refund the deposit
>
> To start, sign here: {{agreement_link}} and pay the deposit here: {{payment_link}}. I'll then send a short list of questions.

Use Stripe, Square or PayPal invoices for payment.

**Your agreement should cover:** scope, price and payment dates, two rounds of changes, what the client provides and when, the refund terms, who owns what and when, permission to show the work, and how either side can cancel. Have a local lawyer check your template once.

**Follow up on quotes:** day 2 ("Any questions?"), day 5 (call), day 10 ("Shall I close this off for now?").
