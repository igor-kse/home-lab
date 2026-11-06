# SSH-доступ к homeLab под engineer

Обновлено: 6 ноября 2026. Продолжение [базовой настройки WSL](WSL-setup.md). Следующий шаг — [VS Code через SSH](VSCode-WSL-Setup.md).

Windows SSH-клиент подключается к Ubuntu в WSL как engineer через 127.0.0.1:22222. Приватный ключ остаётся в Windows. Automount Windows-дисков и Windows interop остаются выключенными. Это отдельный доступ человека; launcher по-прежнему запускает агентов под agent.

В ходе настройки подтверждены вход новым ключом, доступ из VS Code и остановка SSH после закрытия удерживающей WSL-вкладки. Фоновое удержание приведено ниже как способ работы без этой вкладки. Docker/Testcontainers и mise этим документом не настраиваются.

## 1. Проверить исходное состояние

Команды PowerShell выполняйте при приглашении `PS C:\Users\Igor>`. При `engineer@...$` вы уже в Linux; `exit` возвращает из SSH в PowerShell.

В Windows PowerShell 7:

Файл скрипта: [WSL-SSH-Setup.block-001.ps1](scripts-WSL-SSH-Setup/WSL-SSH-Setup.block-001.ps1).

```powershell
wsl -d homeLab -u root -- sh -c 'command -v sshd; ps -p 1 -o comm=; passwd -S engineer; ss -lntp'
Get-Command ssh, ssh-keygen, ssh-add
```

В проверенной среде PID 1 — systemd; sshd первоначально отсутствовал. Статус engineer был P (пароль установлен). Если статус L или SSH уже настроен, сначала разберите существующую конфигурацию; не разблокируйте аккаунт и не заменяйте настройки автоматически. Членство engineer в sudo не требуется для этих команд: административные действия выполняются через Windows `wsl -u root`.

## 2. Включить localhost forwarding

В PowerShell:

Файл скрипта: [WSL-SSH-Setup.block-002.ps1](scripts-WSL-SSH-Setup/WSL-SSH-Setup.block-002.ps1).

```powershell
notepad "$env:USERPROFILE\.wslconfig"
```

Для существующего режима NAT измените только `localhostForwarding` в имеющейся секции:

```ini
[wsl2]
networkingMode=nat
localhostForwarding=true
```

Сохраните прочие параметры. Не создавайте повторную секцию. Для mirrored этот рецепт не переносите автоматически. Сохраните работу и завершите агентские сессии перед применением:

Файл скрипта: [WSL-SSH-Setup.block-003.ps1](scripts-WSL-SSH-Setup/WSL-SSH-Setup.block-003.ps1).

```powershell
wsl --shutdown
```

Это останавливает все дистрибутивы и может затронуть Docker Desktop.

## 3. Удерживать WSL запущенной

Службы systemd сами по себе не удерживают WSL. В нашей сессии короткие вызовы wsl запускали дистрибутив, а затем SSH штатно завершался; снаружи возникал Connection refused.

Для диагностики можно оставить открытой вкладку `wsl -d homeLab -u engineer`. Для повседневной работы запустите из PowerShell скрытый процесс:

Файл скрипта: [WSL-SSH-Setup.block-004.ps1](scripts-WSL-SSH-Setup/WSL-SSH-Setup.block-004.ps1).

```powershell
Start-Process -FilePath wsl.exe -ArgumentList '-d','homeLab','-u','engineer','--','sleep','infinity' -WindowStyle Hidden
```

Запускайте один раз после загрузки Windows или завершения WSL, а не при каждом подключении. PowerShell после этого можно закрыть. Это не автозапуск Windows и не watchdog: после остановки WSL команду нужно повторить.

## 4. Создать ключ на Windows

В этой установке рабочий ключ называется homelab_engineer_v2. Если он уже работает, пропустите генерацию.

Файл скрипта: [WSL-SSH-Setup.block-005.ps1](scripts-WSL-SSH-Setup/WSL-SSH-Setup.block-005.ps1).

```powershell
if (Test-Path "$env:USERPROFILE\.ssh\homelab_engineer_v2") { throw 'Key already exists; reuse it or choose a new filename' }
ssh-keygen -t ed25519 -f "$env:USERPROFILE\.ssh\homelab_engineer_v2" -C "Windows-to-homeLab-engineer-v2"
```

