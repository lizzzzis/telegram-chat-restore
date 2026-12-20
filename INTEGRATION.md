# Implementation and production boundary

## What runs here

Each app instance has an in-memory service with two independent sample history arrays. In the interactive demo, a role switcher selects one participant at a time. In the paired recording, each simulator keeps its own role. A local relay delivers fixed fixture events after the other phone acts. It sends no chat data. This recording setup cannot authorize a production request. Reset creates a synthetic chat, deletes Alice’s copy, clears the five-second undo buffer and then delivers three new messages. The request prompt depends on Alice’s deletion marker. No text classifier or keyword matching is involved. Both sides can continue sending messages.

The state machine follows intact → undo → deleted → pending. Undo returns to intact. A pending request can become approved, declined, cancelled, expired or unavailable. Deletion for both makes a request unavailable. Each test run starts with a fresh local state. After a successful local commit the UI masks only restored rows. A Metal shader samples each row, then animates colored points into the final texture from bottom to top. The pin and receipt appear after the reveal. Reduce Motion uses a short fade. Animation time is independent of the number of archived rows.

### Full-history consent

- Alice can request and cancel. Jane can review, approve or decline. Review and dismissal never approve. The card has no close button. A request expires after 24 hours.
- The summary is computed from ordinary rows Alice deleted, still present for Jane and missing from Alice’s current history. It contains a date range, count, media flags, request ID, recipient and revision. No selected IDs are accepted by the approval method.
- Approval recomputes the summary. If any older eligible message has changed or disappeared, the old confirmation fails. A new review is required. An empty set cannot be approved. Concurrent new messages remain outside the scope.
- A single commit merges all eligible rows in chronological ID order and verifies uniqueness. The original sender, dates, caption, photo, voice note and pin survive. Jane’s history is unchanged. Repeating an earlier confirmation fails.
- Secret chats, groups, revoked messages, protected and ephemeral content are excluded. This concept does not recreate a message deleted for both. It does not expose a chat archive to Alice before consent.

## What Telegram would have to provide

The patch adds a debug simulator entry to ChatListUI. It presents a self-contained SwiftUI prototype with local data. No production transport, permissions, server-side storage, account recovery, encryption or cross-device synchronization is implemented.

For a real implementation, first decide whether deletion semantics allow a new consent-based grant. Review privacy, blocking, retention, abuse prevention and rate limits. Deletion for both must remain final. Any minimal marker for one-sided deletion would need a defined lifetime and privacy review. It should never contain a second hidden copy of the deleted text.

The server would bind a single request to authenticated participants, an eligible direct chat and a fixed pre-deletion boundary. It would return a compact summary to the approver and recheck the same scope on commit. Rejection, cancellation, blocking, changes in eligibility or expiry must invalidate approval. Success should grant the entire eligible scope once. For long chats the server can commit a single versioned visibility change, then deliver pages of message IDs and fetch media on demand. Clients should resume by cursor, merge by canonical message ID, preserve current drafts and suppress old notifications. Separate idempotent completion from the device’s loading animation.
