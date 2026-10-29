# Proposal: integrating Plane and TickTick

Status: An idea to be tested in practice, not a mandatory component of infrastructure.

Date of study: **September 28, 2026**. Completed **September 30, 2026** In a personal time tracking scenario via TickTick Focus/Stopwatch, API capabilities have been verified against available documentation; actual requests to user accounts have not yet been fulfilled, in particular, access to Focus Records via the Open API requires a separate live spike and is not yet considered a confirmed contract.

## 1. Why do you need it

Plane remains the main tracker for 5-7 pet projects: backlog, features, bugs, technical debt, requirements, readiness criteria and coding agent operation through MCP.

TickTick adds personal planning: quick gathering of ideas, activities for today, reminders, repetitive tasks, calendar, habits and Pomodoro. Its value is to combine selected project activities with work, study and household chores into a realistic plan of the day.

Basic division of responsibility:

| What do we organize | Where you keep it |
| --- | --- |
| Features, bugs, requirements and readiness criteria | Plane |
| Implementation status, review and links to merge requests | Plane |
| Personal Focus/Stopwatch sessions | TickTick |
| Relationship of sessions to work item and aggregated reports | Integration Service |
| Reminder to check implementation or MR | TickTick with reference to Plane |
| Study, household chores and regular reminders | TickTick |
| An idea that came along the road | TickTick, then transfer to Plane if necessary |

Plane answers the question "what should be in the project and in what condition the work is in", TickTick - "what am I going to do, when and how much focused time it took." The service does not turn TickTick into the main tracker: it associates personal actions and Focus Records with the original items of work Plane.

## 2. Competition and compromise

At the level of lists, priorities and simple boards, products overlap. For a simple personal task list, one TickTick may be enough. For a selected development process with requirements, agents and review, it is suggested to save Plane and use TickTick as an add-on.

TickTick adds cloud dependency to the on-premises infrastructure. Full requirements and development history remain in Plane; TickTick transfers selected tasks, short text and links. Inaccessibility of integration should not interfere with the work in Plane.

The free version is enough to get acquainted. At the date of the study, the official website indicates Premium for **$49.99 a year**; Full calendar presentations and duration of tasks are included in the Premium. the price of a particular store may vary.

## 3. Technical feasibility

Integration looks viable based on official REST APIs.

### TickTick

The current Open API documentation describes:

- Creating, reading, updating and completing tasks;
- obtaining completed tasks and filtration;
- transfer of tasks between lists;
- Commentary work;
- Personal Token API for personal use;
- OAuth2 to connect other users.

The TickTick app itself allows you to run Focus for a specific task, use Pomodoro or Stopwatch, manually add Focus Record and watch statistics. This makes TickTick a suitable personal execution/time layer.

Available mirrors of newer documentation point to Focus Records' endpoint readings over time range and record connection with `taskId`. However, the official Developer Center is not available for reliable external verification, and the behavior of a particular account and token has not been tested:

1. Create a test problem through an open API.
2. Run a short stopwatch session for her on TickTick.
3. Request Focus Records for a limited time range.
4. Check the presence of stable `focusId`, `taskId`, Start/end time, duration, type and status.
5. Check the correction and deletion of the manually added record.

If the Focus API is unavailable or does not return communication with the task, backlog synchronization remains viable, but automatic time import is postponed. Informal/private APIs should not be used as the basis of the service: they can change without warning and create risk for the account.

Webhooks are not found in the documentation reviewed; the basic integration option should be designed with periodic API surveys.

Receiving completed tasks is limited to 200 entries per query. Recovery from prolonged downtime requires requests at time intervals to check the completeness of the result. The absence of a task in one sample cannot be considered evidence of its removal or completion.

### Plane

Plane provides REST APIs, including work with a self-hosted instance, and webhooks. The current documentation of webhooks requires a publicly available recipient URL and does not accept localhost/private IP. The behavior and availability of features should be checked on a specific installed version of the Community Edition.

