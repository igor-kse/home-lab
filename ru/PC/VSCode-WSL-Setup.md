# VS Code для homeLab через Remote SSH

Обновлено: 6 ноября 2026. Сначала выполните [настройку SSH](WSL-SSH-Setup.md). Вход `ssh homelab-engineer` из Windows должен работать.

## Почему Remote SSH

В этой установке Windows-диски не монтируются автоматически. Расширение WSL пыталось запустить скрипт из Windows-каталога расширений и завершалось с Failed to translate и /scripts/wslServer.sh: not found. Подключение через Remote SSH успешно открыло проект под engineer без включения automount/interop.

## Первое подключение

1. В локальном Windows VS Code откройте Extensions через Ctrl+Shift+X.
2. Найдите `@id:ms-vscode-remote.remote-ssh` и установите Remote - SSH от Microsoft. Расширение WSL — отдельное расширение.
3. Удерживайте homeLab запущенным по разделу 3 SSH-инструкции.
4. Ctrl+Shift+P → Remote-SSH: Connect to Host → homelab-engineer.
5. Если спросит платформу, выберите Linux.
6. При запросе passphrase введите пароль нового ключа v2. Удобнее заранее выполнить ssh-add в Windows по SSH-инструкции.
7. Дождитесь установки VS Code Server и состояния SSH: homelab-engineer.
8. File → Open Folder → /builds/workspace/elinotify/backend. Для просмотра всех проектов можно открыть /builds/workspace.

Выбирайте профиль homelab-engineer, не вставляйте длинную Windows-команду с путём ключа в поле имени хоста. Ошибка SSH user name cannot include the character \\ означает неверно разобранное имя пользователя; в SSH config должно быть User engineer.

## Терминал и ежедневная работа

Terminal → New Terminal (Ctrl+Shift+`). В терминале VS Code:

Файл скрипта: [VSCode-WSL-Setup.block-001.sh](scripts-VSCode-WSL-Setup/VSCode-WSL-Setup.block-001.sh).

```bash
whoami
pwd
```

Ожидаются engineer и каталог открытого проекта. Команды Linux, Git и сборки выполняются в WSL. PowerShell-команды запускайте в отдельном Windows-терминале.

Порядок начала дня: запустить фоновое удержание WSL, проверить вход SSH при необходимости, подключиться к homelab-engineer и открыть проект. Закрытие терминала внутри VS Code не заменяет удержание WSL со стороны Windows. После перезагрузки/terminate удержание нужно запустить снова.

Агенты запускаются отдельно через startAgent.ps1 под agent. Пока агент работает с выбранным проектом, не редактируйте его, не собирайте и не переключайте ветки параллельно. Python/mise, расширения языков и Docker/Testcontainers настраиваются отдельно.

Если Tab не дополняет /builds/workspace, примените [исправление ACL engineer](launcher/first-run.md#tab-и-просмотр-builds-от-engineer).

## Если подключение зависло

| Симптом | Действие |
| --- | --- |
| Нет Remote-SSH: Connect to Host | Установить/включить Remote - SSH в локальном Windows VS Code |
| Initializing VS Code Server | Открыть журнал Remote - SSH; статус сам по себе не объясняет причину |
| Bad passphrase / три запроса пароля | Проверить пароль ключа и выполнить ssh-add в Windows |
| Connection refused | Проверить удержание WSL и ssh.service по SSH-инструкции |
| Failed to translate / wslServer.sh | Используется старое подключение WSL; выбрать SSH-профиль |
| Пустое окно настроек | Открыть отдельное локальное окно VS Code; настройки доступны через Preferences: Open User Settings (JSON) |

Лог: Ctrl+Shift+P → Remote-SSH: Show Log либо View → Output → канал Remote - SSH. Журнал WSL описывает другое подключение и для диагностики SSH не подходит.

Если интерфейс не показывает журнал, найдите самый свежий файл из Windows PowerShell:

Файл скрипта: [VSCode-WSL-Setup.block-002.ps1](scripts-VSCode-WSL-Setup/VSCode-WSL-Setup.block-002.ps1).

```powershell
$sshLog = Get-ChildItem -LiteralPath (Join-Path $env:APPDATA 'Code\logs') -Recurse -File |
    Where-Object { $_.Name -like '*Remote - SSH*' } |
    Sort-Object LastWriteTime -Descending |
    Select-Object -First 1
if ($sshLog) {
    $sshLog.FullName
    Get-Content -LiteralPath $sshLog.FullName -Tail 100
} else {
    Write-Host 'Remote SSH log not found in the standard VS Code profile.'
}
```

Сверьте время и имя хоста: при нескольких окнах самый свежий лог может относиться к другому подключению. Не публикуйте секреты из диагностических журналов. В нашей сессии именно файл журнала показал повторный Bad passphrase, хотя интерфейс оставался на Initializing.

Источник: [VS Code Remote SSH](https://code.visualstudio.com/docs/remote/ssh).

