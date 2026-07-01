# Local Phone Preview

This folder contains a simple PowerShell server to view the site from another device on the same Wi-Fi network.

## Run the server

1. Open PowerShell.
2. Change to this folder:
   ```powershell
   cd "c:\Users\jjosi\Desktop\New folder\assets\crudelabz"
   ```
3. Start the server:
   ```powershell
   .\serve.ps1
   ```

## Open on your phone

- Make sure your phone is on the same Wi-Fi network as this PC.
- In the phone browser, open the URL shown by the script, for example:
  `http://192.168.1.100:8000/`

## Notes

- If the page does not load, check your Windows firewall and allow incoming connections on port `8000`.
- Press `Ctrl+C` in PowerShell to stop the server.
