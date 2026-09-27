# [Deprecated] CI/CD integration: подключение проектов к Jenkins, Forgejo и SonarQube

> Эта инструкция описывает прежнюю цепочку Forgejo + Jenkins и сохранена как справочный материал на время миграции. Целевая архитектура использует GitLab CE, GitLab CI/CD и self-managed GitLab Runner. Для новой установки этот документ не выполнять.

## 1. Назначение

Эта инструкция описывает общий порядок подключения нового проекта к уже развёрнутой локальной инфраструктуре:

```text
Forgejo → Jenkins agent → build/test → SonarQube → Quality Gate → package → optional deploy
```

Документ не содержит настроек конкретного приложения. Имена репозиториев, веток, project keys, build images, команды тестов, artifacts и runtime-параметры фиксируются в отдельной инструкции проекта.

Перед началом должны быть завершены:

- [установка Jenkins](../2-cicd/%5BDeprecated%5D%20Jenkins/Jenkins.md);
- [установка и первичная настройка SonarQube](../3-sonarqube/SonarQube.md);
- настройка Forgejo по инструкции проекта инфраструктуры;
- подключение Jenkins agent с Docker CLI и доступом к Docker socket.

---

## 2. Базовая модель подключения проекта

Рекомендуемая схема разделяет application repositories и pipeline configuration:

```text
Forgejo service account, read-only application access
        |
        +-- pipeline repository, branch main
        |       `-- <job-name>/Jenkinsfile
        |
        `-- application repository, target branch
                |
                v
Jenkins Pipeline script from SCM
        |
        +-- automatic checkout pipeline repository
        `-- explicit checkout application repository
                |
                v
docker-agent → isolated build containers
                |
                +-- compile
                +-- test and coverage
                +-- SonarQube analysis
                +-- Quality Gate
                `-- package / optional deploy
```

Такой вариант позволяет:

- не добавлять Jenkinsfile в application repository;
- менять локальный pipeline независимо от исходного корпоративного CI;
- выдавать Jenkins только минимальный read-доступ к application repositories;
- хранить deploy scripts и инфраструктурные Dockerfiles отдельно от приложения;
- явно различать checkout pipeline-конфигурации и checkout приложения.

Если команда проекта предпочитает хранить Jenkinsfile рядом с кодом, можно использовать один application repository. Это должно быть осознанным проектным решением, а не скрытым отличием от общего процесса.

---

## 3. Проверить готовность инфраструктуры

Перед подключением каждого проекта проверить:

```text
Jenkins controller доступен
docker-agent online
built-in node имеет 0 executors
Forgejo доступен
SonarQube имеет статус UP
Docker daemon доступен agent
```

На Fedora:

```bash
sudo docker exec jenkins-agent docker version
```

```bash
sudo docker exec jenkins-agent getent hosts forgejo
```

```bash
sudo docker exec jenkins-agent curl -fsS http://forgejo:3000/api/healthz
```

```bash
sudo docker run --rm --network sonarqube curlimages/curl:8.16.0 \
  -fsS http://sonarqube:9000/api/system/status
```

Проверить наличие Docker networks, которые использует pipeline:

```bash
sudo docker network inspect infrastructure >/dev/null
```

```bash
sudo docker network inspect sonarqube >/dev/null
```

Не подключать build container к сетям без необходимости. Обычные compile/test containers используют default network; scanner подключается к сети, где доступен SonarQube; runtime deploy использует отдельную сеть проекта.

---

## 4. Проверить Jenkins plugins

Открыть:

```text
Manage Jenkins → Plugins → Installed plugins
```

Для базовой схемы нужны:

```text
Pipeline
Git
Credentials Binding
JUnit
SonarQube Scanner
Pipeline: Stage View
```

Plugin ID визуального представления стадий:

```text
pipeline-stage-view
```

`Docker Pipeline` (`docker-workflow`) не обязателен, если Jenkinsfile запускает контейнеры обычными командами `docker run` и `docker build` через Docker CLI agent.

