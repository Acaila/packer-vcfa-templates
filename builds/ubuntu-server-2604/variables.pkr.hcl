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
  description = "VM network adapter type."
  default     = "vmxnet3"
}

variable "vm_folder" {
  type    = string
  default = ""
}

variable "ubuntu_iso_path" {
  type        = string
  description = "Source content-library ISO path in Library/Item/File format. Used as primary boot ISO."
}

variable "output_content_library" {
  type = string
}

variable "output_item_name" {
  type    = string
  default = "UbuntuServer2604-VCFA-Template"
}

variable "overwrite_output_item" {
  type    = bool
  default = false
}

variable "vm_name_prefix" {
  type    = string
  default = "packer-ubuntu2604"
}

variable "guest_os_type" {
  type    = string
  default = "ubuntu64Guest"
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

variable "ssh_username" {
  type        = string
  description = "Administrative SSH build user created during autoinstall."
  default     = "packer"
}

variable "ssh_password" {
  type        = string
  sensitive   = true
  description = "Plaintext password used by Packer to authenticate over SSH."
}

variable "ssh_password_hashed" {
  type        = string
  sensitive   = true
  description = "SHA-512 password hash generated for Ubuntu user-data cloud-init installation."
}

variable "ubuntu_locale" {
  type        = string
  description = "System locale string."
  default     = "en_US.UTF-8"
}

variable "ubuntu_keyboard_layout" {
  type        = string
  description = "Keyboard layout passed to Subiquity."
  default     = "us"
}

variable "ubuntu_timezone" {
  type        = string
  description = "System timezone."
  default     = "UTC"
}
