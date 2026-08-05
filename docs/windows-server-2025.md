# Windows Server 2025 Guide

This guide describes a local Linux workflow for building a Windows Server 2025 image that VCFA can consume from a vSphere content library as OVF content. It assumes the reader is a vSphere administrator with some Linux shell experience.

The image is prepared for VCFA All Apps / supervisor-backed provisioning by installing VMware Tools and leaving Windows ready for VCFA-driven Sysprep. It does not use Cloudbase-Init or cloud-init.

## Directory Layout

Use a working directory under the user's home directory:

```bash
mkdir -p ~/packer
cd ~/packer
```

Use this layout for the Windows build:

```text
packer-vcfa-templates/
  builds/
    windows-server-2025/
      windows-server-2025.pkr.hcl
      variables.pkr.hcl
      autounattend.xml.pkrtpl
      example.pkrvars.hcl
      scripts/
        install-vmware-tools.ps1
        enable-winrm.ps1
        provision.ps1
        cleanup.ps1
  config/
    windows-server-2025.auto.pkrvars.local.hcl
```

Additional images can follow the same pattern:

```text
builds/<image-name>/
  <image-name>.pkr.hcl
  variables.pkr.hcl
  example.pkrvars.hcl
  scripts/
config/
  <image-name>.auto.pkrvars.example.hcl
```

The important files are:

- `windows-server-2025.pkr.hcl`: the Packer `vsphere-iso` build definition.
- `variables.pkr.hcl`: all supported site-specific variables.
- `autounattend.xml.pkrtpl`: generated Windows unattended install file.
- `scripts/install-vmware-tools.ps1`: installs VMware Tools from the attached VMware Tools ISO.
- `scripts/enable-winrm.ps1`: enables WinRM during first logon so Packer can continue provisioning.
- `scripts/provision.ps1`: applies base OS provisioning and confirms VMware Tools.
- `scripts/cleanup.ps1`: removes build state, resets networking to DHCP, validates final state, and prepares the image for VCFA guest customization.
- `config/windows-server-2025.auto.pkrvars.local.hcl`: local site configuration and credentials. Do not commit this file.

## Required Tooling

Install these tools on the Linux workstation that will run the build:

- Packer: the image build engine. Install it from HashiCorp's official Packer install page: <https://developer.hashicorp.com/packer/install>.
- Packer vSphere plugin: the plugin that provides the `vsphere-iso` builder. It is declared in the Packer template and installed with `packer init`. Official plugin page: <https://developer.hashicorp.com/packer/integrations/vmware/vsphere>.
- ISO creation utility: Packer needs a local ISO creation tool when generating the temporary answer/script CD. On most Linux distributions, install `xorriso` from the distribution's package repositories.
- Optional `govc`: useful for content library and vSphere inventory checks, but not required for the Packer build.

Confirm the required tools are available:

```bash
packer version
xorriso -version
```

`packer init` downloads the vSphere plugin into the user's Packer plugin directory. The default Unix plugin directory is under `$HOME/.config/packer/plugins`.

## Packer Build Definition

The build uses the `vsphere-iso` builder. Key settings in `windows-server-2025.pkr.hcl` should look like this:

```hcl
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

  network_adapters {
    network      = var.port_group
    network_card = var.network_card
  }

  iso_paths  = compact([var.windows_iso_path, var.vmware_tools_iso_path])
  cdrom_type = "sata"

  communicator   = "winrm"
  winrm_username = "Administrator"
  winrm_password = var.windows_administrator_password

  remove_cdrom     = true
  shutdown_command = "C:\\Windows\\System32\\shutdown.exe /s /t 5 /f /d p:4:1 /c \"Packer image build complete\""

  convert_to_template = false

  content_library_destination {
    library     = var.output_content_library
    name        = var.output_item_name
    overwrite   = var.overwrite_output_item
    destroy     = true
    ovf         = true
  }
}
```

The important VCFA-ready choices are:

- `ovf = true`: publishes content-library OVF content, not a vSphere VM Template.
- `convert_to_template = false`: leaves the output path as content-library import/export rather than template conversion.
- `shutdown_command`: performs a plain Windows shutdown. Do not run Sysprep in Packer; VCFA/vSphere guest customization must run the Sysprep pass that applies hostname and IP metadata.
- VMware Tools ISO is attached during the install and Tools is validated before export.
- The final cleanup resets NICs to DHCP so VCFA guest customization can apply allocated hostname and IP data during deployment.

## Site Config File

Create the local config file from the example:

```bash
cd ~/packer/packer-vcfa-templates
cp builds/windows-server-2025/example.pkrvars.hcl config/windows-server-2025.auto.pkrvars.local.hcl
chmod 600 config/windows-server-2025.auto.pkrvars.local.hcl
```

Edit `config/windows-server-2025.auto.pkrvars.local.hcl`:

```hcl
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
```

Confirm these values before building:

