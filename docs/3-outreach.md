# Outreach

The only goal is a 10-minute walkthrough. Don't sell the website in an email, and don't quote a price unless asked.

## Before you send

- Use your own domain, not a free Gmail address, and set up SPF, DKIM and DMARC. Your email provider has a guide.
- Send by hand at first: 10 a day, rising slowly to 25 or 30.
- Say only what you saw. If you didn't test it, don't claim it.
- Skip open tracking, attachments and links in email 1. They hurt delivery.

**US rules.** The CAN-SPAM Act covers business-to-business email too. Every email needs an honest subject and sender, a real postal address (a registered PO box counts), and a clear way to opt out. Stop within 10 business days of a request; do it the same day. Fines run to tens of thousands of dollars per email. Canada, the UK and the EU are stricter, so check their rules before emailing there.

**Footer for all three emails:**

    {{your_name}}, Flip the Sign
    {{postal_address}}
    Not interested? Reply "no thanks" and I won't email again.

---

## Email 1: the observation (day 0)

**Subject:** {{business_name}} on a phone

> Hi {{first_name or "there"}},
>
> I was looking for a {{trade}} in {{city}} and found {{business_name}}. {{one true compliment, such as "Your reviews are great, especially the ones about showing up on time."}}
>
> {{issue line}}
>
> I build websites for local businesses, and I made a few notes on what I'd fix first. Could I show you on a 10-minute call? They're yours either way.
>
> Would Tuesday or Thursday morning work?

**Issue lines: use one**

| Issue | Line |
|---|---|
| No site | I couldn't find a website for you, so anyone comparing {{trade}}s has no way to see your services, hours or area. |
| Slow | On my phone, your site took about {{seconds}} seconds to load. A lot of people won't wait that long. |
| Not mobile-friendly | On my phone, the text on your site is too small to read, and tapping your number doesn't start a call. |
| Broken links | The {{page name}} link on your site goes to an error page, so anyone trying to {{book / get a quote}} hits a dead end. |

## Email 2: the value bump (day 3)

Reply in the same thread. Attach or paste one phone screenshot.

> Hi {{first_name}},
>
> Here's what I meant. This is what a customer sees on their phone: {{screenshot}}
>
> Three things I'd fix first, whoever does the work:
>
> 1. {{fix, such as "Make the phone number a button at the top"}}
> 2. {{fix, such as "List the towns you cover, so people know you'll come out"}}
> 3. {{fix, such as "Repair the quote form link, or replace it with your email"}}
>
> Happy to walk you through them in 10 minutes. Pick a time here: {{booking_link}}, or just reply with one that suits you.

**If they have no site:** replace the screenshot with one of their search results, and list the three things a one-page site should show.

## Email 3: the breakup (day 10)

> Hi {{first_name}},
>
> I haven't heard back, so I'll leave it here. You're probably busy, which is a good problem to have.
>
> If the website moves up your list later, reply "website" and I'll send my notes over.
>
> All the best with {{business_name}}.

Then stop. Set the status to `not_now`. Wait at least six months, and only write again if you have something new to say.

**When they reply**

| They say | You say |
|---|---|
| "How much?" | "A one-page site is $950 and a full redesign is $1,950, both fixed. Which one fits depends on what you need, and I can tell you in 10 minutes. Does Thursday at 10 work?" |
| "Just send the notes" | Send them, then: "Want me to show you what the top one looks like fixed?" |
| "We have someone" | "Good to hear. Feel free to pass the notes on to them." |
| "No thanks" | "No problem, I won't email again." Mark `do_not_contact`. |

---

## Call script (2 to 3 minutes)

Most business-to-business sales calls are exempt from the US Do Not Call rules, but some states are stricter and many owners use a personal cell. **Ohio may require you to register and post a bond before you call. See `campaigns/plumbers-sunbury-ohio.md`.** Dial by hand, never use recorded messages, call in business hours, and stop if asked. Trades often pick up before 8:30 or after 4.

**Open**

> "Hi, is this {{first_name}}? It's {{your_name}} from Flip the Sign. You don't know me. I looked at {{business_name}}'s website on my phone and noticed something. Do you have a minute?"

*If not:* "No problem. Is later today or tomorrow morning better?"

**The observation**

> "{{Issue line, in your own words.}} Did you know it was doing that?"

Stop talking and let them answer.

**Questions: pick two or three**

1. "How do most new customers find you now?"
2. "When someone looks you up, what do you want them to do: call, book, or come in?"
3. "Who looks after the website at the moment?"
4. "Is it something you've been meaning to fix, or is it fine as it is?"

**Play it back**

> "So most of your work comes from {{their answer}}, and when those people check you out, they see {{issue}}. Have I got that right?"

**Ask for the walkthrough**

> "Here's what I'd suggest. Give me 10 minutes. I'll share my screen, show you what customers see, and show you the three things I'd fix. If you want help after that, I'll give you a fixed price. If not, you keep the notes. Would tomorrow at 9 or Thursday at 4 be better?"

**Lock it in**

> "Great, {{day}} at {{time}}. What's the best email for the invite? And will you be at a computer, or should I send pictures to your phone?"

Send the invite before you hang up, and check that it arrived.

**Pushback**

| They say | You say |
|---|---|
| "I get all my work by word of mouth." | "That's the best kind. Those people usually look you up before they call, so I want to show you what they find. Is Thursday OK?" |
| "I'm too busy." | "That's why it's 10 minutes. Is early morning or end of day easier?" |
| "I can't afford it." | "Understood. The walkthrough is free, and a couple of the fixes you could do yourself." |
| "My nephew does it." | "Great, bring them along. They can have the notes." |
| "How much?" | "$950 for one page, $1,950 for a full redesign. I'd rather look with you first, so I don't quote you the wrong one." |
| "Take me off your list." | "Done. Sorry to bother you." Mark `do_not_contact`. |

**Gatekeeper:** "Hi, I noticed a problem on your website and want to tell the right person. Who looks after that?"

**Voicemail (15 seconds):** "Hi {{first_name}}, {{your_name}} from Flip the Sign. I noticed {{issue}} on your website and have a quick fix to show you. I'll email you the details. My number is {{phone}}."

## What to track each week

Sent, replied, booked, showed up, quoted, won. After your first 100 emails:

- **Few replies:** change the trade or the issue line.
- **Replies but no bookings:** offer two exact times, not a link.
- **Bookings but no sales:** work on the walkthrough in `4-sales-flow.md`.
