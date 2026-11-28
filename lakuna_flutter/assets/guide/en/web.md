# Web version

The **Lakuna web version** is the same Lakuna app, opened in a browser on a computer or phone. Owners can follow the [All-outlet dashboard](dashboard), reports, stock, purchases, and store settings from anywhere. Data stays in sync with the cashier devices through the [hosted version](hosting) server.

![Web version sign-in page.](web)

## What you need

- The store already uses the [hosted version](hosting).
- The web address: the server address followed by `/app/`, e.g. `https://sync.tokoanda.id/app/`. Opening the server address without `/app/` also takes you there.
- A recent browser: Chrome, Edge, Firefox, or Safari. Private (incognito) mode does not work because store data is kept in the browser.
- An authenticator app on your phone, e.g. Google Authenticator, Microsoft Authenticator, or Aegis.

## Turning on 2-step verification

Owner web sign-in requires 2-step verification. Turn it on once from the cashier app:

1. Open **Settings › Hosted version**. On the **2-step verification** row, press **Turn on**.
2. Enter your PIN, then the email and password of the owner account on the server.
3. Scan the QR code with the authenticator app. Can't scan? Type the text key shown below it.
4. Type the 6-digit code from the authenticator app, then press **Next**.
5. Save the **8 backup codes**. Each code works once if you lose the authenticator phone. They are shown only once: press **Copy all** or write them down, then **I've saved them**.

> [!warning] If you lose the authenticator phone and have no backup codes left, ask the server admin to remove 2-step verification from your account, then turn it on again from step 1.

## Signing in from a browser

1. Open the web address.
2. Fill in the owner account **Email** and **Password**. Keep **Remember this device for 30 days** ticked on your own computer; without it the session ends after 12 hours.
3. Press **Sign in**, then type the 6 digits from the authenticator app (or one backup code) and press **Verify**. If the account owns more than one store, pick the **Store** first.
4. *Preparing store data*: the data is pulled into the browser. If the tab closes, it continues when the page is opened again.
5. Pick the outlet in the top bar if the store has more than one. Stock, reports, and purchases follow the selected outlet.

Forgot your password? Press **Forgot password?**, type the code from the email, then the new password twice.

Other staff (e.g. a back-office computer) can sign in without the owner account: press **Use a pairing code** on the sign-in page and paste a pairing code from **Settings › Hosted version** in the cashier app.

## How it differs from the cashier app

- There are no **Cashier**, **Tables**, and **Cash session** menus: sales are still recorded on the cashier devices.
- Lakuna opens in only one tab per browser. If *Lakuna is already open in another tab* appears, use that tab.
- Press **Sign out** in the top bar when you are done on a shared computer. Changes are sent to the server first, then the store data is removed from the browser.

> [!note] Closing the tab or reloading the page while changes are still unsent shows a browser warning. Wait until the sync status in the top bar shows synced.
