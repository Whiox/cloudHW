## Третье задание (8 + 2) баллов

### ВМ

- Две ВМ с Ubuntu 24.04 в зоне ru-central1-d
- Внутренний IP vm1: 192.168.30.6
- Внутренний IP vm2: 192.168.30.13
- У обеих ВМ нет публичных IP
- [Сервер из задания](code/simple_web/server.py), запуск через cloud-init
- Код: [task3.tf](task3.tf)
- Инструкция по терраформу: [README-terraform-task3.md](README-terraform-task3.md)

![1](screenshots/task3-1.png)

### Сеть с подсетью

- Сеть: tf-hw6-net
- Подсеть ВМ: 192.168.30.0/24
- Подсеть ALB: 192.168.40.0/24

![1](screenshots/task3-2.png)

### Балансировщик

- ALB: http://51.250.91.104
- Обе ВМ подключены на порт 8080
- Health checks: /health, каждые 5 секунд, порог две ошибки

![1](screenshots/task3-3.png)

![1](screenshots/task3-3-1.png)

![1](screenshots/task3-3-2.png)

### Доступ

- На ВМ группа tf-hw8-web-sg
- Порт 8080 разрешён только из подсети ALB
- SSH разрешён только с ВМ Task 2 192.168.30.32

![1](screenshots/task3-4.png)

### Схема

```mermaid
flowchart LR
    Client[Клиент] --> ALB[ALB :80]
    ALB --> VM1[tf-hw8-vm1 :8080]
    ALB --> VM2[tf-hw8-vm2 :8080]
```

### Проверка через ALB

- 20 запросов с компьютера на публичный адрес ALB
- Ответы: vm1 9, vm2 11; все с HTTP 200
- В поле message приходят Hello from tf-hw8-vm1 и Hello from tf-hw8-vm2

![1](screenshots/task3-5.png)

### Остановка сервиса

- Остановка сервиса на vm1: `sudo systemctl stop hw-web`

#### После health checks:

```text
192.168.30.6 UNHEALTHY
192.168.30.13 HEALTHY
```

![1](screenshots/task3-6-1.png)

- После остановки: 20 ответов от vm2, HTTP 200

![Ответы только от vm2](screenshots/task3-6-2.png)

- Запуск сервиса на vm1: `sudo systemctl start hw-web`
- После запуска обе цели HEALTHY

### Проверка прямого доступа

#### Запрос с ВМ Task 2 напрямую на vm1:

```console
$ curl --noproxy '*' --connect-timeout 5 http://192.168.30.6:8080/
curl: (28) Failed to connect to 192.168.30.6 port 8080 after 5002 ms: Timeout was reached
```

![1](screenshots/task3-7-1.png)

- Через ALB приходит ответ Hello from tf-hw8-vm1
