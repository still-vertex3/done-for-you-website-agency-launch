# Lead research

## Who to target

Start with **one trade in one city**. Your emails get sharper and you can reuse parts of each build.

| Priority | Trades | Why |
|---|---|---|
| First | Plumbers, electricians, HVAC, roofers, garage doors, tree service | One job can cover the site, and customers search in a hurry |
| Second | Landscapers, cleaners, movers, auto repair, painters | Plenty of them, many with weak sites |
| Third | Salons, barbers, dog groomers, dentists, accountants | Worth it, but many rely on booking platforms |
| Avoid at first | Restaurants, online stores, franchises | Thin margins, complex needs, or no local control |

A good lead has recent reviews, looks busy, is owner-run, and has a problem you can see in under a minute.

## Searches to paste

Replace `plumber` and `Tulsa`. For Sunbury, Ohio, use the ready-made list in `campaigns/plumbers-sunbury-ohio.md`.

### No website: Google Maps

    plumber near Tulsa OK
    plumber Broken Arrow OK
    emergency plumber Tulsa

Open each listing. If there's no **Website** button, it's a lead. Scroll past the first 20 results, because the best-ranked businesses usually have sites. Repeat for each suburb. Google the business name before recording "no site", since some just never linked it.

### Only on social media or a free page

    site:facebook.com "plumber" "Tulsa"
    site:facebook.com "Tulsa" "plumbing" "call or text"
    site:instagram.com "Tulsa" "landscaping" "DM for quote"
    site:business.site "Tulsa" plumber
    site:wixsite.com "Tulsa" plumber
    site:weebly.com "Tulsa" plumber
    site:godaddysites.com "Tulsa" plumber

Google closed its free `business.site` pages in 2024. Anyone still printing that address has a dead link.

### Outdated sites

    plumber Tulsa "copyright 2014"
    plumber Tulsa "© 2012"
    "Tulsa" plumbing "best viewed in"
    "Tulsa" plumbing "under construction"
    "Tulsa" plumbing "website coming soon"
    "Tulsa" plumbing inurl:index.html
    "Tulsa" plumbing intitle:"home page"
    "Tulsa" plumbing "lorem ipsum"

Search engines treat these loosely, so open each result to confirm.

### Finding the owner

    "Business Name" Tulsa owner
    "Business Name" "owner" site:linkedin.com
    "Business Name" site:bbb.org

Owners often sign their replies to Google reviews.

## Directories

| Source | What it's good for |
|---|---|
| Google Maps | Best first stop: reviews, phone, missing website button |
| Better Business Bureau (bbb.org) | Often names the owner or manager |
| Local chamber of commerce directory | Real, active, reachable businesses. Search `Tulsa chamber of commerce member directory` |
| State contractor licensing board | Licensed trades, often with the licensee's name |
| State business register | Newly formed companies, which often have no site yet |
| Yelp, Yellow Pages, Angi, Thumbtack | Long lists by trade. Many profiles have no website link |
| Nextdoor and local Facebook groups | Who neighbors actually recommend |
| Downtown or Main Street association | Shops and salons |
| Trucks, yard signs, flyers | Photograph them. No web address on the truck is a strong lead |

Browse these by hand. Google's Maps terms restrict scraping and storing its data, and most directories have similar rules. Take contact details from the business's own site, page or signage where you can.

## The two-minute check

1. Open the site on your phone, off wifi. Count the seconds until you can read it.
2. Can you read it without zooming? Does tapping the number dial it?
3. Tap every menu link and the contact page.
4. Run it through pagespeed.web.dev on the Mobile tab. Write down the score.
5. Take a screenshot on your phone. You'll use it in the email and the walkthrough.

## Filling in `leads/my-leads.csv`

| Column | What to enter |
|---|---|
| `business_name` | As it appears on their sign |
| `category` | One fixed word per trade: `plumber`, `hvac`, `salon` |
| `city` | City and state |
| `website_url` | Full address, or blank if none |
| `issue_observed` | `no site`, `slow`, `not mobile-friendly` or `broken links`. For more than one, separate with a semicolon and put the worst first |
| `contact_name` | Owner, if you're sure. Otherwise blank |
| `email` | One they publish. Don't guess addresses |
| `phone` | Main business line |
| `outreach_status` | One status below |

**Statuses:** `new` → `emailed_1` → `emailed_2` → `emailed_3` → `replied` → `booked` → `quoted` → `won` or `lost`. Also `called`, `not_now` and `do_not_contact`.

Add the date so you know who's due: `emailed_1 2027-01-11`. Never delete a `do_not_contact` row, as it's what stops you contacting them again.

**Example row** (made up):

    Hargrove Plumbing,plumber,"Tulsa, OK",http://example.com,not mobile-friendly; broken links,Dana Hargrove,dana@example.com,555-0142,new

## Weekly target to start

50 checked leads, in two sessions of about two hours each. Skip anyone without a problem you can describe in one sentence.
