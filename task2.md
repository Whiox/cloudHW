
## Второе задание (6 + 1) баллов

### Сеть

- Создал сеть cloud-hw-net

![1](screenshots/task2-1.png)

### Подсеть

- Создал подсеть cloud-hw-net-subnet-1

![1](screenshots/task2-2.png)

### ВМ

- Создал сеть cloud-hw-net и подсеть cloud-hw-net-subnet-1
- в зоне ru-central1-d cоздал Linux-ВМ с Ubuntu 24.04
- подключил её к этой подсети и проверил доступ по SSH

- Диапазон подсети: 192.168.10.0/24.
- Внутренний IP ВМ: 192.168.10.34.
- Внешний IP ВМ: 153.51.175.38.

![1](screenshots/task2-3-1.png)
![1](screenshots/task2-3-2.png)

### Подключился по SSH

![1](screenshots/task2-4.png)


## Добавление терраформа

### Так выглядит машина

- Диапазон подсети: 192.168.30.0/24
- Внутренний IP: 192.168.30.27
- Внешний IP: 51.250.44.10
- Код: [task2.tf](task2.tf)
- Инструкция по терраформу: [README-terraform-task2.md](README-terraform-task2.md)

![1](screenshots/task2t-2-1.png)
![1](screenshots/task2t-2-2.png)
![1](screenshots/task2t-2-3.png)

### Сеть с подсетью

![1](screenshots/task2t-3-1.png)

### Проверка по SSH

![1](screenshots/task2t-1.png)
