# Infrastructure port registry

A concise source of truth for ports on the laptop `elitebook-server`. The detailed configuration of each service remains in its own instructions.

Current server LAN IP: `192.168.100.220`. If the address changes, update at the same time `.env` services and this registry.

## Approved assignments

| Service | Access from a host or LAN | Inside the container | Access scope | Status | Purpose |
|---|---:|---:|---|---|---|
| Fedora SSH | `22/tcp` | — | LAN; future LAN/VPN | active | Server administration |
| GitLab Web | `192.168.100.220:8929/tcp` | `8929/tcp` | LAN; later via Caddy | being introduced | Web UI and GitLab API |
| GitLab SSH | `192.168.100.220:2424/tcp` | `22/tcp` | LAN | being introduced | Git over SSH; port included in GitLab clone URL |
| Forgejo Web | `192.168.100.220:3000/tcp` | `3000/tcp` | LAN | legacy, pending removal or replacement | The old Web UI at the time of migration to GitLab |
| Forgejo SSH | `192.168.100.220:2222/tcp` | `22/tcp` | LAN | legacy, pending removal or replacement | Git over SSH at the time of migration |
| Jenkins Web | `192.168.100.220:8080/tcp` | `8080/tcp` | LAN | legacy, pending removal or replacement | Old CI/CD at the time of pipeline transfer to GitLab CI/CD |
| SonarQube Web | `192.168.100.220:9000/tcp` | `9000/tcp` | LAN; later via Caddy | reserved | Web UI, API and Acceptance of Analysis Results from CI Jobs |
| Plane Web | `0.0.0.0:3001/tcp` | `80/tcp` | only a trusted firewalld LAN zone; later via Caddy | Approved, not deployed | Web UI and API task tracker; official Compose proxy published in host mode |
| Plane HTTPS | `0.0.0.0:3443/tcp` | `443/tcp` | Firewall closed in the first phase | reserved | Reserved for Plane’s built-in proxy; the first stage uses HTTP `3001` |
| postgres-main | `192.168.100.220:15432/tcp` | `5432/tcp` | LAN | active | pgAdmin and other external PostgreSQL clients |
| postgres-main | not published separately | `postgres-main:5432` | internal Docker network `infrastructure` | active | Container applications with separate roles and databases |

The target client SSH URL GitLab has the appearance `ssh://git@192.168.100.220:2424/OWNER/REPOSITORY.git`. Before the migration is completed, the old Forgejo URL `ssh://git@192.168.100.220:2222/OWNER/REPOSITORY.git` The choice of individual keys for the user remains available `git` Configured according to the appropriate instructions of the services.

Self-managed GitLab Runner does not require an incoming host port: Runner itself establishes an outbound connection to GitLab.Build container ports are added only when a specific pipeline or application is needed.

## It's already taken outside the current instructions

These services are outside the scope of the current setup, but occupy host ports and should be considered when selecting new assignments.

| Service | Host binding | Container port | Note |
|---|---:|---:|---|
| dev-postgres | `0.0.0.0:15000/tcp` | `5432/tcp` | Existing separate PostgreSQL |
| pgAdmin | `0.0.0.0:15100/tcp` | `80/tcp` | Existing separate pgAdmin |

Linking to `0.0.0.0` It means listening to all the host's IPv4 interfaces, and changing these two existing services is not part of the current instructions.

## Planned ports

Lines in this section are not considered a final reservation until the instructions and the Compose configuration of the respective service are available.

| Service | Intended port | Status |
|---|---:|---|
| Caddy HTTP | `80/tcp` | plan |
| Caddy HTTPS | `443/tcp` | plan |
| Pet project web | `18080/tcp` | Architectural example, not approved |

Once Caddy is implemented, direct LAN access to the application web ports may be closed, in which case the approved appointments section will remain in the Approved Assignments section `80/443` For Caddy, internal service ports will only be available through Docker networks.

Git-over-SSH is not proxed by Caddy's usual HTTP configuration.GitLab port `2424/tcp` It will remain separate until another decision is made for the SSH.

## Rules of conduct

1. Before assigning a new host port, check this file, `docker ps` and `sudo ss -lntp`.
2. Specify host binding and container port separately: `HOST_IP:HOST_PORT -> CONTAINER_PORT`.
3. For LAN services, link a port to a specific LAN IP, not to a specific LAN `0.0.0.0`, Unless there is a reason to do otherwise.
4. Do not consider the port number as a means of protection; the access area is specified by the anchor address, Docker networks, firewall and authentication.
5. Do not configure port forwarding on a home router without a separate decision to publish the service on the Internet.
6. When you add or delete a publication, update this registry at the same time as the service instruction.
7. Architectural examples do not automatically reserve a port.

## Related instructions

- [Fedora: The initial setup](preparation/0-server-initial/Fedora%20commands.md)
- [postgres-main](preparation/0-server-initial/Postgres-main.md)
- [Forgejo — deprecated](preparation/1-git-repository/%5BDeprecated%5D%20Forgejo.md)
- [GitLab](preparation/1-git-repository/GitLab.md)
- [Jenkins — legacy](preparation/2-cicd/%5BDeprecated%5D%20Jenkins/Jenkins.md)
- [SonarQube](preparation/3-sonarqube/SonarQube.md)
- [CI/CD integration — deprecated](preparation/4-ci-cd-integration/%5BDeprecated%5D%20Jenkins%20-%20CI-CD-integration.md)
- [Plane](preparation/5-task-tracking/Plane.md)
- [Plane MCP](preparation/5-task-tracking/Plane-MCP.md)
- [Reverse proxy](Reverse-proxy.md)
