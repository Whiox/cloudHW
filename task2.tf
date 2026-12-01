terraform {
  required_version = ">= 1.5, < 2.0"
  required_providers {
    yandex = {
      source  = "yandex-cloud/yandex"
      version = "~> 0.256.0"
    }
  }
}

provider "yandex" {
  folder_id = var.folder_id
  zone      = "ru-central1-d"
}

variable "folder_id" {
  type    = string
  default = "b1gi95fea19aplglmujc"
}

variable "ssh_public_key_path" {
  type    = string
  default = "~/.ssh/cloud_hw.pub"
}

data "yandex_compute_image" "ubuntu" {
  image_id = "fd8sk5k6dbp7on9ih7a8"
}

resource "yandex_vpc_network" "hw" {
  name = "tf-hw6-net"
}

resource "yandex_vpc_subnet" "hw" {
  name           = "tf-hw6-subnet"
  network_id     = yandex_vpc_network.hw.id
  zone           = "ru-central1-d"
  v4_cidr_blocks = ["192.168.30.0/24"]
}

resource "yandex_vpc_security_group" "hw" {
  name       = "tf-hw6-ssh"
  network_id = yandex_vpc_network.hw.id

  ingress {
    description    = "SSH using a public key"
    protocol       = "TCP"
    port           = 22
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    protocol       = "ANY"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "yandex_compute_instance" "hw" {
  name        = "tf-hw6-vm"
  hostname    = "tf-hw6-vm"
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
    nat                = true
    security_group_ids = [yandex_vpc_security_group.hw.id]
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
    })}"
  }
}

output "internal_ip" {
  value = yandex_compute_instance.hw.network_interface[0].ip_address
}

output "public_ip" {
  value = yandex_compute_instance.hw.network_interface[0].nat_ip_address
}