Задайте passphrase и сохраните в менеджере паролей. Это пароль ключа, не пароль Windows/engineer. Не перезаписывайте существующий ключ. Публичную часть добавьте один раз:

Файл скрипта: [WSL-SSH-Setup.block-006.ps1](scripts-WSL-SSH-Setup/WSL-SSH-Setup.block-006.ps1).

```powershell
Get-Content "$env:USERPROFILE\.ssh\homelab_engineer_v2.pub" |
    wsl -d homeLab -u engineer -- sh -c 'umask 077; mkdir -p ~/.ssh; tr -d "\r" >> ~/.ssh/authorized_keys; chmod 700 ~/.ssh; chmod 600 ~/.ssh/authorized_keys'
```

Приватный файл без расширения .pub в WSL не копируется.

## 5. Установить SSH-сервер

В PowerShell откройте административную Linux-оболочку:

Файл скрипта: [WSL-SSH-Setup.block-007.ps1](scripts-WSL-SSH-Setup/WSL-SSH-Setup.block-007.ps1).

```powershell
wsl -d homeLab -u root
```

Следующие команды — Bash внутри WSL, для новой установки:

Файл скрипта: [WSL-SSH-Setup.block-008.sh](scripts-WSL-SSH-Setup/WSL-SSH-Setup.block-008.sh).

```bash
apt update
apt install openssh-server
systemctl disable --now ssh.socket
systemctl stop ssh.service
```

Создайте файл, если такого файла ещё нет; при повторной настройке отредактируйте существующий:

Файл скрипта: [WSL-SSH-Setup.block-009.sh](scripts-WSL-SSH-Setup/WSL-SSH-Setup.block-009.sh).

```bash
test ! -e /etc/ssh/sshd_config.d/00-homelab.conf && cat > /etc/ssh/sshd_config.d/00-homelab.conf <<'EOF'
Port 22222
ListenAddress 127.0.0.1
PermitRootLogin no
AllowUsers engineer
PubkeyAuthentication yes
PasswordAuthentication no
KbdInteractiveAuthentication no
AllowAgentForwarding no
X11Forwarding no
AllowTcpForwarding local
GatewayPorts no
EOF
```

Локальный TCP forwarding нужен Remote SSH. Проверка и запуск:

Файл скрипта: [WSL-SSH-Setup.block-010.sh](scripts-WSL-SSH-Setup/WSL-SSH-Setup.block-010.sh).

```bash
/usr/sbin/sshd -t && systemctl enable --now ssh.service
/usr/sbin/sshd -T | grep -E '^(port|listenaddress|allowusers|passwordauthentication|kbdinteractiveauthentication|permitrootlogin|allowtcpforwarding) '
ss -lntp
```

Ожидаются порт 22222, слушатель только 127.0.0.1:22222, AllowUsers engineer и отключённый парольный/root-вход. При изменении уже работающей конфигурации после успешного `sshd -t` нужен `systemctl restart ssh.service`. Вернитесь в PowerShell через `exit`.

## 6. Проверить вход и сохранить профиль

Файл скрипта: [WSL-SSH-Setup.block-011.ps1](scripts-WSL-SSH-Setup/WSL-SSH-Setup.block-011.ps1).

```powershell
ssh -p 22222 -i "$env:USERPROFILE\.ssh\homelab_engineer_v2" -o IdentitiesOnly=yes -o ForwardAgent=no engineer@127.0.0.1
```

При первом подключении сравните отпечаток хоста с выводом в отдельном PowerShell:

Файл скрипта: [WSL-SSH-Setup.block-012.ps1](scripts-WSL-SSH-Setup/WSL-SSH-Setup.block-012.ps1).

```powershell
wsl -d homeLab -u root -- ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub
```

После входа `whoami` должен показать engineer. Не запускайте Windows-команду SSH повторно внутри Linux. Выполните `exit`, затем откройте Windows SSH config:

Файл скрипта: [WSL-SSH-Setup.block-013.ps1](scripts-WSL-SSH-Setup/WSL-SSH-Setup.block-013.ps1).