For the first option, a Plane survey is enough: this allows you to do without public endpoint integration.

Plane Community Edition doesn't have Time Tracking/Worklogs built in, so it won't be able to create a real field in Plane `Spent time`. Structured Focus Records and aggregates are stored in the integration database; Plane publishes only a compact summary or a link to the report if necessary.

## 4. Proposed architecture

```text
Plane on Fedora <--- REST API ---> Java / Spring Boot service
       ^                                   |
       |                                   +--- HTTPS API ---> TickTick tasks
       |                                   |
       +--- finalism ----------+--- Focus/Stopwatch Records
                                           |
                                           +--- separate database integration and reports
```

- One container of service in Docker Compose on an existing Fedora server.
- The scheduler surveys the systems every few minutes; the interval is refined after checking for API constraints.
- A separate database and user in the existing `postgres-main`.
- Compliances are stored in the database `Plane ID ↔ TickTick ID`, Synchronization status, Focus Records, aggregates and data for recovery from crashes.
- Interaction through the REST API; MCP remains a tool for interactive coding agent work with Plane.
- The first option does not require a message broker and the publication of the service on the Internet.
- Tokens are transmitted through the environment configuration and do not enter Git or logs.
- Plane remains the source of truth for feature/story, status, requirements, and review. TickTick remains the source of truth for personal schedules, reminders, and original Focus Records.
- For multiple users, each must have a separate OAuth TickTick binding. You can't mix the owner's and friend's personal Focus Records under the same tech account.

## 5. Narrow MVP task synchronization

1. The user tags `ticktick` Selected work item in Plane.
2. The service creates a card in a separate TickTick list: `[ABC-42] Title` and a reference to the original.
3. The name and project status information are updated from Plane.
4. The execution and reminder times are configured by the user in TickTick; the service saves them when you update the card.
5. Completing a task in Plane closes the associated TickTick card.
6. Finishing a TickTick card in the first version does not automatically change Plane.

Only selected tasks are synchronized. Full backlog mirroring is not the goal.

Deleting a card, untagging, canceling, and reopening a task require explicit rules before implementation. Without an agreed rule, a service should not delete the original or endlessly recreate a deliberately removed card.

### 5.1. MVP Extension: Personal Time Tracking

Time tracking is added only after a successful API-spike and does not block the release of basic task synchronization.

1. The user runs Focus or Stopwatch from the associated TickTick task.
2. The service periodically receives completed Focus Records for overlapping time windows.
3. Recording is linked to Plane Work Item via `taskId` and a matching table.
4. The original record is stored idempotently over a stable external ID; repeating the survey does not increase the time a second time.
5. The service aggregates time by story, plane project, user, day and focus type.
6. By explicit action or at the conclusion of a story, the service adds one summary to Plane, rather than a comment after each Pomodoro.

Minimum time recording model:

```text
focus_record_id
plane_work_item_id
ticktick_task_id
ticktick_user_id
focus_type
started_at
ended_at
duration_seconds
note
source_modified_at
synced_at
```

The first report can be an ordinary REST endpoint or a simple HTML page: total time by story/project/period and a list of initial sessions.

## 6. Semantics is more important than copying fields

**Deadline of the project and time to work are different meanings.** Moving an evening class to TickTick should not change the date of the feature in Plane.

**Focus time and calendar duration are different values.** The planned block of 19:00-21:00 does not mean two hours of actual work; only completed Focus/Stopwatch Records are included in the report.

**Estimate and actual time are different meanings.** Estimate story can be stored in Plane in an accessible form, and actual focus time can be stored in the integration service, and the service can show a comparison, but should not rewrite the estimate silently.

**Focus time does not equal paid time.** Concentration time is enough for personal statistics, and if billing or formal team reporting appears, a separate worklogs model, rectification rights, and audit rights will be required.

**A completed personal action does not always mean a finished feature.** For example, the work item “Add authorization” can last a week, and personal actions – “Think about the access model”, “Check implementation”, “Test scenarios” – end separately.

