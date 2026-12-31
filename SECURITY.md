# Security

## Reporting

Found something? Email **info@jaybulb.com**. Don't open a public issue for anything exploitable.

You'll hear back within a week. This is a solo side project. No bounty, no SLA, just a reply.

## Supported versions

The deployed version and the tip of `main`. Nothing else.

## What keeps you safe

Reading needs no account and sets no cookie. Signed out, highlights, bookmarks, notes and the reading plan stay in the browser.

Signing in on the web is optional. It uses the login shared by the jaybulb.com apps (api.jaybulb.com) and saves those four things there, each readable only by its owner. Sign in with Apple and Google carry a one-time nonce, so a copied token is refused. The session is kept in local storage.

The passage you type stays in the page. Everything shown from it, and from your notes, is escaped. The only outside scripts are Cloudflare's cookieless visit counter and Apple's and Google's sign-in, which load when you open the sign-in sheet.
