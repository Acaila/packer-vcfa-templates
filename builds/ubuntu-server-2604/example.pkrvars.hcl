vcenter_server   = "<vcenter-fqdn>"
vcenter_username = "<vcenter-username>"
vcenter_password = "REPLACE_ME"
vcenter_insecure = true

datacenter   = "Datacenter"
cluster      = "Cluster"
datastore    = "Datastore"
vm_folder    = ""

port_group   = "VM Network"
network_card = "vmxnet3"

ubuntu_iso_path = "Content-Library/Content-Library-Item-Name/ubuntu-26.04-live-server-amd64.iso"

ssh_username = "REPLACE_ME"
ssh_password = "REPLACE_ME"
# SHA-512 password hash for user-data autoinstall
ssh_password_hashed = "GENERATE_SHA512_HASH_FROM_SSH_PASSWORD"

ubuntu_locale          = "en_US.UTF-8"
ubuntu_keyboard_layout = "us"
ubuntu_timezone        = "UTC"

vm_name_prefix      = "packer-ubuntu2604"
guest_os_type       = "ubuntu64Guest"
vm_hardware_version = 22
cpu_count           = 4
memory_mb           = 6144
os_disk_size_mb     = 40960

output_content_library = "Content-Library"
output_item_name       = "UbuntuServer2604-VCFA-Template"
overwrite_output_item  = true
