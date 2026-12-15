# Allow product browsing without login

`firestore.rules` in this folder is your ruleset with the catalog opened up for
signed-out visitors. The only lines changed vs. the version in the Firebase
Console:

```diff
 match /products/{productId} {
-  allow read: if isLoggedIn();
+  allow read: if true;
   allow create, update, delete: if isAdmin();
 }

 match /categories/{categoryId} {
-  allow read: if isLoggedIn();
+  allow read: if true;
   allow create, update, delete: if isAdmin();
 }

 match /banners/{bannerId} {
-  allow read: if isLoggedIn();
+  allow read: if true;
   allow create, update, delete: if isAdmin();
 }

 match /ad_banners/{adId} {
-  allow read: if isLoggedIn();
+  allow read: if true;
   allow create, update, delete: if isAdmin();
 }

 match /reviews/{reviewId} {
-  allow read: if isLoggedIn();
+  allow read: if true;
   allow create: if isLoggedIn() &&
     request.resource.data.userId == request.auth.uid;
   allow update, delete: if isOwner(resource.data.userId) || isAdmin();
 }
```

Everything else (users, orders, wishlists, wallets, coupons, notifications, ...)
is untouched, so writes and private data still require login.

## How to publish

1. Open Firebase Console → Firestore Database → Rules.
2. Replace the whole editor content with the contents of `firestore.rules`.
3. Click **Publish**. Wait a few seconds — rules take up to a minute to apply.
4. Open the app in a private/incognito window (signed out). The home page
   products, categories, banners and ad banners must load.

If products still don't appear while signed out, check the browser console: a
`permission-denied` for a collection not listed above means that collection also
needs a public `read`; any other error (empty collection, index) is a data issue,
not a rules issue.