In an MVP, one TickTick card represents a selected work item. If you later need multiple personal actions per work item, it will be a separate extension of the communication model.

For reverse synchronization, you can later enter an explicit rule: the completion of a certain type of card adds a comment to Plane or translates a work item into a work item `In review`. Automatic transition to `Done` It should not bypass the approved review procedure.

The final comment in Plane should be infrequent and compact, for example:

```text
TickTick time summary
Total: 4h 35m
Development: 3h 20m
Testing: 1h 15m
Sessions: 6
Period: 2026-09-28 — 2026-09-30
```

## 7. What will be required for reliable work

- Protection from duplicates, including after the timeout of creating a card.
- Repeated delayed attempts for temporary errors and API limitations.
- Recovery after restarting the service and a long absence of the Internet.
- Explicit Field Ownership: Requirements and Status – Plane; Personal Schedule and Reminders – TickTick.
- Correct processing of time zones and tasks without time.
- No update cycles when adding the reverse direction.
- Logs of the last successful synchronization and understandable login error messages.
- Check crash scenarios, re-delivery, and save user fields.
- Idempotent import of Focus Records on external ID and reconciliation of modified/deleted records.
- Covering time windows polling to avoid losing entry at the start boundary or after downtime.
- A clear rule for Focus Records `taskId`: Store as unassigned or ignore, but not attribute to the last active task.
- Protection against posting a separate comment in Plane for each short session.
- Separation of OAuth tokens and user data when connecting a friend.

The main difficulty is matching status and handling failures, not the HTTP requests themselves.

## 8. Approximate assessment

This is a single-user score, when you're working in the evenings, and it's an engineering estimate that needs to be refined after you've checked the API.

| Volume | Labour costs |
| --- | --- |
| Verification of tokens and operations on test tasks | One night |
| Narrow MVP: Selected Plane → TickTick, Update and Closure Tasks | 2–4 pm |
| Spike Focus API and Record → Task | 1 pm |
| Import, Storage and Simple Report by Focus Records | 2–4 pm |
| Sustainable version with replays, restoration and tests | 1-2 weeks in the evening |
| Multi-user OAuth, reports and reliable reconciliation | Another 1-2 weeks in the evening |
| Complete double-sided mirror | A few weeks and a regular escort; not recommended without a new need |

As a pet project, the service gives the practice of Java/Spring Boot, external APIs, state storage, fault handling, integration testing, Docker and GitLab CI/CD.

## 9. Next step

First, use TickTick for a week with manual links to 5-10 stories Plane and run Focus/Stopwatch only from these tasks:

- Does the overall plan of the day help;
- does not interfere with manual selection of the task before starting the timer;
- Is TickTick’s personal statistics sufficient;
- Do you really need a Plane project/story;
- There is a constant need to transfer information between systems.

If the script is useful, check the task API and Focus API separately on the test data, then implement the narrow MVP Plane → TickTick first, and import time in the second independent step. If manual links and built-in TickTick statistics are enough, the service can be postponed until the actual need arises.

## 10. Sources and related documents

- [Decision taken on task tracking](TT%20research.md)
- [Plane installation](Plane.md)
- [Plane MCP](Plane-MCP.md)
- [Architecture of the environment](../../Environment%20Architecture.md)
- [TickTick's capabilities](https://ticktick.com/features)
- [TickTick fares](https://ticktick.com/upgrade)
- [TickTick Open API](https://developer.ticktick.com/docs/index.html#/openapi)
- [TickTick Focus and Focus Records](https://help.ticktick.com/articles/7055792921664028672)
- [The unofficial Focus API description mirror is for spike only, not as a stable contract](https://github.com/Code-MonkeyZhang/ticktick-mcp-enhanced/blob/main/ticktick-api-doc.md)
- [Plane REST API](https://developers.plane.so/api-reference/introduction)
- [Plane webhooks](https://developers.plane.so/dev-tools/intro-webhooks)
