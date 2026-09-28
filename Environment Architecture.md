# Local Pet Projects: Environment Architecture

## 1. Назначение документа

Этот документ описывает локальную среду разработки, сборки, деплоя и трекинга для набора личных локальных пет-проектов.

Цель - быстро понять, какие продукты нужны вокруг 5-7 пет-проектов, за что каждый отвечает, какой вариант стоит взять на старте и какие более тяжелые решения пока не тащить в инфраструктуру.

Контекст:

- проекты будут крутиться локально на отдельном ноутбуке под Fedora headless;
- железо: Intel Core Ultra 155H, 64 GB DDR5;
- ранее были подготовлены PostgreSQL, Forgejo, Jenkins и SonarQube; целевая схема мигрирует на GitLab CE и GitLab Runner;
- сценарий - личная разработка, эксперименты с агентами, CI/CD-практика и локальный деплой нескольких проектов;
- важны простота, локальность, понятность и низкая стоимость обслуживания.

## 2. Краткое описание продуктов

### 2.1. Git repository / code hosting

Для хранения кода, истории изменений, веток и code review нужен локальный Git-сервер.

Рекомендуемый продукт: `GitLab Community Edition`.

GitLab CE - self-hosted Git-платформа с привычным интерфейсом репозиториев, merge requests, issues, milestones, package/container registry, environments и встроенным GitLab CI/CD. Для текущего владельца стенда GitLab привычнее Forgejo/Gitea по рабочим процессам и визуальному языку.

GitLab тяжелее легковесных Git-серверов и требует больше внимания к обновлениям и backup/restore. На имеющемся ноутбуке с 64 GB RAM эта нагрузка допустима. Выбор сделан в пользу цельного и знакомого developer experience, а также практики с востребованной GitLab-экосистемой.

Forgejo и Gitea остаются легкими альтернативами, если ресурсы или простота сопровождения станут важнее интегрированного UX.

### 2.2. CI/CD

Для автоматического запуска проверок, сборки и деплоя нужен CI/CD-сервис.

Рекомендуемые компоненты: `GitLab CI/CD` и self-managed `GitLab Runner`.

GitLab хранит логику pipeline в `.gitlab-ci.yml`, создает jobs по push, merge request, tag, schedule или ручному запуску. GitLab Runner - это отдельный исполнитель, который забирает jobs и выполняет тесты, Gradle/Node-сборки, SonarQube analysis, Docker build и deploy. На старте достаточно одного Runner с Docker executor и `concurrent = 1`.

Jenkins уже знаком владельцу стенда по коммерческому проекту, а в текущей локальной схеме уже были проработаны `Jenkinsfile`, controller/agent, SonarQube Quality Gate и deploy с rollback. Переход на GitLab CI/CD выбран не потому, что Jenkins перестал быть полезным, а чтобы освоить вторую востребованную CI/CD-модель и расширить практический кругозор.

Старые Jenkins pipeline следует сохранить как референс на время миграции, но не держать Jenkins и GitLab CI постоянно как два равноправных pipeline для одного проекта.

### 2.3. Runtime / deployment

Для запуска приложения и вспомогательных сервисов нужен простой слой деплоя.

Рекомендуемый подход: `Docker Compose` с Docker restart policy.

Docker Compose описывает сервисы приложения в одном файле: backend, frontend, worker, PostgreSQL, reverse proxy, возможно Redis. Docker daemon запускается через `docker.service`, а постоянные контейнеры используют `restart: unless-stopped`. Отдельный systemd unit поверх Compose нужен только при дополнительной логике запуска; не следует дублировать им restart policy без необходимости.

Актуальные назначения host- и container-портов собраны в [реестре инфраструктурных портов](Ports.md).

Почему не Kubernetes на старте:

Kubernetes решает задачи оркестрации множества сервисов и окружений. Для одного headless-ноутбука и личного набора пет-проектов это лишняя сложность. На старте важнее быстрый и понятный деплой.

### 2.4. Reverse proxy

Для доступа к сервисам по нормальным адресам нужен reverse proxy.

Рекомендуемый продукт: `Caddy`.

Caddy принимает HTTP/HTTPS-запросы и направляет их в нужный сервис: pet-проект, GitLab или tracker. У него простой конфиг и хорошая автоматизация TLS, если позже понадобится внешний домен.

Альтернатива: `Traefik`.

Traefik удобен, когда много контейнеров и хочется, чтобы маршруты настраивались через labels в Docker Compose. Он мощнее, но чуть менее прямолинеен для первого входа.

На старте предпочтительнее Caddy: проще понять и обслуживать.

### 2.5. Database

Для хранения данных проектов и сервисов нужна база данных.

Рекомендуемый продукт: `PostgreSQL`.

PostgreSQL уже есть в окружении и хорошо подходит для пет-проектов и некоторых вспомогательных сервисов. Для старта можно держать несколько отдельных баз внутри одного основного PostgreSQL-инстанса:

- отдельные базы pet-проектов;
- технические базы для CI или вспомогательных сервисов, если потребуется.

