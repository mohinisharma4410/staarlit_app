# Phase 12: real "Active now" and typing, Likes you from a notification

| Feature | How it works |
|---|---|
| **Active now** | While the app is open, it writes `presence/{uid}.lastSeen` (server time) on open and every 2 minutes, and stops when backgrounded. "Active now" = seen in the last 5 minutes, re-checked every 30 s. Shown as a green dot in the chat list, "Active now" in the chat header, and a pill on the top deck card. |
| **Show when I'm active** | Privacy & safety switch (`users/{uid}.showActive`, default on). Off deletes your presence doc and also hides everyone else's from you, like "last seen" in messaging apps. |
| **Typing** | Typing writes `chats/{pairId}/typing/{uid}.at` at most every 3 s. It's cleared on send, on an empty box and on leaving the chat. The other side shows the dots for 6 s after the last signal, so they vanish if the phone goes quiet. Demo mode still fakes it between your message and the reply. |
| **Likes you push** | Tapping "Someone likes you" opens `/matches/likes` (the Likes you screen). |

Rules: `presence/{uid}` is owner-write (server time only) and readable when signed in. `chats/{pairId}/typing/{uid}` is members-only, and you can only write your own doc. Both are covered in `tests/rules`. Account deletion removes the presence doc.

Deploy: `firebase deploy --only firestore:rules` (no new functions).
