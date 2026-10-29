# Reverse Proxy Notes

## 1. Purpose of the document

This document fixes the compression by reverse proxy for the local infrastructure of personal pet projects.

Main issues:

- Why do you need Caddy;
- Does it work locally;
- How to give access from the outside, if the house is not white IP;
- What resources do VPS need;
- that it is safe to publish outdoors;
- Where to start when it comes to setting up.

## 2. What is reverse proxy in this scheme

Reverse proxy is the front door to multiple services.

Non-reverse proxy services are usually available on different ports:

```text
Forgejo      -> http://server:3000
Jenkins      -> http://server:8080
Pet project  -> http://server:18080
Plane        -> http://server:3001
```

These are architectural examples, not automatic room reservations [register of infrastructure ports](Ports.md).

It's uncomfortable:

- You need to remember the ports;
- Each service sticks out separately;
- It is more difficult to manage access;
- more difficult to connect HTTPS;
- It is more difficult to transfer services between containers and the host.

With reverse proxy, you can make normal addresses:

```text
git.local      -> Forgejo
ci.local       -> Jenkins
app1.local     -> pet project 1
app2.local     -> pet project 2
tracker.local  -> Plane
```

Or for external access:

```text
git.example.com      -> Forgejo
ci.example.com       -> Jenkins
app1.example.com     -> pet project 1
app2.example.com     -> pet project 2
tracker.example.com  -> Plane
```

## 3. Why do you need Caddy

Recommended reverse proxy: `Caddy`.

Caddy's for:

- routing HTTP/HTTPS requests to the right services;
- A single entry point instead of a set of ports;
- normal names instead of `192.168.100.220:3000`;
- Automatic HTTPS for real domains;
- Isolation of services within the Docker network;
- A simple and readable config.

Minimum example of Caddyfile:

```text
git.local {
    reverse_proxy forgejo:3000
}

ci.local {
    reverse_proxy jenkins:8080
}

app1.local {
    reverse_proxy project1:8080
}
```

In this scheme, Caddy is a small router for HTTP traffic, which consumes almost no resources, but makes the infrastructure much clearer.

## 4. Local work without the Internet

Caddy can work entirely locally.

The Internet is not required unless you need public domains and automatic Let’s Encrypt certificates.

Local diagram:

```text
Browser / workstation
  |
  v
http://app1.local
  |
  v
Caddy laptop
  |
  v
project container
```

Examples of local addresses:

```text
http://git.local
http://ci.local
http://app1.local
http://tracker.local
```

Names can be configured through:

- local DNS on the router;
- Pi-hole or AdGuard Home;
- `/etc/hosts` on Linux/macOS;
- `C:\Windows\System32\drivers\etc\hosts` on Windows.

It's enough to start:

```text
field-net + Caddy + HTTP + local names
```

HTTPS can be added locally later if the need arises.

## 5. Local HTTPS

If everything works only on a local network, there are several options:

```text
1. Leave HTTP inside
2. Use it self-signed certificates
3. Use the local CA
4. Using a Real Domain, but direct it to the local IP
```

At the first stage, it is better not to complicate and start with HTTP in the local network.

When the need arises for HTTPS:

- For public domains, Caddy can obtain Let’s Encrypt certificates;
- Local CA can be used for local names, but this requires trusting the certificate on client machines;
- For personal use, it is often easier to open a service through a VPN rather than dealing with local certificates.

## 6. If there's no white IP

If there is no white IP at home, external access is still possible.

Idea:

```text
Internet
  |
  v
VPS with public IP
  |
  | WireGuard / Tailscale / SSH tunnel / FRP / Cloudflare Tunnel
  v
Home laptop server
  |
  ├─ Forgejo
  ├─ Jenkins
  ├─ pet projects
  └─ Plane
```

The laptop itself establishes an outgoing connection to the VPS:

- White IP is not required at home;
- port transfer on the home router is not necessary;
- The home server stays with the NAT;
- Only the VPS looks out.

