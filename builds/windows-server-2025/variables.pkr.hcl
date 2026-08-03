variable "vcenter_server" {
  type = string
}

variable "vcenter_username" {
  type      = string
  sensitive = true
}

variable "vcenter_password" {
  type      = string
  sensitive = true
}

variable "vcenter_insecure" {
  type    = bool
  default = true
}

variable "datacenter" {
  type = string
}

variable "cluster" {
  type = string
}

variable "datastore" {
  type = string
}

variable "port_group" {
  type = string
}

variable "network_card" {
  type        = string
  description = "Temporary VM network adapter type."
  default     = "e1000e"
}

variable "vm_folder" {
  type    = string
  default = ""
}

variable "windows_iso_path" {
  type        = string
  description = "Source content-library ISO path in Library/Item/File format. Used as the primary boot ISO."
}

variable "vmware_tools_iso_path" {
  type        = string
  description = "VMware Tools ISO path. Used during WinPE for VMware drivers and later for Tools installation."
  default     = "[] /vmimages/tools-isoimages/windows.iso"
}

variable "output_content_library" {
  type = string
}

variable "output_item_name" {
  type    = string
  default = "WindowsServer2025-VCFA-Template"
}

variable "overwrite_output_item" {
  type    = bool
  default = false
}

variable "vm_name_prefix" {
  type    = string
  default = "packer-windows2025"
}

variable "guest_os_type" {
  type    = string
  default = "windows2022srvNext_64Guest"
}

variable "vm_hardware_version" {
  type    = number
  default = 22
}

variable "cpu_count" {
  type    = number
  default = 2
}

variable "memory_mb" {
  type    = number
  default = 4096
}

variable "os_disk_size_mb" {
  type    = number
  default = 40960
}

variable "windows_image_name" {
  type        = string
  description = "Windows image name in install.wim/install.esd."
  default     = "Windows Server 2025 SERVERDATACENTER"
}

variable "windows_product_key" {
  type        = string
  sensitive   = true
  description = "Leave blank for KMS or evaluation media."
  default     = ""
}

variable "windows_administrator_password" {
  type      = string
  sensitive = true
}

variable "windows_install_locale" {
  type        = string
  description = "Language used by Windows Setup in WinPE. Keep this aligned with the ISO language."
  default     = "en-US"
}

variable "windows_install_keyboard" {
  type        = string
  description = "Keyboard used by Windows Setup in WinPE. Keep this aligned with the ISO language."
  default     = "en-US"
}

variable "windows_locale" {
  type    = string
  default = "en-US"
}

variable "windows_keyboard_layout" {
  type    = string
  default = "0409:00000409"
}

variable "windows_timezone" {
  type    = string
  default = "UTC"
}