После установки или обновления plugins выполнить безопасный restart Jenkins только после завершения активных jobs, затем убедиться, что agent снова `online`.

---

## 5. Выдать Jenkins доступ к Forgejo

### 5.1. Выбрать модель доступа

Если Jenkins читает несколько repositories, использовать отдельную сервисную учётную запись Forgejo. Repository deploy key подходит только для ограниченного сценария одного репозитория.

Рекомендуемые свойства учётной записи:

```text
Admin:      off
Restricted: on, если доступно
Access:     Read только к repositories в scope CI
```

Не использовать личную учётную запись разработчика и не выдавать организации глобальный write-доступ.

В инструкции проекта зафиксировать:

- имя service account;
- список доступных repositories;
- permission для каждого repository;
- Jenkins credential ID.

### 5.2. Создать SSH key

Ключ создаётся на Fedora, с отдельным именем для его назначения:

```bash
ssh-keygen -t ed25519 -a 100 \
  -C "jenkins-<scope>-read" \
  -f ~/.ssh/id_ed25519_jenkins_<scope>
```

Если файл уже существует, сначала проверить его назначение и не подтверждать перезапись автоматически. Passphrase сохранить в Jenkins Credentials вместе с private key.

Public key добавить в:

```text
Forgejo → User Settings → SSH / GPG Keys → Add Key
```

Проверить именно созданный ключ, не полагаясь на default identities из `~/.ssh/config`:

```bash
ssh -i ~/.ssh/id_ed25519_jenkins_<scope> \
  -o IdentitiesOnly=yes \
  -T -p 2222 git@<forgejo-host>
```

Затем проверить чтение каждой требуемой ветки:

```bash
GIT_SSH_COMMAND='ssh -i ~/.ssh/id_ed25519_jenkins_<scope> -o IdentitiesOnly=yes' \
  git ls-remote \
  ssh://git@<forgejo-host>:2222/<owner>/<repository>.git \
  refs/heads/<branch>
```

### 5.3. Создать Jenkins credential

Открыть:

```text
Manage Jenkins
→ Credentials
→ System
→ Global credentials
→ Add Credentials
```

Заполнить:

```text
Kind:        SSH Username with private key
Scope:       Global
ID:          выбранный стабильный credential ID
Username:    git
Private Key: Enter directly
Passphrase:  passphrase этой пары ключей
Description: назначение и границы доступа
```

Вставляется весь private key, включая:

```text
-----BEGIN OPENSSH PRIVATE KEY-----
...
-----END OPENSSH PRIVATE KEY-----
```

Файл `.pub` в credential не вставляется.

### 5.4. Проверить SSH host key Forgejo

Сначала сравнить fingerprint ключа из доверенного локального хранилища Forgejo с ключом опубликованного SSH-порта:

```bash
sudo ssh-keygen -lf /srv/forgejo/data/ssh/ssh_host_ed25519_key.pub
```

```bash

ssh-keyscan -p 2222 -t ed25519 <forgejo-host> 2>/dev/null \
  | ssh-keygen -lf -
```

Если host-файл находится только внутри container:

```bash
sudo docker exec forgejo \
  ssh-keygen -lf /data/ssh/ssh_host_ed25519_key.pub
```

После полного совпадения `SHA256:...` получить строку host key:

```bash
ssh-keyscan -p 2222 -t ed25519 <forgejo-host> 2>/dev/null
```

В Jenkins открыть:

```text
Manage Jenkins
→ Security
→ Git Host Key Verification Configuration
→ Manually provided keys
```

Вставить полную строку вида:

```text
[<forgejo-host>]:2222 ssh-ed25519 AAAAC3...
```

Сам fingerprint `SHA256:...` в это поле не вставляется.

---

## 6. Подготовить build dependencies и caches

### 6.1. Проверить внешние и внутренние repositories