GitLab на первом этапе стоит оставить со своими bundled PostgreSQL и Redis внутри GitLab stack. Это упрощает первую установку, обновления и восстановление; миграция на общий PostgreSQL для личного стенда не даёт заметной пользы.

Plane также использует отдельный PostgreSQL и другие зависимости, создаваемые официальным Community Compose. На первом этапе он не подключается к `postgres-main`: self-contained stack проще обновлять и восстанавливать по штатной инструкции Plane.

Важно: базы должны быть логически разделены, даже если физически живут в одном PostgreSQL.

Если конкретный проект требует полной изоляции, другой версии PostgreSQL или рискованных экспериментов, ему можно дать отдельный PostgreSQL container внутри `/srv/projects/<project>/postgres`.

### 2.6. Container registry

Для хранения собранных Docker-образов может понадобиться локальный registry.

Рекомендуемый стартовый подход: не вводить отдельный registry сразу.

На первом этапе CI может собирать образ и обновлять локальный Docker Compose прямо на той же машине. Когда появится необходимость хранить версии образов, откатываться между ними или деплоить на другую машину, можно добавить локальный Docker Registry.

Возможные варианты позже:

- встроенный GitLab Container Registry - основной целевой вариант;
- отдельный `registry:2`;
- registry вне GitLab, если позже появится реальная потребность отделить хранение образов.

### 2.7. Task tracking

Для планирования задач, багов и фич нужен трекер.

Рекомендуемый продукт: `Plane Community Edition`.

Plane - отдельный продуктовый tracker, близкий по ощущению к Linear/Jira. Он даёт projects, work items, states, cycles, modules, milestones и удобный backlog. Plane выбран потому, что его интерфейс уже знаком владельцу стенда и лучше подходит для планирования нескольких pet-проектов.

Официальный Plane MCP Server позволяет coding agent читать и обновлять work items. Task tracking при этом не зависит от Git hosting: Plane хранит требования и статус, а GitLab остаётся системой repositories, branches, merge requests и CI/CD.

GitLab Issues остаются доступными для задач, которые имеет смысл держать непосредственно рядом с конкретным repository, но не являются основным backlog.

Альтернатива: `Vikunja`.

Vikunja больше похож на легковесный task/project manager. Он хорош, если нужен простой kanban/list-подход, но меньше ориентирован именно на software development workflow.

Почему не Jira:

Jira мощная, но тяжелая по процессу и администрированию. Для личных pet-проектов она почти наверняка избыточна.

### 2.8. Backups

Для защиты кода, базы и загруженных файлов нужны регулярные бэкапы.

Рекомендуемые продукты: `restic` или `BorgBackup`.

Они позволяют делать инкрементальные бэкапы, хранить историю и восстанавливаться после ошибки, поломки диска или неудачного деплоя.

Минимально нужно бэкапить:

- PostgreSQL dumps;
- директории с uploaded files;
- конфиги Docker Compose;
- GitLab application backup, конфигурацию и secrets file;
- репозитории;
- секреты и `.env`-файлы, но с осторожным доступом.

## 3. Рекомендуемая архитектура на старте

Рекомендуемый стек:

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

Опционально позже:

```text
  ├─ Docker Registry
  ├─ Redis
  └─ restic/BorgBackup scheduled jobs
```

## 4. Логическая схема сервисов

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

## 5. Как будет выглядеть рабочий процесс

### 5.1. Разработка

1. Код хранится в GitLab.
2. Для новой фичи создаётся work item в Plane.
3. Под задачу создается ветка.
4. Код пишется локально.
5. Изменения отправляются в GitLab.
6. Открывается merge request в GitLab, а ссылка и результат проверок добавляются в Plane.

### 5.2. Проверки

1. Push или merge request запускает GitLab pipeline.
2. GitLab читает `.gitlab-ci.yml`, а GitLab Runner выполняет тесты и базовые проверки.
3. Если проверки прошли, можно собирать Docker-образ.
4. Если проверки упали, задача возвращается в разработку.

### 5.3. Деплой

На первом этапе деплой можно держать максимально простым:

1. CI собирает проект.
2. CI обновляет нужный Docker Compose stack.
3. systemd гарантирует, что сервисы поднимутся после перезагрузки.
4. Caddy продолжает отдавать проекты по стабильным локальным адресам.

На более зрелом этапе:

1. CI собирает Docker-образ с номером версии.
2. Образ сохраняется в локальный registry.
3. Deploy job обновляет Compose на конкретную версию.
4. При проблеме можно откатиться на предыдущий образ.

## 6. Что ставить сразу

Сразу стоит поставить:

- Docker;
- Docker Compose;
- Caddy;
- GitLab CE;
- GitLab Runner;
- Plane;
- базовые backup scripts;
- первый pet-проект;
- PostgreSQL, если текущий инстанс подходит для такого использования.

Сразу не обязательно ставить:

- Docker Registry;
- Kubernetes;
- полноценный мониторинг;
- сложную систему секретов.

## 7. Что добавить позже

