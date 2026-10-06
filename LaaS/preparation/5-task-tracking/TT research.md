# Task tracking: исследование и принятое решение

## 1. Контекст

Для 5–7 личных pet-проектов нужен task tracker, который:

- подходит для backlog, фич, багов и технического долга;
- разворачивается локально на Fedora-сервере;
- не зависит от внешнего SaaS;
- позволяет coding agent получить задачу через MCP;
- не связывает task tracking с конкретным Git hosting;
- не требует обслуживания корпоративного уровня.

Исходная архитектура предлагала начать с GitLab Issues, а Plane добавить позже. После появления официальных MCP-серверов у GitLab, Plane и Vikunja решение было пересмотрено.

Исследование актуально на **28 сентября 2026 года**.

## 2. Короткое решение

Принята следующая схема:

```text
Plane Community Edition
  `-- backlog, work items, states, priorities, cycles и комментарии

Plane MCP Server
  `-- чтение и обновление задач coding agent-ом

GitLab CE
  `-- repositories, branches, merge requests и CI/CD

Coding agent
  |-- получает требования из Plane
  |-- меняет код в локальном checkout или worktree
  |-- создаёт branch и merge request в GitLab
  `-- возвращает в Plane ссылку на MR и результат проверок
```

Plane выбран не потому, что он самый лёгкий, а потому что его интерфейс уже знаком и нравится владельцу стенда, а продуктовая модель лучше подходит для разработки нескольких проектов.

## 3. Почему не GitLab Issues как основной tracker

GitLab Issues остаётся полезным и может применяться для задач, которые должны жить непосредственно рядом с конкретным репозиторием. Однако основной backlog выносится в Plane по следующим причинам:

- GitLab MCP всё ещё имеет статус beta;
- в beta уже менялись имена инструментов, например `create_issue` был заменён на `save_work_item`;
- task tracking не должен полностью зависеть от выбранного Git hosting;
- Plane удобнее для product backlog, cycles, modules, milestones и связей между work items;
- отдельный tracker позволит при необходимости заменить GitLab без миграции всего процесса планирования.

MCP стандартизирует транспорт, но не модель данных конкретного продукта. Инструменты и сущности GitLab, Plane и Vikunja всё равно отличаются.

## 4. Почему Plane, а не Vikunja

Vikunja — действительно более лёгкий вариант:

- backend и frontend поставляются одним бинарником или контейнером;
- для маленькой установки возможен SQLite;
- MCP встроен непосредственно в приложение;
- есть list, table, Kanban и Gantt views;
- токены MCP имеют настраиваемые разрешения.

Plane тяжелее: его Community stack включает несколько прикладных сервисов, PostgreSQL, Valkey, RabbitMQ и MinIO. Взамен он лучше соответствует software/product workflow:

- work item types и states;
- priorities, estimates и assignees;
- relations и nested work items;
- cycles, modules, milestones и initiatives;
- pages, templates и intake;
- богатый официальный MCP server.

Для имеющегося Fedora-ноутбука с 64 GB RAM дополнительный вес допустим. Обслуживание остаётся домашним: обновления выполняются вручную и нечасто, а backup обязателен прежде всего перед обновлением.

## 5. Vendor lock-in

Plane не устраняет vendor lock-in полностью. Привязка появится, если автоматизация начнёт зависеть от Plane-specific сущностей и UUID.

Для переносимости основной контракт задачи ограничивается следующими полями:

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

Cycles, modules, initiatives и custom properties можно использовать в интерфейсе Plane, но они не должны быть обязательны для запуска coding agent.

Дополнительные факторы переносимости:

- Plane Community Edition открыт под AGPL v3.0;
- официальный Plane MCP Server открыт под MIT;
- MCP Server работает поверх обычного REST API;
- сервер MCP можно запускать локально, фиксировать на выбранной версии или при необходимости форкнуть;
- содержимое задачи хранится в обычном Markdown-подобном описании и может быть перенесено в другой tracker.

## 6. MCP не запускает реализацию сам по себе

MCP даёт агенту инструменты чтения и изменения Plane. Он не превращает смену state в автоматический запуск coding agent.

Первый этап будет интерактивным:

```text
Возьми work item ABC-42 из Plane, реализуй его в указанном repository,
запусти required checks и оставь в задаче ссылку на merge request.
```

Автоматический вариант можно добавить позже:

```text
Plane webhook или periodic poll
  -> orchestration service
  -> isolated Git worktree
  -> coding agent
  -> GitLab merge request
  -> comment и state update в Plane
```

Для домашнего стенда автоматический dispatcher пока не требуется.

## 7. Рекомендуемый шаблон work item

```markdown
## Goal

Какой результат нужно получить и зачем.

## Repository

https://git.example.local/group/project

## Base branch

dev

## Acceptance criteria

- Наблюдаемое условие 1.
- Наблюдаемое условие 2.
- Наблюдаемое условие 3.

## Required checks

- ./gradlew test

## Constraints

- Сохранить обратную совместимость.
- Не менять публичный API без отдельной необходимости.
- Не включать секреты в commit или логи.

## Result

Заполняется агентом:

- branch;
- commit;
- merge request;
- выполненные проверки;
- ограничения и оставшаяся ручная работа.
```

## 8. Минимальный workflow

Рекомендуемые states:

```text
Backlog -> Ready for agent -> In progress -> In review -> Done
```

Рекомендуемые labels:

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

Порядок работы:

1. Пользователь создаёт work item и заполняет acceptance criteria.
2. Задача переводится в `Ready for agent`.
3. Пользователь явно просит coding agent взять задачу.
4. Агент читает work item через Plane MCP.
5. Агент создаёт отдельную ветку или worktree и реализует изменение.
6. Агент запускает проверки, создаёт MR в GitLab и комментирует work item.
7. Пользователь выполняет review и принимает результат.
8. После merge задача переводится в `Done`.

## 9. Что не делать на первом этапе

- Не писать собственный MCP adapter до появления реальной проблемы с официальным сервером.
- Не запускать агента автоматически по каждому изменению state.
- Не выдавать MCP-токен с административными правами.
- Не давать агенту право автоматически merge-ить изменения.
- Не строить workflow вокруг десятков custom properties.
- Не связывать lifecycle Plane с lifecycle GitLab.
- Не подключать Plane к общей базе `postgres-main`; сначала использовать штатный self-contained stack.

## 10. Связанные документы

- [Установка Plane](Plane.md)
- [Подключение Plane MCP](Plane-MCP.md)
- [Общая архитектура](../../../Environment%20Architecture.md)
- [Реестр портов](../../Ports.md)
- [GitLab](../1-git-repository/GitLab.md)

## 11. Источники

- [Plane: Community и другие редакции](https://developers.plane.so/self-hosting/editions-and-versions)
- [Plane: self-hosted architecture](https://developers.plane.so/self-hosting/plane-architecture)
- [Plane MCP Server](https://developers.plane.so/dev-tools/mcp-server)
- [Vikunja MCP](https://vikunja.io/help/mcp/)
- [Vikunja installation](https://vikunja.io/docs/installing/)
- [GitLab MCP Server](https://docs.gitlab.com/user/model_context_protocol/mcp_server/)
- [GitLab MCP tools](https://docs.gitlab.com/user/model_context_protocol/mcp_server_tools/)
