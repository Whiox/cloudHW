resource "yandex_vpc_subnet" "alb" {
  name           = "tf-hw8-alb-subnet"
  network_id     = yandex_vpc_network.hw.id
  zone           = "ru-central1-d"
  v4_cidr_blocks = ["192.168.40.0/24"]
}

resource "yandex_vpc_security_group" "web" {
  name       = "tf-hw8-web-sg"
  network_id = yandex_vpc_network.hw.id

  ingress {
    description    = "HTTP from ALB"
    protocol       = "TCP"
    port           = 8080
    v4_cidr_blocks = yandex_vpc_subnet.alb.v4_cidr_blocks
  }

  ingress {
    description    = "SSH from Task 2 VM"
    protocol       = "TCP"
    port           = 22
    v4_cidr_blocks = ["${yandex_compute_instance.hw.network_interface[0].ip_address}/32"]
  }

  egress {
    protocol       = "ANY"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "yandex_vpc_security_group" "alb" {
  name       = "tf-hw8-alb-sg"
  network_id = yandex_vpc_network.hw.id

  ingress {
    description    = "Public HTTP"
    protocol       = "TCP"
    port           = 80
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description    = "ALB node health checks"
    protocol       = "TCP"
    port           = 30080
    v4_cidr_blocks = ["198.18.235.0/24", "198.18.248.0/24"]
  }

  egress {
    protocol       = "ANY"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "yandex_compute_instance" "web" {
  for_each    = toset(["vm1", "vm2"])
  name        = "tf-hw8-${each.key}"
  hostname    = "tf-hw8-${each.key}"
  zone        = "ru-central1-d"
  platform_id = "standard-v3"

  resources {
    cores         = 2
    core_fraction = 20
    memory        = 1
  }

  scheduling_policy {
    preemptible = true
  }

  boot_disk {
    auto_delete = true
    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
      type     = "network-hdd"
      size     = 10
    }
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.hw.id
    nat                = false
    security_group_ids = [yandex_vpc_security_group.web.id]
  }

  metadata = {
    user-data = "#cloud-config\n${yamlencode({
      users = [{
        name                = "whiox"
        groups              = ["sudo"]
        shell               = "/bin/bash"
        sudo                = "ALL=(ALL) NOPASSWD:ALL"
        ssh_authorized_keys = [trimspace(file(pathexpand(var.ssh_public_key_path)))]
      }]
      write_files = [
        {
          path        = "/opt/hw-web/server.py"
          permissions = "0644"
          content     = file("${path.module}/code/simple_web/server.py")
        },
        {
          path        = "/etc/systemd/system/hw-web.service"
          permissions = "0644"
          content     = <<-UNIT
            [Unit]
            Description=Homework HTTP server
            After=network.target

            [Service]
            User=whiox
            ExecStart=/usr/bin/python3 /opt/hw-web/server.py
            Restart=always
            RestartSec=2

            [Install]
            WantedBy=multi-user.target
          UNIT
        }
      ]
      runcmd = [
        ["systemctl", "daemon-reload"],
        ["systemctl", "enable", "--now", "hw-web"]
      ]
    })}"
  }
}

resource "yandex_alb_target_group" "web" {
  name = "tf-hw8-targets"

  target {
    subnet_id  = yandex_vpc_subnet.hw.id
    ip_address = yandex_compute_instance.web["vm1"].network_interface[0].ip_address
  }

  target {
    subnet_id  = yandex_vpc_subnet.hw.id
    ip_address = yandex_compute_instance.web["vm2"].network_interface[0].ip_address
  }
}

resource "yandex_alb_backend_group" "web" {
  name = "tf-hw8-backends"

  http_backend {
    name             = "web"
    port             = 8080
    weight           = 1
    target_group_ids = [yandex_alb_target_group.web.id]

    load_balancing_config {
      panic_threshold = 0
    }

    healthcheck {
      interval            = "5s"
      timeout             = "2s"
      healthy_threshold   = 2
      unhealthy_threshold = 2
      http_healthcheck {
        path = "/health"
      }
    }
  }
}

resource "yandex_alb_http_router" "web" {
  name = "tf-hw8-router"
}

resource "yandex_alb_virtual_host" "web" {
  name           = "tf-hw8-host"
  http_router_id = yandex_alb_http_router.web.id

  route {
    name = "web"
    http_route {
      http_route_action {
        backend_group_id = yandex_alb_backend_group.web.id
        timeout          = "3s"
      }
    }
  }
}

resource "yandex_alb_load_balancer" "web" {
  name               = "tf-hw8-alb"
  network_id         = yandex_vpc_network.hw.id
  security_group_ids = [yandex_vpc_security_group.alb.id]

  allocation_policy {
    location {
      zone_id   = "ru-central1-d"
      subnet_id = yandex_vpc_subnet.alb.id
    }
  }

  listener {
    name = "http"
    endpoint {
      address {
        external_ipv4_address {}
      }
      ports = [80]
    }
    http {
      handler {
        http_router_id = yandex_alb_http_router.web.id
      }
    }
  }

  depends_on = [yandex_alb_virtual_host.web]

  timeouts {
    create = "20m"
    delete = "20m"
  }
}

output "web_url" {
  value = "http://${yandex_alb_load_balancer.web.listener[0].endpoint[0].address[0].external_ipv4_address[0].address}"
}

output "web_ips" {
  value = {
    vm1 = yandex_compute_instance.web["vm1"].network_interface[0].ip_address
    vm2 = yandex_compute_instance.web["vm2"].network_interface[0].ip_address
  }
}