До первой Jenkins build проверить из отдельного container доступ ко всем dependency endpoints приложения:

```bash
sudo docker run --rm curlimages/curl:8.16.0 \
  --silent --show-error \
  --output /dev/null \
  --write-out '%{http_code}\n' \
  <dependency-repository-url>
```

HTTP `200`, redirect или auth response подтверждают сетевую доступность endpoint. `000`, timeout и `No route to host` требуют исправления маршрута/VPN до запуска pipeline.

### 6.2. Подготовить build images

В инструкции проекта перечислить точные tags всех images и заранее получить их на Fedora:

```bash
sudo docker pull <build-image>
```

```bash
sudo docker pull <test-dependency-image>
```

```bash
sudo docker pull <scanner-image>
```

```bash
sudo docker pull <runtime-image>
```

Не использовать плавающий `latest` для воспроизводимых pipeline.

### 6.3. Создать постоянные caches

Caches хранятся вне Jenkins workspace, например:

```text
/srv/jenkins/cache/<project>-gradle
/srv/jenkins/cache/<project>-npm
/srv/jenkins/cache/<project>-sonar
```

Создать только каталоги, нужные проекту:

```bash
sudo mkdir -p /srv/jenkins/cache/<cache-name>
```

```bash
sudo chown -R <agent-uid>:<agent-gid> /srv/jenkins/cache/<cache-name>
```

```bash
sudo chmod 750 /srv/jenkins/cache/<cache-name>
```

UID/GID должны совпадать с `--user` build container. Cache переживает `deleteDir()` и не должен находиться внутри application checkout.

Не запускать build container от `root` с тем же cache: он создаст файлы, недоступные непривилегированным последующим builds.

---

## 7. Проверить глобальную интеграцию SonarQube

Открыть:

```text
Manage Jenkins → System → SonarQube installations
```

Ожидается одна глобальная установка:

```text
Name:                        SonarQube
Server URL:                  http://sonarqube:9000
Server authentication token: sonarqube-jenkins-token
Advanced → Webhook Secret:   sonarqube-webhook-secret
```

Это два разных secrets:

- `sonarqube-jenkins-token` разрешает scanner отправлять анализ;
- `sonarqube-webhook-secret` проверяет callback Quality Gate.

В SonarQube должен существовать webhook:

```text
Name:   Jenkins
URL:    http://jenkins:8080/sonarqube-webhook/
Secret: значение Jenkins credential sonarqube-webhook-secret
```

Завершающий `/` обязателен. Имена `jenkins` и `sonarqube` являются DNS-именами containers в общей Docker network, а не пользовательскими aliases Fedora.

Pipeline использует точное имя установки:

```groovy
withSonarQubeEnv('SonarQube') {
    // scanner command
}
```

Для scanner, запущенного внутри Docker, metadata обязательно сохранить в Jenkins workspace:

```text
--volume "${APP_WORKSPACE}:/usr/src"
--workdir /usr/src
-Dsonar.scanner.metadataFilePath=/usr/src/.scannerwork/report-task.txt
```

Иначе анализ загрузится, но `waitForQualityGate` не получит task ID.

---

## 8. Спроектировать pipeline repository

В отдельном приватном Forgejo repository рекомендуется структура:

```text
<pipeline-repository>/
├── <project>-<branch>/
│   ├── Jenkinsfile
│   ├── Dockerfile.runtime       # если нужен
│   └── deploy-<environment>.sh  # после проектирования deploy
└── ...
```

Application repository checkout выполняется явно в `application/`. Default Declarative checkout получает pipeline repository и создаёт колонку `Declarative: Checkout SCM`.

Минимальная последовательность стадий:

```text
Declarative: Checkout SCM
→ Checkout application
→ Check branch
→ Configure environment
→ Prepare build image
→ Compile
→ Test
→ SonarQube analysis
→ Quality Gate
→ Build/package
→ Deploy (conditional)
→ Declarative: Post Actions
```