- Replace every angle-bracket placeholder with a value from your vSphere environment.
- `windows_iso_path` must be in Packer's content-library path format: `Library/Item/File.iso`.
- `vmware_tools_iso_path` should point to the vSphere-hosted VMware Tools ISO.
- `windows_image_name` must match the edition name inside the Windows ISO.
- Adjust locale, keyboard, and timezone values for your region.
- `output_item_name` must not already exist unless `overwrite_output_item = true`.
- Use a test output item name until the image has been deployed and verified through VCFA.

## Final Image Behavior

The build should leave the guest in this state:

- Windows is shut down without being generalized by Packer-side Sysprep.
- VMware Tools is installed, set to automatic startup, and running before export.
- WinRM is enabled for VCFA and post-provision access.
- Windows Firewall remains enabled.
- WinRM TCP 5985 is allowed through firewall rules.
- Connected network adapters are reset to DHCP.
- Build-time unattend files are removed from `C:\Windows\Panther`.
- Build-time autologon registry values are removed.
- Pending reboot state fails the build instead of publishing a questionable image.

## Check Local Access

Confirm the local tools:

```bash
packer version
xorriso -version
```

Optional but useful:

```bash
govc version
curl --version
```

The Packer build needs network access from the Linux host to:

- vCenter HTTPS.
- The temporary Windows VM on TCP 5985 for WinRM.
- Any update/package sources used by `provision.ps1`.

Check vCenter reachability:

```bash
getent hosts <vcenter-fqdn>
curl -kI https://<vcenter-fqdn>
```

## Validate the Build

Run Packer from the Windows build directory. This avoids path-root issues with template file references.

```bash
cd ~/packer/packer-vcfa-templates/builds/windows-server-2025

packer init .
packer fmt -check .
packer validate -var-file=../../config/windows-server-2025.auto.pkrvars.local.hcl .
```

Do not continue until validation succeeds.

## Run the Build

Start the full build:

```bash
cd ~/packer/packer-vcfa-templates/builds/windows-server-2025

packer build -var-file=../../config/windows-server-2025.auto.pkrvars.local.hcl .
```

Expected high-level flow:

1. Packer creates a generated answer/script ISO.
2. Packer creates a temporary VM in vSphere.
3. The VM boots the Windows Server 2025 ISO.
4. Windows Setup reads `autounattend.xml`.
5. VMware Tools installs from the attached VMware Tools ISO.
6. WinRM is enabled.
7. Packer connects over WinRM.
8. Provisioning and cleanup scripts run.
9. Packer shuts the VM down without running Sysprep.
10. Packer imports the powered-off VM into the target content library as OVF content.
11. Packer destroys the temporary build VM.

The build can take around 30 minutes.

## Review the Result in vSphere

After a successful build, check vSphere:

1. Open the target content library.
2. Confirm an item exists with the configured `output_item_name`.
3. Confirm the item type is OVF/OVA content, not a VM Template.
4. Confirm the temporary Packer VM has been removed.
5. Confirm there are no leftover Packer-generated ISO files in the datastore `packer_cache` path.

If you use `govc`, equivalent checks are:

```bash
export GOVC_URL='<vcenter-fqdn>'
export GOVC_USERNAME='<vcenter-username>'
export GOVC_PASSWORD='REPLACE_ME'
export GOVC_INSECURE=1

govc library.ls Content-Library
govc library.info "Content-Library/WindowsServer2025-VCFA-Template"
govc find / -type m -name 'packer-windows2025-*'
```

Do not put real credentials in shell history on shared systems. Use environment injection or a protected shell profile when possible.

## Verify Through VCFA

In VCFA:

1. Sync or refresh the provider content library view.
2. Confirm the new Windows Server 2025 image is visible.
3. Add or select it as an All Apps / organization blueprint image.
4. Deploy a test VM using supervisor-backed provisioning.
5. Provide hostname and IP metadata through the normal VCFA workflow. VCFA should generate the Sysprep answer file and run guest customization during deployment.

Inside the deployed VM, verify:

```powershell
hostname
ipconfig /all
Get-Service VMTools
Get-Service WinRM
Get-NetFirewallProfile
Get-NetFirewallRule -DisplayName "VCFA WinRM HTTP 5985"
```

Expected result:

- Hostname matches the VCFA-provided value.
- IP configuration matches the VCFA-provided network metadata.
- VMware Tools is installed and running.
- WinRM is running.
- Windows Firewall profiles are enabled.
- TCP 5985 is allowed.

## Troubleshooting

If Packer cannot find the Windows ISO, recheck `windows_iso_path`. Packer needs `Library/Item/File.iso`, not the content-library item URN.

If Windows Setup cannot see the disk, confirm the VMware Tools ISO is attached and the PVSCSI driver path in `autounattend.xml.pkrtpl` matches the Tools ISO contents.

If Packer waits for IP until timeout, confirm DHCP works on the temporary VM port group and that VMware Tools installed successfully.

If Packer cannot connect over WinRM, confirm TCP 5985 is reachable from the Linux host to the temporary VM and that the build network does not block it.

If cleanup fails with pending reboot, add a reboot provisioner loop or rerun after adjusting the update step. Do not publish an image with a pending reboot.

If VCFA cannot see the item, confirm the content library item is OVF/OVA content and that the relevant VCFA/provider library sync has completed.