## 7. Recommended external scheme

The healthiest option:

```text
VPS:
  Caddy
  WireGuard server
  firewall

Laptop:
  WireGuard client
  field-service
  Caddy, locally routing
```

Request stream:

```text
https://app1.example.com
  -> VPS Caddy
  -> WireGuard tunnel
  -> laptop:app1
```

Logical diagram:

```text
Internet
  |
  v
VPS Caddy :443
  |
  v
WireGuard tunnel
  |
  v
Laptop Caddy or direct Docker service
  |
  v
Pet project
```

In this architecture:

- The VPS is a public door;
- The laptop remains the place where data and computing live;
- A powerful server is not needed in the cloud;
- The lack of a white IP home is no longer a problem.

## 8. Tunnel options

### 8.1. WireGuard

Recommended option.

Pros:

- fast;
- simple;
- reliable;
- controlled;
- without dependence on SaaS;
- Good for a permanent tunnel VPS -> laptop.

Cons:

- You need to deal with the keys and routing once;
- You need to carefully set up the firewall.

### 8.2. Tailscale

Convenient option on top of WireGuard.

Pros:

- Easy to enter;
- less manual network settings;
- It's convenient for personal devices.

Cons:

- Dependence on external service;
- A completely independent infrastructure is less clean.

### 8.3. SSH reverse tunnel

Good for a quick prototype.

Pros:

- lift up quickly;
- There is SSH almost everywhere;
- It's easy to test an idea.

Cons:

- It is less beautiful as a permanent infrastructure;
- The stability of the tunnel must be monitored;
- It is more difficult to scale to multiple services.

### 8.4. FRP / rathole

Specialized tools for reverse proxy via NAT.

Pros:

- are made specifically for such scenarios;
- flexible;
- You can publish several services.

Cons:

- There is another layer that needs to be studied and maintained.

### 8.5. Cloudflare Tunnel

It is a very convenient option without white IP.

Pros:

- Quickly;
- no need for VPS;
- There is no need for port transfer;
- It's easy to connect the domain.

Cons:

- The external entrance is via Cloudflare;
- Dependence on Cloudflare;
- Not everyone is in control of the model.

## 9. VPS resources

For the scheme `VPS as public door + tunnel to laptop` Resources are scarce.

Minimum:

```text
1 vCPU
512 MB RAM
10-20 GB SSD
IPv4
Linux
```

Comfortable minimum:

```text
1 vCPU
1 GB RAM
20-30 GB SSD
1 TB traffic/month more
```

Such a VPS keeps quiet:

```text
Caddy
WireGuard
firewall
fail2ban
logic
multiple domains
```

Expected load:

```text
RAM idle: 100-300 MB
RAM beneath Caddy + WireGuard: 200-500 MB
CPU idle: nearly 0
Disk: 5-10 GB system + logic
```

The main resource of VPS is not CPU or RAM, but traffic.

For a single user and infrequent external access is usually enough:

```text
100-300 GB/month
```

If the tariff gives 1 TB/month, this will be enough for:

- access to analytics;
- Forgejo UI;
- Rarely downloading files;
- Demonstrating to a friend;
- personal remote access.

Don't drive through a VPS:

- Regular cloud backups, if you can send them from your laptop directly to S3/B2/R2;
- Large Docker images;
- heavy CI artifacts;
- Unnecessarily, bulk data transfer.

## 10. What can I publish out there

It is safer to start with a minimum set.

It can be published:

```text
app1.example.com
```

Publish carefully:

```text
git.example.com
```

Forgejo is required to:

- strong password;
- 2FA, if available;
- SSH keys instead of password auth;
- closed registration;
- Regular updates.

It is better not to publish directly:

```text
ci.example.com
tracker.example.com
admin panels
```

It's better to keep them:

- VPN only;
- for basic auth;
- for allowlist;
- Or just locally.

Never publish outside:

