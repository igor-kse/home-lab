# Local Pet Projects: Environment Architecture

## 1. Purpose of the document

This document describes a local development, assembly, deploying and tracking environment for a set of personal local pet projects.

The goal is to quickly understand what products are needed around 5-7 pet projects, for which everyone is responsible, which option should be taken at the start and which more difficult decisions should not be dragged into the infrastructure.

The context:

- Projects will spin locally on a separate notebook under Fedora headless;
- Iron: Intel Core Ultra 155H, 64 GB DDR5;
- PostgreSQL, Forgejo, Jenkins and SonarQube have been previously prepared; the target scheme migrates to GitLab CE and GitLab Runner;
- Scenario - personal development, experiments with agents, CI / CD-practice and local deployment of several projects;
- Simplicity, locality, comprehensibility and low maintenance cost are important.

## 2. Summary of products

### 2.1. Git repository / code hosting

To store code, change history, branches and code review, you need a local Git server.

Recommended product: `GitLab Community Edition`.

GitLab CE is a self-hosted Git-platform with the usual interface of repositories, merge requests, issues, milestones, package/container registry, environments and built-in GitLab CI/CD. For the current owner of the GitLab stand, Forgejo/Gitea is familiar with workflows and visual language.

GitLab is heavier than lightweight Git servers and requires more attention to updates and backup/restore. On an existing laptop with 64 GB RAM, this load is acceptable, opting for a seamless and familiar developer experience, as well as practices with the sought-after GitLab ecosystem.

Forgejo and Gitea remain easy alternatives if resources or ease of maintenance become more important than integrated UX.

### 2.2. CI/CD

CI/CD service is needed to automatically start checks, assembly and deploy.

Recommended components: `GitLab CI/CD` and self-managed `GitLab Runner`.

GitLab Stores Pipeline Logic `.gitlab-ci.yml`, creates jobs by push, merge request, tag, schedule or manual start. GitLab Runner is a standalone performer who picks jobs and performs tests, Gradle/Node builds, SonarQube analysis, Docker build and deploy `concurrent = 1`.

Jenkins is already familiar to the owner of the stand for a commercial project, and in the current local scheme have already been worked out `Jenkinsfile`, controller/agent, SonarQube Quality Gate and rollback deploy. The switch to GitLab CI/CD was chosen not because Jenkins was no longer useful, but to master the second-demanded CI/CD model and expand practical horizons.

Older Jenkins pipelines should be kept as reference for the duration of the migration, but do not keep Jenkins and GitLab CI permanently as two equal pipelines for the same project.

### 2.3. Runtime / deployment

To run the application and auxiliary services, you need a simple layer of deploy.

The recommended approach: `Docker Compose` Docker restart policy.

Docker Compose describes application services in one file: backend, frontend, worker, PostgreSQL, reverse proxy, possibly Redis `docker.service`, The permanent containers are used `restart: unless-stopped`. A separate systemd unit on top of the Compose is needed only with additional startup logic; they should not duplicate restart policy unnecessarily.

Relevant destinations of host and container ports are collected in [register of infrastructure ports](Ports.md).

Why not Kubernetes at the start:

Kubernetes solves the problem of orchestrating many services and environments. For one headless laptop and a personal set of pet projects, it is unnecessary complexity.

### 2.4. Reverse proxy

To access services at normal addresses, you need a reverse proxy.

Recommended product: `Caddy`.

Caddy takes HTTP/HTTPS requests and directs them to the right service: pet project, GitLab or tracker. It has a simple config and good TLS automation if you need an external domain later.

Alternative: `Traefik`.

Traefik is convenient when there are many containers and you want routes to be configured through labels in Docker Compose. It is more powerful, but slightly less straightforward for the first entrance.

At the start, Caddy is preferable: easier to understand and maintain.

### 2.5. Database

A database is needed to store these projects and services.

Recommended product: `PostgreSQL`.

PostgreSQL is already in the environment and is well suited for pet projects and some support services, and you can start with several separate databases inside one main PostgreSQL instance:

- individual databases of pet-projects;
- technical databases for CI or support services, if required.

GitLab should be left with its bundled PostgreSQL and Redis inside the GitLab stack at the first stage, making it easier to install, update, and restore first; migrating to a shared PostgreSQL for a personal booth is not a noticeable benefit.

Plane also uses a separate PostgreSQL and other dependencies created by the official Community Compose `postgres-main`: Self-contained stack is easier to update and restore according to Plane’s standard instructions.

Important: databases must be logically separated, even if they are physically living in the same PostgreSQL.

If a particular project requires complete isolation, a different version of PostgreSQL, or risky experiments, it can be given a separate PostgreSQL container inside `/srv/projects/<project>/postgres`.

