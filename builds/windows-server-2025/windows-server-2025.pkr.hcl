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
  iso_paths       = compact([var.windows_iso_path, var.vmware_tools_iso_path])
}

source "vsphere-iso" "windows_server_2025" {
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

  cd_label = "AUTO"
  cd_content = {
    "autounattend.xml" = templatefile("${path.root}/autounattend.xml.pkrtpl", {
      administrator_password = var.windows_administrator_password
      install_keyboard       = var.windows_install_keyboard
      install_locale         = var.windows_install_locale
      keyboard_layout        = var.windows_keyboard_layout
      locale                 = var.windows_locale
      timezone               = var.windows_timezone
      windows_image_name     = var.windows_image_name
      windows_product_key    = var.windows_product_key
    })
  }
  cd_files = [
    "${path.root}/scripts/install-vmware-tools.ps1",
    "${path.root}/scripts/enable-winrm.ps1"
  ]

  boot_order = "cdrom,disk"
  boot_wait  = "2s"
  boot_command = [
    "<spacebar>",
    "<wait1s>",
    "<spacebar>",
    "<wait1s>",
    "<enter>"
  ]

  communicator   = "winrm"
  winrm_username = "Administrator"
  winrm_password = var.windows_administrator_password
  winrm_timeout  = "2h"
  winrm_use_ssl  = false
  winrm_insecure = true

  ip_wait_timeout   = "45m"
  ip_settle_timeout = "30s"

  remove_cdrom     = true
  shutdown_command = "C:\\Windows\\System32\\shutdown.exe /s /t 5 /f /d p:4:1 /c \"Packer image build complete\""
  shutdown_timeout = "45m"

  convert_to_template = false

  content_library_destination {
    library     = var.output_content_library
    name        = var.output_item_name
    description = "Windows Server 2025 image built by Packer on ${local.build_timestamp}"
    overwrite   = var.overwrite_output_item
    destroy     = true
    ovf         = true
  }
}

build {
  name    = "windows-server-2025"
  sources = ["source.vsphere-iso.windows_server_2025"]

  provisioner "powershell" {
    scripts = [
      "${path.root}/scripts/provision.ps1",
      "${path.root}/scripts/cleanup.ps1"
    ]
  }
}