### 7.1. Plane MCP и агентный workflow

После стабилизации Plane подключить официальный Plane MCP Server в локальном stdio-режиме. Первый этап остаётся интерактивным: пользователь явно просит coding agent взять конкретный work item. Автоматический dispatcher по webhook или state change добавлять только при реальной необходимости.

Инструкции:

- [исследование task tracking](preparation/5-task-tracking/TT%20research.md);
- [установка Plane](preparation/5-task-tracking/Plane.md);
- [подключение Plane MCP](preparation/5-task-tracking/Plane-MCP.md).

### 7.2. Docker Registry

Добавить, если нужно хранить версии образов и быстро откатываться.

Признаки, что пора:

- появились регулярные релизы;
- нужно понимать, какая версия сейчас развернута;
- хочется деплоить не из рабочей директории, а из собранного артефакта;
- появились разные окружения.

### 7.3. Мониторинг

На старте достаточно логов Docker/systemd.

Позже можно добавить:

- Uptime Kuma для простого uptime-мониторинга;
- Prometheus + Grafana, если появятся метрики и несколько сервисов;
- Loki, если понадобится удобный сбор логов.

Для старта это не обязательно.

## 8. Осознанные компромиссы GitLab

GitLab технически можно поднять на имеющемся ноутбуке; CPU и 64 GB RAM для личного стенда достаточны. Плата за более цельный интерфейс и встроенный CI/CD:

- больше фонового потребления RAM и CPU;
- больше внутренних компонентов;
- строже требования к порядку обновлений;
- сложнее backup/restore, включая отдельное сохранение конфига и secrets;
- больше дискового роста от artifacts, registry и package data.

Эти затраты приняты осознанно: GitLab привычнее в ежедневной работе, а миграция Jenkins pipeline в `.gitlab-ci.yml` даст новый практический опыт. Если GitLab окажется слишком тяжёлым в сопровождении, вернуться к Forgejo/Gitea технически возможно, но они больше не являются стартовой рекомендацией.

## 9. Предлагаемое решение

Для первого прототипа принять следующий вариант:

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
Backups: restic или BorgBackup
```

Plane разворачивается отдельным self-contained stack. GitLab Issues остаются вспомогательным инструментом, а не основным backlog.

## 10. Минимальная дорожная карта внедрения

### Шаг 1. Базовая платформа

Поднять Docker, Docker Compose, Caddy и проверить, что сервисы доступны по локальным адресам.

### Шаг 2. Git и задачи

Поднять GitLab CE, создать первые repositories и развернуть Plane. В Plane создать projects и базовые states:

- Backlog;
- Ready for agent;
- In progress;
- In review;
- Done.

### Шаг 3. CI

Поднять и зарегистрировать self-managed GitLab Runner с Docker executor. Начать с одного параллельного job (`concurrent = 1`).

Первый pipeline должен делать только базовое:

- checkout repository;
- установить зависимости;
- запустить тесты;
- проверить сборку.

Логика хранится в `.gitlab-ci.yml`. Первым мигрируется один реальный Jenkins pipeline; исходный `Jenkinsfile` сохраняется как референс до успешной контрольной сборки.

### Шаг 4. Деплой первого проекта

Описать первый pet-проект в Docker Compose.

На первом этапе деплой может быть ручным или полуавтоматическим. После стабилизации добавить deploy job в GitLab pipeline.

### Шаг 5. Бэкапы

Настроить регулярные бэкапы PostgreSQL проектов, GitLab и Plane: application data, конфигурацию, secrets, uploads и registry data, если registry включён.

Проверить не только создание бэкапа, но и восстановление на тестовую директорию или тестовую базу.

### Шаг 6. Подключение Plane MCP

Создать отдельный Personal Access Token, запустить официальный Plane MCP Server локально через stdio и проверить чтение work item и добавление тестового комментария. Автоматический запуск coding agent по событию пока не настраивать.

## 11. Критерии хорошего результата

Среда считается удачно собранной, если:

- код хранится локально в Git и не зависит от внешних SaaS;
- задачи ведутся в Plane и содержат ссылки на repository и merge request;
- push запускает автоматические проверки;
- каждый проект можно развернуть одной понятной командой или одним CI job;
- после перезагрузки ноутбука сервисы поднимаются сами;
- есть бэкап базы и репозиториев;
- стек можно объяснить за 10 минут и восстановить по документу.

## 12. Короткий вывод

Стартовое решение:

```text
GitLab CE + GitLab Runner + Plane + Docker Compose + Caddy + PostgreSQL
```

Трекинг:

```text
Plane для backlog и work items,
GitLab для repositories, merge requests и CI/CD
```

Не брать на старте:

```text
Kubernetes + Jira + heavy monitoring
```

Причина: GitLab закрывает Git hosting и CI/CD, Plane даёт отдельный удобный backlog и официальный MCP для coding agent, а GitLab Runner обеспечивает практику self-managed CI/CD. Kubernetes, Jira и тяжёлый monitoring по-прежнему не нужны.