### 2.6. Container registry

A local registry may be required to store collected Docker images.

The recommended starting approach is not to enter a separate registry at once.

In the first step, CI can collect an image and update the local Docker Compose directly on the same machine. When you need to store versions of images, roll back between them or deposit them to another machine, you can add a local Docker Registry.

Possible options later:

- Built-in GitLab Container Registry - the main target option;
- separate `registry:2`;
- Registration outside of GitLab, if there is a real need to separate image storage later.

### 2.7. Task tracking

To plan tasks, bugs and features, you need a tracker.

Recommended product: `Plane Community Edition`.

Plane is a separate product tracker, similar to Linear/Jira, which provides projects, work items, states, cycles, modules, milestones and a convenient backlog. Plane is chosen because its interface is already familiar to the owner of the booth and is better suited for planning several pet projects.

The official Plane MCP Server allows coding agent to read and update work items. Task tracking does not depend on Git hosting: Plane stores requirements and status, and GitLab remains a system of repositories, branches, merge requests and CI/CD.

GitLab Issues remain available for tasks that make sense to keep directly next to a particular repository, but are not the primary backlog.

Alternative: `Vikunja`.

Vikunja is more like a lightweight task/project manager. It's good if you want a simple kanban/list approach, but less focused on software development workflow.

Why not Jira:

Jira is powerful but heavy in process and administration. For personal pet projects, it is almost certainly redundant.

### 2.8. Backups

Regular backups are needed to protect the code, database and uploaded files.

Recommended products: `restic` or `BorgBackup`.

They allow you to make incremental backups, store history and recover from an error, disk breakage or unsuccessful deployment.

Minimum backup is required:

- PostgreSQL dumps;
- Directories with uploaded files;
- Docker Compose configs;
- GitLab application backup, configuration and secrets file;
- repositories;
- secrets and `.env`-files, but with careful access.

## 3. Recommended architecture at the start

Recommended stack:

```text
Fedora headless laptop
  ├─ PostgreSQL
  ├─ Docker
  ├─ Docker Compose
  ├─ systemd
  ├─ Caddy
  ├─ GitLab CE
  ├─ GitLab Runner
  ├─ Plane
  └─ local pet projects
```

Optionally later:

```text
  ├─ Docker Registry
  ├─ Redis
  └─ restic/BorgBackup scheduled jobs
```

## 4. Logical scheme of services

```text
User / browser
  |
  v
Caddy
  ├─ app1.local     -> pet project 1
  ├─ app2.local     -> pet project 2
  ├─ git.local      -> GitLab
  └─ tracker.local  -> Plane

postgres-main
  ├─ project1_db
  └─ project2_db

Plane internal data
  ├─ dedicated PostgreSQL
  ├─ Valkey
  ├─ RabbitMQ
  └─ MinIO uploads

GitLab internal data
  ├─ bundled PostgreSQL
  ├─ Redis
  └─ repositories, artifacts, uploads and registry data

Docker Compose
  ├─ project 1 stack
  ├─ project 2 stack
  ├─ project N stack
  ├─ GitLab CE
  ├─ GitLab Runner
  └─ Plane
```

## 5. What the workflow will look like

### 5.1. Development

1. The code is stored in GitLab.
2. For a new feature, a work item is created in Plane.
3. A branch is created for the task.
4. The code is written locally.
5. Changes are sent to GitLab.
6. A merge request is opened in GitLab, and the link and the result of the checks are added to Plane.

### 5.2. Checks

1. Push or merge request triggers the GitLab pipeline.
2. GitLab reads `.gitlab-ci.yml`, GitLab Runner performs tests and basic checks.
3. If the checks pass, you can collect a Docker image.
4. If the checks fall, the task is returned to development.

### 5.3. Deploy

At the first stage, the deploy can be kept as simple as possible:

1. CI's putting together a project.
2. CI updates the required Docker Compose stack.
3. Systemd ensures that services will rise after the reboot.
4. Caddy continues to deliver projects to stable local addresses.

At a more mature stage:

1. CI collects a Docker image with a version number.
2. The image is stored in the local registry.
3. Deploy job updates Compose to a specific version.
4. In case of a problem, you can roll back to the previous image.

## 6. What to put right away

You should put it right away:

- Docker;
- Docker Compose;
- Caddy;
- GitLab CE;
- GitLab Runner;
- Plane;
- basic backup scripts;
- The first pet project;
- PostgreSQL, if the current instance is suitable for such use.

You don't have to put it right away:

- Docker Registry;
- Kubernetes;
- full monitoring;
- complex system of secrets.

