# qBit Control

A qBittorrent plugin for **DMS / Dux Shell**. Monitor and manage your transfers directly from the bar.

## Features

- Live download/upload speeds, seeding activity, progress, ETA and completion notifications.
- Search, filter and sort torrents; inspect peers, trackers, files and transfer details.
- Start/stop transfers, add magnet links or `.torrent` files, and manage file priorities.
- Adjust bandwidth and seeding limits, rename or move torrents, and remove them with confirmation.
- Local or remote qBittorrent connections, with optional password storage in the system keyring.

## Requirements

- DMS / Dux **2.0+**, qBittorrent **4.6+ or 5.x**, and Python **3.10+**.
- `secret-tool` (libsecret), plus an unlocked system keyring for remembered passwords.

## Setup
<<<<<<< HEAD
1. Run `dms restart`, enable **qBit Control** in Settings → Plugins, and add it to your bar.
2. In qBittorrent, enable **Tools → Options → Web UI → Web User Interface**.
3. Open the widget's **Connection** tab, enter the WebUI address (usually `http://127.0.0.1:8080`), username and password, then click **Connect & save**.
=======

1. Enable **qBit Control** in Settings → Plugins, and add it to your bar.
2. In qBittorrent, enable **Tools → Options → Web UI → Web User Interface**.
3. Open the widget's **Connection** tab, enter the WebUI address (usually `http://127.0.0.1:8080`), username and password, then click **Connect & save**.

Enable **Remember password in system keyring** to reconnect after DMS restarts. Use HTTPS for remote servers.
>>>>>>> 7af5708 (keyring(secret-tool) issue fixed)

## Screenshots

### Overview

![Overview with live speeds, activity graph and transfer totals](assets/overview.png)

### Torrents

![Torrent list with search, filters, progress and transfer controls](assets/torrents.png)

### Details

![Torrent details with seeds, leechers, ratio and transfer information](assets/details.png)

## License

[MIT](LICENSE)
