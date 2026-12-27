# Wavelength VPN: Your Own Private VPN

A self-hosted VPN built with **WireGuard, Terraform (AWS EC2) and SwiftUI**. Run your own VPN servers in several regions and connect to them from a native iOS app — no third-party provider, no logs but your own.

![Project Colors Demo](.github/imgs/repo-img.png)

## Table of Contents

  - [About the Project](#about-the-project)
  - [Features](#features)
  - [Getting Started](#getting-started)
    - [Prerequisites](#prerequisites)
    - [Step 1 — Deploy the Servers](#step-1--deploy-the-servers)
    - [Step 2 — Set Up the iOS App](#step-2--set-up-the-ios-app)
    - [Step 3 — Register Your iPhone](#step-3--register-your-iphone)
    - [Step 4 — Verify the Connection](#step-4--verify-the-connection)
  - [Project Structure](#project-structure)
  - [Contributing](#contributing)
  - [License](#license)
  - [Support](#support)

## About the Project

Wavelength is a personal VPN that you own end to end. Terraform deploys a WireGuard server to AWS EC2 in each region you choose, and each server configures itself on first boot. The iOS app connects to them through a Packet Tunnel extension built on [WireGuardKit](https://github.com/WireGuard/wireguard-apple).

The iPhone generates its own WireGuard key, and the private key never leaves the device's Keychain. **Only your devices can connect, and your traffic only ever passes through servers you control.**

## Features

- Connect to WireGuard servers in several regions (Frankfurt, Paris, Tokyo and N. Virginia by default).
- Full tunnel: all IPv4 and IPv6 traffic and DNS go through the VPN, so nothing leaks outside it.
- Device key generated on the iPhone and stored in the Keychain.
- Live download and upload speed, ping and connection time on the dashboard.
- Ping for each server in the location list.
- Servers configure themselves on first boot, with automatic security updates.
- Infrastructure as code with Terraform, one reusable module per location.

## Getting Started

### Prerequisites

Before getting started, ensure you have the following installed:

- [Xcode 27+](https://developer.apple.com/xcode/)
- [Go](https://go.dev/) — `brew install go` (builds `wireguard-go` for the tunnel)
- [Terraform](https://developer.hashicorp.com/terraform) — `brew install terraform`
- [AWS CLI](https://aws.amazon.com/cli/) — `brew install awscli`

You will also need:

- An **AWS account**.
- An **Apple Developer account**, which the Network Extension and App Groups capabilities require.
- A **real iPhone**, because the iOS Simulator can't run packet tunnels.

### Step 1 — Deploy the Servers

1. **Clone the repository:**

```bash
git clone https://github.com/imseanconroy/wavelength-vpn.git
cd wavelength-vpn/infrastructure
```

2. **Configure Terraform variables:** Create `terraform.tfvars` (gitignored) and fill in your values:

```hcl
organisation_name = "yourname"
project_name      = "wavelength"
environment       = "production"

# Optional: choose your locations (defaults: de, fr, jp, us)
# vpn_locations = {
#   de = { region = "eu-central-1" }
# }
```

3. **Deploy the servers:**

```bash
terraform init
terraform plan
terraform apply
```

4. **Get each server's public IP:**

```bash
terraform output vpn_public_ips
```

Wait **3–5 minutes** for each server's first-boot script to finish.

5. **Get each server's public key:** Connect to each instance in the AWS console (**EC2 → Instances → select the server → Connect → EC2 Instance Connect**) and run:

```bash
sudo tail -5 /var/log/wireguard-setup.log   # last line: SERVER PUBLIC KEY: ...
sudo systemctl status wg-quick@wg0          # expect: active (exited)
sudo cat /etc/wireguard/server_public.key   # copy this
```

> **Note:** A server's public IP changes if the instance is stopped and started or replaced. If that happens, update its `endpoint` in the app (Step 2.2).

### Step 2 — Set Up the iOS App

1. **Open the project:**

```bash
open app/Wavelength.xcodeproj
```

2. **Add your servers:** Edit `app/Wavelength/Core/Configuration/ServerCatalog.swift` and add one entry per server, using the IP and key from Step 1:

```swift
VPNServer(
    id: "fra", city: "Frankfurt", country: "Germany", flag: "🇩🇪",
    endpoint: "203.0.113.10:51820",              // public IPv4 from Step 1.4
    publicKey: "SERVER_PUBLIC_KEY",              // from Step 1.5 (safe to embed)
    clientAddresses: ["10.8.0.3/32", "fd42:8::3/128"],
    dns: ["1.1.1.1", "1.0.0.1"]
),
```

`clientAddresses` is this iPhone's address inside the tunnel and must be unique among the server's peers. Use an IPv4 address for the endpoint, because ping only works with IPv4.

3. **Configure signing and bundle IDs:** Set your **Team** under *Signing & Capabilities* on the **Wavelength** and **WavelengthTunnel** targets. If you change the bundle IDs from `uk.co.imseanconroy.Wavelength`, update these to match:

| Setting | File | Value |
|---|---|---|
| `KeychainStore.accessGroup` | `app/Shared/KeychainStore.swift` | `group.<your bundle ID>` |
| `VPNManager.tunnelBundleID` | `app/Wavelength/Core/VPNManager.swift` | The **WavelengthTunnel** bundle ID |

4. **Add capabilities to both targets:** On **Wavelength** and **WavelengthTunnel**, use **+ Capability** to add:
   - **Network Extensions** → tick **Packet Tunnel**
   - **App Groups** → tick `group.<your bundle ID>`

5. **Add the WireGuardKit package:** **File → Add Package Dependencies…**, enter the URL below, set **Dependency Rule** to **Branch: `master`**, and add **WireGuardKit** to **WavelengthTunnel**:

```
https://github.com/ImSeanConroy/wireguard-apple
```

> **Note:** This fork adds two small build fixes. Upstream WireGuardKit doesn't build with current Xcode SDKs: its `Package.swift` declares tools version 5.3 but uses `.macOS(.v12)` / `.iOS(.v15)`, and `WireGuardKitC.h` is missing `#include <sys/types.h>`.

6. **Add the `wireguard-go` build target:** WireGuardKit needs a Go library that Xcode can't build by itself. Create it with **File → New → Target → Other → External Build System**, named `WireGuardGoBridgeiOS`, then configure it:

| Where | Setting | Value |
|---|---|---|
| Info | Build Tool | `/usr/bin/make` |
| Info | Arguments | `$(ACTION)` |
| Info | Directory | `$(BUILD_DIR)/../../SourcePackages/checkouts/wireguard-apple/Sources/WireGuardKitGo` |
| Build Settings (All) | Base SDK (`SDKROOT`) | `iOS` |
| Build Settings → + User-Defined | `PATH` | `$(PATH):/opt/homebrew/bin` |

Then on **WavelengthTunnel → Build Phases → Target Dependencies**, add `WireGuardGoBridgeiOS`.

7. **Build and run on your iPhone:** Select your iPhone as the run destination and press **⌘R**.

### Step 3 — Register Your iPhone

1. **Copy the device key:** In the app, tap the **key** icon (top right) → **Copy public key**.

2. **Add the iPhone as a peer on each server:** Connect with EC2 Instance Connect, replace `DEVICE_PUBLIC_KEY`, and use the same addresses as `clientAddresses` in Step 2.2:

```bash
sudo tee -a /etc/wireguard/wg0.conf >/dev/null <<'EOF'

[Peer]
# wavelength-app iphone
PublicKey  = DEVICE_PUBLIC_KEY
AllowedIPs = 10.8.0.3/32, fd42:8::3/128
EOF

sudo systemctl reload wg-quick@wg0
```

3. **Connect:** Pick a location in the app and tap the power button. The first time, iOS asks you to **Add VPN Configurations**: allow it.

### Step 4 — Verify the Connection

| Check | Where | Expected |
|---|---|---|
| Dashboard | Wavelength app | **Connected**, timer running, ping and speeds showing |
| Public IP | iPhone → `https://ifconfig.me` | The server's public IP |
| Handshake | Server → `sudo wg show` | Your peer with a recent handshake and RX/TX increasing |
| DNS leak | iPhone → `https://dnsleaktest.com` | Only Cloudflare resolvers |
| IPv6 leak | iPhone → `https://test-ipv6.com` | No IPv6 leak |

## Project Structure

```
wavelength-vpn/
├── app/                           # iOS app (Xcode project)
│   ├── Wavelength/                # SwiftUI app: dashboard, locations, device key
│   │   ├── App/                   # App entry point
│   │   ├── Core/                  # VPN manager, models, server catalog, security, theme
│   │   └── Features/              # Dashboard and settings screens
│   ├── WavelengthTunnel/          # Packet Tunnel extension running WireGuardKit
│   └── Shared/                    # Code used by both the app and the extension (Keychain, stats)
├── infrastructure/                # Terraform for the VPN servers
│   ├── modules/vpn-server/        # Security group and EC2 instance for one location
│   └── scripts/                   # First-boot WireGuard server setup
└── README.md                      # Project documentation
```

## Contributing

Contributions are welcome. Please open an issue or fork the repository, create a new branch (`feature/your-feature-name`) and submit a pull request for any enhancements or bug fixes.

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for information.

## Support

If you are having problems, please let me know by [raising a new issue](https://github.com/ImSeanConroy/wavelength-vpn/issues/new/choose).
