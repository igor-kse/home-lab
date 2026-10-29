# Task tracking: research and decision

## 1. The context

For 5-7 personal pet projects, you need a task tracker that:

- Suitable for backlog, feature, bugs and technical debt;
- Deploys locally on the Fedora server;
- It does not depend on external SaaS;
- It allows the coding agent to obtain a task via MCP;
- Do not associate task tracking with a specific Git hosting;
- It does not require corporate service.

The original architecture suggested starting with GitLab Issues, and Plane adding later, and GitLab, Plane, and Vikunja were redesigned after the introduction of official MCP servers.

Research is relevant to **September 28, 2026**.

## 2. A short solution

The following pattern has been adopted:

```text
Plane Community Edition
  `-- backlog, work items, states, priorities, cycles commentaries

Plane MCP Server
  `-- reading and updating coding agent-ome

GitLab CE
  `-- repositories, branches, merge requests and CI/CD

Coding agent
  |-- receives demands from Plane
  |-- changes the code in the local checkout or worktree
  |-- maker branch and merge request into GitLab
  `-- return Plane reference MR result of inspections
```

Plane is chosen not because it is the lightest, but because its interface is already familiar and likes the owner of the stand, and the product model is better suited for the development of several projects.

## 3. Why not GitLab Issues as the main tracker

GitLab Issues remains useful and can be used for tasks that need to live right next to a particular repository, but the main backlog is placed in Plane for the following reasons:

- GitLab MCP still has beta status;
- Beta has changed the names of the instruments, for example `create_issue` was replaced by `save_work_item`;
- Task tracking should not depend entirely on the chosen Git hosting;
- Plane is more convenient for product backlogs, cycles, modules, milestones and links between work items;
- A separate tracker will allow you to replace GitLab if necessary without migrating the entire planning process.

MCP standardizes transportation, but not product-specific data models, and the tools and entities of GitLab, Plane, and Vikunja are still different.

## 4. Why Plane and not Vikunja

Vikunja is a much easier option:

- Backend and frontend are supplied by a single binary or container;
- SQLite is possible for a small installation;
- MCP is built directly into the application;
- list, table, Kanban and Gantt views;
- MCP tokens have customizable permissions.

Plane is heavier: its Community stack includes several application services, PostgreSQL, Valkey, RabbitMQ and MinIO. In return, it better fits the software/product workflow:

- work item types and states;
- priorities, estimates and assignees;
- relations and nested work items;
- cycles, modules, milestones and initiatives;
- pages, templates and intake;
- A rich official MCP server.

For an existing Fedora laptop with 64 GB RAM, additional weight is allowed. Maintenance remains at home: updates are performed manually and infrequently, and backup is mandatory first of all before upgrading.

## 5. Vendor lock-in

Plane doesn't eliminate vendor lock-in completely; binding will appear if automation becomes dependent on Plane-specific entities and UUIDs.

For portability, the main task contract is limited to the following fields:

- title;
- description;
- state;
- priority;
- labels;
- assignee;
- comments;
- repository URL;
- base branch;
- merge request URL.

Cycles, modules, initiatives, and custom properties can be used in the Plane interface, but they do not need to be required to run the coding agent.

Additional factors of tolerability:

- Plane Community Edition is available under AGPL v3.0;
- Plane MCP Server is open under MIT;
- MCP Server runs on top of a regular REST API;
- The MCP server can be run locally, fixed on the selected version, or fork if necessary;
- The content of the task is stored in a normal Markdown-like description and can be transferred to another tracker.

## 6. MCP does not run the implementation by itself

MCP gives the agent the tools to read and change Plane. It doesn't turn a change of state into an automatic start of the coding agent.

The first phase will be interactive:

```text
Take it work item ABC-42 from Plane, implement it in this manner repository,
launch required checks and leave a reference to the task merge request.
```

The automatic option can be added later:

```text
Plane webhook or periodic poll
  -> orchestration service
  -> isolated Git worktree
  -> coding agent
  -> GitLab merge request
  -> comment and state update into Plane
```

An automatic dispatcher is not yet required for the home stand.

## 7. Recommended work item template

```markdown
## Goal

What results need to be obtained and why.

## Repository

https://git.example.local/group/project

## Base branch

dev

## Acceptance criteria

- Observable condition 1.
- Observable condition 2.
- Observable condition 3.

## Required checks

- ./gradlew test

## Constraints

- Maintain backward compatibility.
- Don't change the public API It's unnecessary.
- Not to include secrets in commit or logs.

## Result

Filled with an agent:

- branch;
- commit;
- merge request;
- check-up;
- Restrictions and remaining manual work.
```

## 8. Minimum workflow

Recommended states:

```text
Backlog -> Ready for agent -> In progress -> In review -> Done
```

Recommended labels:

```text
backend
frontend
infrastructure
documentation
bug
feature
agent-ready
human-review-required
```

Working order:

1. The user creates a work item and fills in the acceptance criteria.
2. The task is translated into `Ready for agent`.
3. The user explicitly asks the coding agent to take the task.
4. The agent reads the work item through Plane MCP.
5. The agent creates a separate branch or worktree and implements the change.
6. The agent runs the checks, creates the MR in GitLab, and comments on the work item.
7. The user reviews and accepts the result.
8. After merge, the task is translated into `Done`.

## 9. What not to do in the first phase

- Do not write your own MCP adapter until you have a real problem with the official server.
- Do not run the agent automatically for each state change.
- Do not issue an MCP token with administrative rights.
- Do not give the agent the right to automatically merge changes.
- Do not build a workflow around dozens of custom properties.
- Do not associate lifecycle plane with lifecycle GitLab.
- Do not connect Plane to a shared database `postgres-main`; First, use a self-contained stack.

## 10. Related documents

- [Plane installation](Plane.md)
- [Plane MCP Connection](Plane-MCP.md)
- [General architecture](../../Environment%20Architecture.md)
- [Port registry](../../Ports.md)
- [GitLab](../1-git-repository/GitLab.md)

## 11. Sources

- [Plane: Community and Other Editors](https://developers.plane.so/self-hosting/editions-and-versions)
- [Plane: self-hosted architecture](https://developers.plane.so/self-hosting/plane-architecture)
- [Plane MCP Server](https://developers.plane.so/dev-tools/mcp-server)
- [Vikunja MCP](https://vikunja.io/help/mcp/)
- [Vikunja installation](https://vikunja.io/docs/installing/)
- [GitLab MCP Server](https://docs.gitlab.com/user/model_context_protocol/mcp_server/)
- [GitLab MCP tools](https://docs.gitlab.com/user/model_context_protocol/mcp_server_tools/)