```text
PostgreSQL
Docker socket
Jenkins agents/executors
internal service ports
metrics endpoints without auth
```

## 11. Caddy on VPS and Caddy on laptop

There are two approaches.

### 11.1. One Caddy on VPS only

VPS Caddy immediately proxies into specific laptop services via WireGuard IP.

Example:

```text
app1.example.com {
    reverse_proxy 10.8.0.2:8080
}

git.example.com {
    reverse_proxy 10.8.0.2:3000
}
```

Pros:

- Fewer layers;
- Understandable external entry point.

Cons:

- VPS-configuration must know the internal ports of services;
- Local routing and external routing are mixed.

### 11.2. Caddy on VPS + Caddy on Laptop

VPS Caddy proxies on the Caddy laptop, and Caddy laptop is already bred on services.

Example:

```text
Internet
  -> VPS Caddy
  -> laptop Caddy over WireGuard
  -> app / forgejo / ci
```

Pros:

- Local routing remains on the laptop;
- It is easier to move services inside Docker;
- The VPS becomes a thin outer door.

Cons:

- one more layer;
- You need to pass the headers carefully.

To start with the local infrastructure, it is convenient to first raise the Caddy on your laptop. When you need external access, add VPS Caddy and WireGuard.

## 12. Basic security headsers and proxy headsers

When proxing, it is important to convey real headlines.

Caddy usually does a lot of things on its own, but keep in mind:

```text
X-Forwarded-For
X-Forwarded-Proto
Host
```

The application may need to know the external URL:

```text
APP_PUBLIC_URL=https://app1.example.com
FORGEJO_ROOT_URL=https://git.example.com
JENKINS_URL=https://ci.example.com
```

If this is not configured, the service can generate links to an internal port or HTTP instead of HTTPS.

## 13. Start-up procedure for implementation

### Step 1: Local Caddy

Pick up Caddy on your laptop and give out local addresses:

```text
git.local
ci.local
app1.local
tracker.local
```

You can use HTTP first.

### Step 2: Local names

Configure local DNS or hosts entries.

Check that the workstation opens:

```text
http://app1.local
http://git.local
```

### Step 3: Close the excess ports

Make sure that only the necessary entrances are available.

Perfect:

```text
80/443 -> Caddy
22     -> SSH, preferably only from the local network/VPN
```

Let the services themselves listen inside the Docker network or only on the localhost.

### Step 4: Add VPS if external access is required

Put it on the VPS:

```text
Caddy
WireGuard
firewall
fail2ban
```

Configure the WireGuard client on the laptop.

### Step 5: Link the domain

DNS:

```text
app1.example.com -> VPS public IP
git.example.com -> VPS public IP
```

Caddy on a VPS will receive HTTPS certificates if the domain is public and DNS points to VPS.

### Step 6: Open only the right things out

Only the appendix should be placed first outside:

```text
app1.example.com
```

Forgejo, CI and tracker leave locally or only via VPN until there is a reason to publish them.

## 14. Minimum target option

For the current local pet-project platform, the following logic is sufficient:

```text
Local only:
  Laptop Caddy
  app1.local
  app2.local
  git.local
  ci.local

External later:
  Small VPS
  WireGuard tunnel
  VPS Caddy
  app1.example.com
```

A VPS is not a place for computing, but a public door.

The laptop remains the main server:

```text
data
PostgreSQL
Forgejo
CI
pet projects
project data
```

## 15. Brief conclusion

Caddy is used to turn a set of ports into clear addresses.

It works locally without the Internet.

If there is no white IP, external access can be done through:

```text
VPS + WireGuard + Caddy
```

VPS resources are minimal:

```text
1 vCPU
1 GB RAM
20-30 GB SSD
1 TB traffic/month
```

Recommended start:

```text
1. Lift up Caddy locally
2. Set up app1.local / git.local / ci.local
3. Leave everything on the local network
4. add on VPS + WireGuard, If you need external access
```