Правила pipeline:

- использовать `disableConcurrentBuilds()`;
- ограничить историю через `buildDiscarder`;
- задавать общий timeout;
- запускать containers от непривилегированного UID/GID;
- монтировать только необходимые paths и Docker socket;
- публиковать test reports и artifacts;
- удалять временные containers в `post { always { ... } }`;
- выполнять `deleteDir()` после публикации результатов;
- не повторять compile внутри runtime Docker build;
- не включать deploy по умолчанию до готовности healthcheck и rollback.

---

## 9. Создать Jenkins job из SCM

Открыть:

```text
Jenkins → New Item
```

Создать item типа `Pipeline`. Рекомендуемые общие настройки:

```text
Discard old builds:              on
Days to keep builds:             14
Max # of builds to keep:         10
Do not allow concurrent builds:  on
```

В разделе **Pipeline**:

```text
Definition:          Pipeline script from SCM
SCM:                 Git
Repository URL:      SSH URL pipeline repository
Credentials:         credential из проектной инструкции
Branch:              */main
Script Path:         <project>-<branch>/Jenkinsfile
Lightweight checkout: off для первого диагностического запуска
```

После первой стабильной сборки lightweight checkout можно проверить отдельно. При ошибке repository access сначала исправить credential и host-key verification, не менять Jenkinsfile.

---

## 10. SonarQube projects и branch strategy

SonarQube Community Build не используется как полноценный branch-analysis механизм коммерческих editions. Для независимых сборок важных долгоживущих веток назначать отдельные project keys и jobs:

```text
<application>-dev
<application>-main
```

Не переключать один project key между `dev` и `main`: история метрик и Quality Gate смешается.

Первый анализ может создать project автоматически, если технический token имеет `Create Projects` и `Execute Analysis`. В противном случае project создаётся заранее, а пользователю анализа выдаётся `Execute Analysis`.

---

## 11. Первый контрольный запуск

Первый запуск выполнять вручную с отключённым deploy. В Stage View должны быть зелёными все стадии до deploy; условный deploy остаётся серым.

Проверить:

- checkout pipeline repository;
- checkout точного application commit;
- версию build runtime;
- test results;
- coverage report;
- Sonar analysis dashboard;
- webhook delivery HTTP `200`;
- итоговый Quality Gate;
- packaged artifact/runtime image;
- отсутствие зависших build/test containers.

Quality Gate `OK` не доказывает наличие тестов. Если тестов нет, pipeline должен явно сообщать об этом, а проектная инструкция — фиксировать отсутствие coverage.

---

## 12. Автоматический trigger

Job с `Pipeline script from SCM` по умолчанию отслеживает pipeline repository, а не application repository, который клонируется внутри стадии. Поэтому `pollSCM` pipeline repository не является trigger по изменениям приложения.

После нескольких успешных ручных builds выбрать один способ:

- Forgejo webhook application repository через установленный Jenkins trigger plugin;
- отдельная служебная trigger job;
- ручной запуск для редко меняющихся repositories.

В проектной инструкции зафиксировать repository, события, branch filter и Jenkins endpoint. Не включать webhook без branch filter, если одна job предназначена только для одной ветки.

---

## 13. Deploy contract

Deploy включается только после отдельного проектирования runtime. До этого параметр вроде `DEPLOY_DEV` имеет default `false`.

До активации определить:

- target host или cluster;
- runtime Dockerfiles без повторной сборки исходников;
- Compose/Kubernetes project name;
- networks, ports и DNS names;
- database и migration policy;
- persistent volumes;
- runtime credentials;
- healthcheck и startup timeout;
- rollback на предыдущий immutable image tag;
- retention images;
- очистку только ресурсов текущего проекта.

Доступ к host Docker socket означает, что `docker run`/`docker compose` из Jenkins agent изменяет Docker daemon Fedora-хоста. Это является локальным deploy на сервер, если deploy script явно не отправляет image в registry или на удалённую систему.

