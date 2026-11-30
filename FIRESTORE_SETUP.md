# Firestore chat setup

Daily Tail chat now stores new messages in Firestore and listens for changes on
both the Flutter app and seller portal. Conversations are stored at
`shops/{shopId}/conversations/{buyerUid}`; messages are in that document's
`messages` subcollection. The conversation document stores the last message and
its timestamp so the inbox can sort newest-first.

## Enable and publish Firestore

1. In Firebase Console, open project `daily-tail-5c9ff` and create the default
   Cloud Firestore database. Choose a location close to your users; database
   location cannot be changed later.
2. From the project folder, sign in again if Firebase CLI asks:

   ```powershell
   firebase login --reauth
   ```

3. Publish the security rules and required inbox index:

   ```powershell
   firebase deploy --only firestore:rules,firestore:indexes --project daily-tail-5c9ff
   ```

## Allow a seller to receive and reply to chats

Each seller needs a membership record. In Firebase Console → Firestore Data,
create this path using that seller's Firebase Authentication UID and their shop
ID from the seller account:

```text
shops/{shopId}/members/{sellerFirebaseUid}
```

Set the document field `active` to the boolean `true`. For example, if the shop
ID is `daily-tail-haven`, use that exact document ID under `shops`. Do not let
clients create membership records; the rules intentionally deny client writes
to this collection.

The membership record gives that seller access only to conversations and
messages under their shop. Buyers can access only their own conversation. The
rules are in `firestore.rules` and the inbox index is in
`firestore.indexes.json`.
