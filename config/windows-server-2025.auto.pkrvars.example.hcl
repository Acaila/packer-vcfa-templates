vcenter_server   = "<vcenter-fqdn>"
vcenter_username = "<vcenter-username>"
vcenter_password = "REPLACE_ME"
vcenter_insecure = true

datacenter = "Datacenter"
cluster    = "Cluster"
datastore  = "Datastore"
vm_folder  = ""

port_group   = "VM Network"
network_card = "e1000e"

windows_iso_path      = "Content-Library/WindowsServer2025/WindowsServer2025.iso"
vmware_tools_iso_path = "[] /vmimages/tools-isoimages/windows.iso"

windows_administrator_password = "REPLACE_ME"
windows_product_key            = ""

windows_install_locale   = "en-US"
windows_install_keyboard = "en-US"
windows_locale           = "en-US"
windows_keyboard_layout  = "0409:00000409"
windows_timezone         = "UTC"
windows_image_name       = "Windows Server 2025 SERVERDATACENTER"

output_content_library = "Content-Library"
output_item_name       = "WindowsServer2025-VCFA-Template"
overwrite_output_item  = false
