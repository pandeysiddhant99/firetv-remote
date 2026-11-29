# Instant Remote Pro — Cloud APK Build

Upload the contents of this folder to a new GitHub repository to automatically compile `app-release.apk` in the cloud using GitHub Actions.

## How to Get Your APK (No Local Setup Needed)
1. Create a new empty repository on [GitHub](https://github.com/new) (public or private).
2. Unzip `instant_remote_pro_github.zip` on your computer.
3. Upload **all** files inside the unzipped folder to your repo, including the hidden `.github/workflows/build-apk.yml` file:
   - **Windows File Explorer**: Enable **View → Show → Hidden items** before dragging files into GitHub.
   - **macOS Finder**: Press **Cmd + Shift + .** to reveal `.github` before dragging files into GitHub.
   - *(Or push with Git: `git init && git add . && git commit -m "init" && git branch -M main && git remote add origin <repo-url> && git push -u origin main`.)*
4. Open your repo's **Actions** tab, click the **Build Android APK** run, wait ~3 minutes for it to finish, and download **`instant-remote-pro-apk`** under **Artifacts**.
5. Unzip the downloaded artifact on your Android phone and tap `app-release.apk` to install.

## Connect to Fire TV Stick Lite
1. On your Fire TV, turn on **Settings → My Fire TV → Developer Options → ADB Debugging**. *(If Developer Options is hidden, go to **About → Fire TV Stick Lite** and press the center button 7 times.)*
2. Find the TV's IP address under **Settings → My Fire TV → About → Network**.
3. Open **Instant Remote Pro** on your phone (same Wi-Fi), enter the IP, tap the lightning icon, and accept the **Allow ADB debugging** prompt on your TV.