```powershell
notepad "$env:USERPROFILE\.ssh\config"
```

Сохраните существующие GitLab-записи. Если файл заканчивается `Match all`, добавьте после него:

```sshconfig
Host homelab-engineer
    HostName 127.0.0.1
    Port 22222
    User engineer
    IdentityFile C:/Users/Igor/.ssh/homelab_engineer_v2
    IdentitiesOnly yes
    ForwardAgent no
```

Путь рассчитан на Windows-пользователя Igor. Для другого пользователя измените его.

Файл скрипта: [WSL-SSH-Setup.block-014.ps1](scripts-WSL-SSH-Setup/WSL-SSH-Setup.block-014.ps1).

```powershell
ssh homelab-engineer
```

## 7. Пароль ключа и Windows SSH-agent

Чтобы VS Code не запрашивал passphrase через свой диалог:

Файл скрипта: [WSL-SSH-Setup.block-015.ps1](scripts-WSL-SSH-Setup/WSL-SSH-Setup.block-015.ps1).

```powershell
ssh-add "$env:USERPROFILE\.ssh\homelab_engineer_v2"
ssh-add -l
```

Ожидается Identity added. Если служба недоступна, проверьте `Get-Service ssh-agent`; запуск службы выполняется в PowerShell администратора (`Start-Service ssh-agent`; если Disabled — сначала `Set-Service ssh-agent -StartupType Manual`). Сам ключ добавляйте в обычной пользовательской сессии. ForwardAgent no сохраняется: Windows-agent не передаётся в WSL.

При Bad passphrase проверьте раскладку, Caps Lock и пароль командой `ssh-keygen -y -f "$env:USERPROFILE\.ssh\homelab_engineer_v2"`. Приватный ключ и passphrase не публикуйте. Вывод публичного ключа допустим.

При замене ключа сначала подтвердите вход новым. Затем удалите только строку старого публичного ключа из /home/engineer/.ssh/authorized_keys, выгрузите его через ssh-add -d и удалите старую пару Windows. Комментарии могут совпадать: сверяйте отпечатки, особенно если v2 ранее перезаписывался. Старый доступ не считается отозванным, пока его публичная часть есть в authorized_keys.

## 8. Диагностика и завершение работы

| Симптом | Что проверить |
| --- | --- |
| Connection refused | WSL запущена, SSH active, слушатель 22222, localhostForwarding=true применён |
| Bad passphrase | Пароль приватного ключа на Windows; сервер здесь не участвует |
| Permission denied (publickey) | IdentityFile, совпадение отпечатков, права и журнал SSH |
| Путь :USERPROFILE не найден | PowerShell-команда ошибочно выполнена в Bash |
| После закрытия терминала всё пропало | Запустить фоновое удержание из раздела 3 |

Из PowerShell:

Файл скрипта: [WSL-SSH-Setup.block-016.ps1](scripts-WSL-SSH-Setup/WSL-SSH-Setup.block-016.ps1).

```powershell
wsl -d homeLab -u root -- systemctl status ssh.service --no-pager -l
wsl -d homeLab -u root -- ss -lntp
wsl -d homeLab -u root -- journalctl -u ssh.service --since "3 minutes ago" --no-pager
wsl -d homeLab -u root -- ls -ld /home/engineer /home/engineer/.ssh /home/engineer/.ssh/authorized_keys
ssh-keygen -lf "$env:USERPROFILE\.ssh\homelab_engineer_v2.pub"
wsl -d homeLab -u root -- ssh-keygen -lf /home/engineer/.ssh/authorized_keys
```

Владелец — engineer, home/.ssh — 700, authorized_keys — 600. После сохранения работы и завершения агентских сессий остановить homeLab можно явно:

Файл скрипта: [WSL-SSH-Setup.block-017.ps1](scripts-WSL-SSH-Setup/WSL-SSH-Setup.block-017.ps1).

```powershell
wsl --terminate homeLab
```

Это завершает IDE backend и все процессы homeLab; не добавляйте команду в обычное завершение launcher.

Источники: [сеть WSL](https://learn.microsoft.com/en-us/windows/wsl/networking), [systemd и время жизни WSL](https://learn.microsoft.com/en-us/windows/wsl/systemd).