Deploy script должен получать immutable image tag, завершаться ненулевым кодом при провале healthcheck и не выводить secrets.

---

## 14. Общая диагностика

### 14.1. Stage View не появился

Проверить plugin `Pipeline: Stage View`, наличие завершённой build и явных `stage(...)` в Declarative Jenkinsfile.

### 14.2. Нет `Declarative: Checkout SCM`

Проверить:

- job использует `Pipeline script from SCM`;
- Jenkinsfile содержит `pipeline { ... }`;
- default checkout не отключён через `skipDefaultCheckout(true)`.

### 14.3. Forgejo checkout не работает

Проверить network health, точный Clone URL, credential ID, repository permission и host key.

При `Load key ... error in libcrypto` проверить private key без вывода содержимого:

```bash
ssh-keygen -y -f ~/.ssh/id_ed25519_jenkins_<scope> >/dev/null
```

```bash
head -n 1 ~/.ssh/id_ed25519_jenkins_<scope>
```

```bash
tail -n 1 ~/.ssh/id_ed25519_jenkins_<scope>
```

### 14.4. Docker socket недоступен

```bash
sudo docker exec jenkins-agent id
```

```bash
sudo docker exec jenkins-agent stat -c '%u:%g %a' /var/run/docker.sock
```

```bash
sudo docker exec jenkins-agent docker version
```

Исправить группы основного agent. Не добавлять `--privileged` как обход.

### 14.5. Cache возвращает `EACCES`

Проверить владельца host cache и UID/GID container. Исправлять только точный каталог проекта:

```bash
sudo chown -R <agent-uid>:<agent-gid> /srv/jenkins/cache/<cache-name>
```

### 14.6. Scanner завершился, но Jenkins не знает task ID

При `Unable to locate 'report-task.txt'` проверить volume, workdir и `sonar.scanner.metadataFilePath` из раздела 7.

### 14.7. Quality Gate ждёт callback

Проверить webhook URL, завершающий `/`, последнюю delivery и HTTP `200`.

При `The incoming webhook didn't match the configured webhook secret` заменить secret одним новым значением сразу в Jenkins credential и SonarQube webhook. Проверить отсутствие duplicate global/project webhooks на тот же endpoint.

Не использовать analysis token как webhook secret.

---

## 15. Контрольная точка подключения проекта

Проект считается подключённым к общему CI, когда:

- service account имеет минимальные repository permissions;
- SSH credential и host key проверены;
- job читает Jenkinsfile из SCM;
- application checkout получает ожидаемую ветку и commit;
- build выполняется на выделенном agent;
- test results и coverage публикуются либо явно зафиксировано их отсутствие;
- SonarQube использует отдельный project key;
- Quality Gate возвращается через проверенный webhook;
- плохой Quality Gate останавливает package/deploy;
- artifact или runtime image создаётся без повторной компиляции;
- deploy по умолчанию выключен до готовности runtime contract;
- после job не остаются временные containers;
- проектная инструкция содержит только значения и особенности этого приложения.

---

## 16. Ссылки

- [Jenkins: основная инструкция](../2-cicd/%5BDeprecated%5D%20Jenkins/Jenkins.md)
- [SonarQube: установка и подключение](../3-sonarqube/SonarQube.md)
- [Jenkins Pipeline: Stage View](https://plugins.jenkins.io/pipeline-stage-view/)
- [Jenkins Declarative Pipeline syntax](https://www.jenkins.io/doc/book/pipeline/syntax/)
- [SonarQube: Jenkins Quality Gate](https://docs.sonarsource.com/sonarqube-community-build/analyzing-source-code/ci-integration/jenkins-integration/pipeline-pause)
- [SonarScanner CLI Docker image](https://hub.docker.com/r/sonarsource/sonar-scanner-cli)
- [Forgejo repository permissions](https://forgejo.org/docs/latest/user/repo-permissions/)