## 7. What to add later

### 7.1. Plane MCP and Agent Workflow

After Plane stabilizes, connect the official Plane MCP Server in local stdio mode. The first step remains interactive: the user explicitly asks the coding agent to take a specific work item.

Instructions:

- [task tracking](preparation/5-task-tracking/TT%20research.md);
- [plane](preparation/5-task-tracking/Plane.md);
- [Plane MCP connection](preparation/5-task-tracking/Plane-MCP.md).

### 7.2. Docker Registry

Add if you need to store versions of images and quickly roll back.

Signs that it's time:

- Regular releases have been made;
- You need to know which version is currently deployed;
- I want to deposit not from the working directory, but from the collected artifact;
- There were different environments.

### 7.3. Monitoring

At the start, there are enough Docker/systemd logs.

You can add later:

- Uptime Kuma for simple uptime monitoring;
- Prometheus + Grafana if metrics and multiple services are available;
- Loki, if you need convenient collection of logs.

It's not necessary to start.

## 8. GitLab's Conscious Tradeoffs

The GitLab can technically be lifted on an existing laptop; the CPU and 64 GB RAM for a personal stand are enough. The fee for a more seamless interface and built-in CI/CD:

- more background consumption of RAM and CPU;
- More internal components;
- stricter requirements for the order of updates;
- more complicated backup/restore, including separate storage of config and secrets;
- More disk growth from artifacts, registry, and package data.

These costs are accepted consciously: GitLab is more familiar in daily work, and the migration of the Jenkins pipeline is more common `.gitlab-ci.yml` If GitLab is too heavy to accompany, it is technically possible to return to Forgejo/Gitea, but they are no longer a starting recommendation.

## 9. Proposed decision

For the first prototype, adopt the following option:

```text
Code hosting: GitLab CE
Tracking: Plane Community Edition
CI/CD orchestration: GitLab CI/CD
CI/CD execution: self-managed GitLab Runner with Docker executor
Deployment: Docker Compose
Service supervisor: systemd
Reverse proxy: Caddy
Project databases: PostgreSQL
GitLab database/cache: bundled PostgreSQL and Redis
Backups: restic or BorgBackup
```

Plane unfolds as a separate self-contained stack. GitLab Issues remain an auxiliary tool rather than a primary backlog.

## 10. Minimum roadmap for implementation

### Step 1: Basic platform

Raise Docker, Docker Compose, Caddy and check that services are available at local addresses.

### Step 2: Git and challenges

Raise GitLab CE, create the first repositories, and deploy Plane. In Plane, create projects and basic states:

- Backlog;
- Ready for agent;
- In progress;
- In review;
- Done.

### Step 3

Raise and register self-managed GitLab Runner with Docker executor. Start with one parallel job`concurrent = 1`).

The first pipeline should do only basic:

- checkout repository;
- establish dependencies;
- run tests;
- check the assembly.

Logic is stored in `.gitlab-ci.yml`. One real Jenkins pipeline is the first to migrate `Jenkinsfile` It is maintained as a reference until a successful control assembly.

### Step 4: Deployment of the first project

Describe the first pet project in Docker Compose.

In the first stage, the depot can be manual or semi-automatic. After stabilization, add the deploy job to the GitLab pipeline.

### Step 5, backups

Configure regular backups for PostgreSQL projects, GitLab and Plane: application data, configuration, secrets, uploads, and registry data if registry is enabled.

Check not only the creation of the backup, but also the restoration to the test directory or test database.

### Step 6: Connecting Plane MCP

Create a separate Personal Access Token, run the official Plane MCP Server locally through stdio, and check to read the work item and add a test comment.

## 11. Criteria for a good outcome

A medium is considered to be well assembled if:

- The code is stored locally in Git and is independent of external SaaS;
- tasks are conducted in Plane and contain references to repository and merge request;
- push triggers automatic checks;
- Each project can be deployed with one clear command or one CI job;
- After restarting the laptop, the services rise themselves;
- There is a backup database and repositories;
- The stack can be explained in 10 minutes and restored using the document.

## 12. Brief conclusion

Starting decision:

```text
GitLab CE + GitLab Runner + Plane + Docker Compose + Caddy + PostgreSQL
```

Tracking:

```text
Plane for backlog and work items,
GitLab for repositories, merge requests and CI/CD
```

Don't take it at the start:

```text
Kubernetes + Jira + heavy monitoring
```

The reason: GitLab closes Git hosting and CI/CD, Plane gives a separate handy backlog and official MCP for coding agent, and GitLab Runner provides self-managed CI/CD practice. Kubernetes, Jira and heavy monitoring are still not needed.
