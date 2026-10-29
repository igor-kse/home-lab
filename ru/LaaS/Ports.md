# Реестр инфраструктурных портов

Краткий источник истины по портам ноутбука `elitebook-server`. Подробная настройка каждого сервиса остаётся в его собственной инструкции.

Текущий LAN IP сервера: `192.168.100.220`. Если адрес изменится, одновременно обновить `.env` сервисов и этот реестр.

## Утверждённые назначения

| Сервис | Доступ с хоста или LAN | Внутри контейнера | Область доступа | Статус | Назначение |
|---|---:|---:|---|---|---|
| Fedora SSH | `22/tcp` | — | LAN; в будущем LAN/VPN | действует | Администрирование сервера |
| GitLab Web | `192.168.100.220:8929/tcp` | `8929/tcp` | LAN; позднее через Caddy | вводится | Web UI и API GitLab |
| GitLab SSH | `192.168.100.220:2424/tcp` | `22/tcp` | LAN | вводится | Git over SSH; порт включается в clone URL GitLab |
| Forgejo Web | `192.168.100.220:3000/tcp` | `3000/tcp` | LAN | legacy до удаления | Старый Web UI на время миграции в GitLab |
| Forgejo SSH | `192.168.100.220:2222/tcp` | `22/tcp` | LAN | legacy до удаления | Старый Git over SSH на время миграции |
| Jenkins Web | `192.168.100.220:8080/tcp` | `8080/tcp` | LAN | legacy до замены | Старый CI/CD на время переноса pipeline в GitLab CI/CD |
| SonarQube Web | `192.168.100.220:9000/tcp` | `9000/tcp` | LAN; позднее через Caddy | зарезервирован | Web UI, API и приём результатов анализа от CI jobs |
| Plane Web | `0.0.0.0:3001/tcp` | `80/tcp` | только доверенная LAN-зона firewalld; позднее через Caddy | утверждён, не развёрнут | Web UI и API task tracker; official Compose proxy публикуется в host mode |
| Plane HTTPS | `0.0.0.0:3443/tcp` | `443/tcp` | закрыт firewall на первом этапе | зарезервирован | Резерв встроенного proxy Plane; первый этап использует HTTP `3001` |
| postgres-main | `192.168.100.220:15432/tcp` | `5432/tcp` | LAN | действует | pgAdmin и другие внешние клиенты PostgreSQL |
| postgres-main | не публикуется отдельно | `postgres-main:5432` | внутренняя Docker-сеть `infrastructure` | действует | Контейнерные приложения с отдельными ролями и базами |

Целевой клиентский SSH URL GitLab имеет вид `ssh://git@192.168.100.220:2424/OWNER/REPOSITORY.git`. До завершения миграции старый URL Forgejo `ssh://git@192.168.100.220:2222/OWNER/REPOSITORY.git` остаётся доступным. Выбор отдельных ключей для пользователя `git` настраивается по соответствующим инструкциям сервисов.

Self-managed GitLab Runner не требует входящего host port: Runner сам устанавливает исходящее соединение с GitLab. Порты build-контейнеров добавляются только при реальной необходимости конкретного pipeline или приложения.

## Уже занято вне текущих инструкций

Эти сервисы находятся вне scope текущей настройки, но занимают host ports и должны учитываться при выборе новых назначений.

| Сервис | Host binding | Container port | Примечание |
|---|---:|---:|---|
| dev-postgres | `0.0.0.0:15000/tcp` | `5432/tcp` | Существующий отдельный PostgreSQL |
| pgAdmin | `0.0.0.0:15100/tcp` | `80/tcp` | Существующий отдельный pgAdmin |

Привязка к `0.0.0.0` означает прослушивание всех IPv4-интерфейсов хоста. Изменение этих двух существующих сервисов в текущие инструкции не входит.

## Планируемые порты

Строки в этом разделе не считаются окончательной резервацией, пока не появилась инструкция и Compose-конфигурация соответствующего сервиса.

| Сервис | Предполагаемый порт | Статус |
|---|---:|---|
| Caddy HTTP | `80/tcp` | план |
| Caddy HTTPS | `443/tcp` | план |
| Pet project web | `18080/tcp` | архитектурный пример, не утверждён |

После внедрения Caddy прямой LAN-доступ к web-портам приложений может быть закрыт. В таком случае в разделе утверждённых назначений останутся `80/443` для Caddy, а внутренние порты сервисов будут доступны только через Docker-сети.

Git-over-SSH не проксируется обычной HTTP-конфигурацией Caddy. Порт GitLab `2424/tcp` остаётся отдельным, пока не будет принято другое решение для SSH.

## Правила ведения

1. Перед назначением нового host port проверить этот файл, `docker ps` и `sudo ss -lntp`.
2. Указывать отдельно host binding и container port: `HOST_IP:HOST_PORT -> CONTAINER_PORT`.
3. Для LAN-сервисов привязывать порт к конкретному LAN IP, а не к `0.0.0.0`, если нет отдельной причины поступить иначе.
4. Не считать номер порта средством защиты; область доступа задаётся адресом привязки, Docker-сетями, firewall и аутентификацией.
5. Не настраивать port forwarding на домашнем роутере без отдельного решения о публикации сервиса в интернет.
6. При добавлении или удалении публикации обновлять этот реестр одновременно с инструкцией сервиса.
7. Архитектурные примеры не резервируют порт автоматически.

## Связанные инструкции

- [Fedora: первоначальная настройка](preparation/0-server-initial/Fedora%20commands.md)
- [postgres-main](preparation/0-server-initial/Postgres-main.md)
- [Forgejo — deprecated](preparation/1-git-repository/%5BDeprecated%5D%20Forgejo.md)
- [GitLab](preparation/1-git-repository/GitLab.md)
- [Jenkins — legacy](preparation/2-cicd/%5BDeprecated%5D%20Jenkins/Jenkins.md)
- [SonarQube](preparation/3-sonarqube/SonarQube.md)
- [CI/CD integration — deprecated](preparation/4-ci-cd-integration/%5BDeprecated%5D%20Jenkins%20-%20CI-CD-integration.md)
- [Plane](preparation/5-task-tracking/Plane.md)
- [Plane MCP](preparation/5-task-tracking/Plane-MCP.md)
- [Reverse proxy](Reverse-proxy.md)
