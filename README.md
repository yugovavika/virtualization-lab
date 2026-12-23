# Лабораторная работа №5 — Notes App

Внутренний сервис хранения заметок (Python + Flask + SQLite), развёрнутый
в Docker-контейнере на виртуальном сервере Ubuntu Server 24.04 LTS (VirtualBox).

## Команда и вклад

| Участник | Группа | Вклад |
|---|---|---|
| Хасанова Зилия | ИТ-4 | Задание 1: создание ВМ, установка Ubuntu Server 24.04 без GUI, настройка сети и проброс портов, SSH-ключи ed25519 для всех участников, установка Docker Engine |
| Югова Виктория | ИТ-4 | Задание 2: Git-репозиторий, Dockerfile, .dockerignore, .gitignore, сборка notes-app:v1, запуск контейнера с том и лимитами, проверка сервиса |
| Зинурова Амина | ИТ-4 | Задание 3: теги v1.0/v2.0, обновление до notes-app:v2, проверка сохранности данных, reboot-тест, README и отчёт |

Каждая участница лично подключалась к серверу по своему SSH-ключу
и выполнила практические операции своего этапа.

## Параметры ВМ и сети

- Гипервизор: VirtualBox, хост — Windows 11
- ВМ: lab-server, Ubuntu Server 24.04.5 LTS, без графической оболочки
- Ресурсы: 2 vCPU, 2048 МБ RAM, диск 25 ГБ (VDI, динамический)
- Сеть: NAT + проброс портов:
  - SSH: 127.0.0.1:2222 (хост) → 22 (ВМ)
  - HTTP: 127.0.0.1:8080 (хост) → 8080 (ВМ) → 8000 (контейнер)
- Сервис доступен только с loopback физического хоста, в интернет не опубликован

## Подключение по SSH

У каждой участницы свой ключ ed25519; публичные части добавлены в
~/.ssh/authorized_keys пользователя student дописыванием (>>), без перезаписи:

```bash
ssh -i ~/.ssh/lab5_zilya -o PreferredAuthentications=publickey -p 2222 student@127.0.0.1
ssh -i ~/.ssh/lab5_vika  -o PreferredAuthentications=publickey -p 2222 student@127.0.0.1
ssh -i ~/.ssh/lab5_amina -o PreferredAuthentications=publickey -p 2222 student@127.0.0.1
```

На Windows ключи лежат в C:\Users\<пользователь>\...\.ssh\, команды — из PowerShell.

## Установка Docker Engine (в ВМ, кратко)

По официальной инструкции docs.docker.com/engine/install/ubuntu:

```bash
sudo apt-get update
sudo apt-get install -y ca-certificates curl
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
sudo apt-get update
sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
```

Автозапуск при загрузке ВМ: systemctl is-enabled docker → enabled.

## Сборка и запуск (версия 1.0)

```bash
sudo docker build -t notes-app:v1 .
sudo docker volume create notes-data
sudo docker run -d \
  --name notes-app \
  -p 8080:8000 \
  -v notes-data:/app/data \
  -e APP_NAME="ZVA Notes" \
  --cpus=0.5 \
  --memory=256m \
  --restart=unless-stopped \
  notes-app:v1
```

Проверка: браузер основной ОС http://127.0.0.1:8080,
а также curl -i http://127.0.0.1:8080/health из ВМ и curl.exe из основной ОС.

## Обновление до версии 2.0

```bash
sed -i 's/APP_VERSION = "1.0"/APP_VERSION = "2.0"/' app/app.py
git add app/app.py && git commit -m "Bump APP_VERSION to 2.0" && git tag v2.0
sudo docker build -t notes-app:v2 .
sudo docker stop notes-app && sudo docker rm notes-app   # том notes-data НЕ удаляется
sudo docker run -d \
  --name notes-app \
  -p 8080:8000 \
  -v notes-data:/app/data \
  -e APP_NAME="ZVA Notes" \
  --cpus=0.5 \
  --memory=256m \
  --restart=unless-stopped \
  notes-app:v2
```

База SQLite лежит в именованном томе notes-data (/app/data), поэтому заметки
переживают пересоздание контейнера.

## Проверки состояния

```bash
sudo docker ps
sudo docker logs notes-app
sudo docker exec notes-app id          # uid=10001 gid=10001 — не root
sudo docker inspect notes-app --format 'NanoCpus={{.HostConfig.NanoCpus}} Memory={{.HostConfig.Memory}} Restart={{.HostConfig.RestartPolicy.Name}}'
sudo docker inspect notes-app --format '{{range .Mounts}}{{.Type}} {{.Name}} -> {{.Destination}}{{end}}'
sudo docker stats --no-stream notes-app
curl -i http://127.0.0.1:8080/health
```

Сравнение ВМ и контейнера (общее ядро, изолированные hostname и PID):

```bash
uname -r                               # гостевая ОС
sudo docker exec notes-app uname -r    # контейнер
hostname
sudo docker exec notes-app hostname
ps -p 1 -o comm=
sudo docker exec notes-app cat /proc/1/comm
```

Перезагрузка ВМ без ручной остановки контейнера:

```bash
uptime -s          # запомнить время
sudo reboot
uptime -s          # после подключения: новое время
sudo docker ps     # контейнер Up, тот же ID
```

## Структура репозитория

```
virtualization-lab/
├── app/
│   ├── app.py
│   └── requirements.txt
├── Dockerfile
├── .dockerignore
├── .gitignore
└── README.md
```

## Теги

- v1.0 — исходники версии 1.0 (APP_VERSION = "1.0")
- v2.0 — исходники версии 2.0 (APP_VERSION = "2.0")
