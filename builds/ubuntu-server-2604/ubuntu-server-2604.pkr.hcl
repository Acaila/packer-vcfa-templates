packer {
  required_version = ">= 1.11.0"

  required_plugins {
    vsphere = {
      source  = "github.com/hashicorp/vsphere"
      version = ">= 1.4.2"
    }
  }
}

locals {
  build_timestamp = formatdate("YYYYMMDD-hhmm", timestamp())
  vm_name         = "${var.vm_name_prefix}-${local.build_timestamp}"
  iso_paths       = compact([var.ubuntu_iso_path])
}

source "vsphere-iso" "ubuntu_2604" {
  vcenter_server      = var.vcenter_server
  username            = var.vcenter_username
  password            = var.vcenter_password
  insecure_connection = var.vcenter_insecure

  datacenter = var.datacenter
  cluster    = var.cluster
  datastore  = var.datastore
  folder     = var.vm_folder

  vm_name       = local.vm_name
  guest_os_type = var.guest_os_type
  firmware      = "efi-secure"
  CPUs          = var.cpu_count
  RAM           = var.memory_mb
  vm_version    = var.vm_hardware_version

  disk_controller_type = ["pvscsi"]
  storage {
    disk_size             = var.os_disk_size_mb
    disk_thin_provisioned = true
  }

  network_adapters {
    network      = var.port_group
    network_card = var.network_card
  }

  iso_paths  = local.iso_paths
  cdrom_type = "sata"

  http_content = {
    "/user-data" = templatefile("${path.root}/http/user-data.pkrtpl", {
      ubuntu_keyboard_layout = var.ubuntu_keyboard_layout
      ubuntu_locale          = var.ubuntu_locale
      ubuntu_timezone        = var.ubuntu_timezone
      ssh_username           = var.ssh_username
      ssh_password_hashed    = var.ssh_password_hashed
    })
    "/meta-data" = ""
  }

  boot_wait = "5s"
  boot_command = [
    "<esc><wait>",
    "e<wait>",
    "<down><down><down><end>",
    "<bs><bs><bs><bs><wait>",
    "autoinstall ds=nocloud-net\\;s=http://{{ .HTTPIP }}:{{ .HTTPPort }}/ ---<wait>",
    "<f10><wait>"
  ]

  communicator = "ssh"
  ssh_username = var.ssh_username
  ssh_password = var.ssh_password
  ssh_timeout  = "30m"

  ip_wait_timeout   = "45m"
  ip_settle_timeout = "30s"

  remove_cdrom     = true
  shutdown_command = "sudo /sbin/shutdown -P now"
  shutdown_timeout = "45m"

  convert_to_template = false

  content_library_destination {
    library     = var.output_content_library
    name        = var.output_item_name
    description = "Ubuntu Server 2604 image built by Packer on ${local.build_timestamp}"
    overwrite   = var.overwrite_output_item
    destroy     = true
    ovf         = true
  }
}

build {
  name    = "ubuntu-server-2604"
  sources = ["source.vsphere-iso.ubuntu_2604"]

  provisioner "shell" {
    script = "scripts/provision.sh"
  }

  provisioner "shell" {
    environment_vars = [
      "BUILD_USERNAME=${var.ssh_username}"
    ]
    script = "scripts/cleanup.sh"
  }
}
